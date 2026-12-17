/*
 * t4_batch.c - Freestanding T4 Multi-Sequence Serving Adapter for MiniMax M3.1
 * Zero libc dependencies (compiles with -ffreestanding -fno-stack-protector).
 * Uses shared serving/scheduler.o + serving/paged_kv.o + serving/radix_tree.o
 * assembled with KV_PAGE_SIZE=128, KV_PAGE_SHIFT=7, swa_pool=NULL.
 */
#include "t4_batch.h"

static void t4_zero(void *dst, size_t n) {
    uint8_t *p = (uint8_t *)dst;
    for (size_t i = 0; i < n; i++)
        p[i] = 0;
}

static void t4_copy_u32(uint32_t *dst, const uint32_t *src, uint32_t n) {
    for (uint32_t i = 0; i < n; i++)
        dst[i] = src[i];
}

static size_t align_up(size_t x, size_t a) {
    return (x + a - 1) & ~(a - 1);
}

static uint32_t next_pow2(uint32_t x) {
    uint32_t p = 1;
    while (p < x && p < (1u << 30))
        p <<= 1;
    return p;
}

static uint32_t splits_for_pos(uint32_t pos) {
    if (pos < 2048u)
        return (pos >> 5) + 1u;
    return 61u + ((pos & 127u) >> 5);
}

uint64_t t4_hash_tokens(const uint32_t *toks, uint32_t n_tokens) {
    uint64_t h = 0xCBF29CE484222325ull;
    for (uint32_t i = 0; i < n_tokens; i++) {
        h ^= (uint64_t)toks[i];
        h *= 0x00000100000001B3ull;
    }
    h ^= h >> 30;
    h *= 0xBF58476D1CE4E5B9ull;
    h ^= h >> 27;
    h *= 0x94D049BB133111EBull;
    h ^= h >> 31;
    return h;
}

static uint32_t radix_max_nodes_for(const T4Config *cfg) {
    uint32_t n = cfg->pool_pages;
    if (n < 64u)
        n = 64u;
    return n;
}

static size_t radix_arena_bytes_128(uint32_t max_nodes, uint32_t hash_cap) {
    /* nodes (64 B) + tok_arena (128 * 4 = 512 B) + node_free_stack (4 B) = 580 B/node */
    return (size_t)max_nodes * (64u + T4_PAGE_SIZE * 4u + 4u) + (size_t)hash_cap * 16u;
}

size_t t4_runtime_arena_bytes(const T4Config *cfg) {
    uint32_t max_nodes = radix_max_nodes_for(cfg);
    uint32_t hash_cap = next_pow2(max_nodes * 2u);
    uint32_t tok_cap = cfg->max_pages_req * T4_PAGE_SIZE + 64u;
    uint32_t n_leases = cfg->retain_draft_slots ? cfg->retain_draft_slots : 16u;
    if (n_leases < cfg->max_reqs)
        n_leases = cfg->max_reqs;

    size_t sz = 0;
    sz = align_up(sz + (size_t)cfg->pool_pages * 6u, 64);
    sz = align_up(sz + radix_arena_bytes_128(max_nodes, hash_cap), 64);
    sz = align_up(sz + (size_t)cfg->max_reqs * sizeof(SchedReq), 64);
    sz = align_up(sz + (size_t)cfg->max_reqs * cfg->max_pages_req * sizeof(uint32_t), 64);
    sz = align_up(sz + (size_t)cfg->max_reqs * sizeof(T4SeqState), 64);
    sz = align_up(sz + (size_t)n_leases * sizeof(T4DraftLease), 64);
    sz = align_up(sz + (size_t)cfg->max_reqs * tok_cap * sizeof(uint32_t), 64);
    return sz;
}

int t4_runtime_init(T4Runtime *rt, const T4Config *cfg, void *arena, size_t arena_bytes) {
    if (!rt || !cfg || !arena || cfg->max_reqs == 0 || cfg->max_reqs > T4_MAX_REQS)
        return -1;
    if (arena_bytes < t4_runtime_arena_bytes(cfg))
        return -1;

    t4_zero(rt, sizeof(*rt));
    rt->cfg = *cfg;
    if (rt->cfg.token_budget == 0 || rt->cfg.token_budget > T4_TOKEN_BUDGET)
        rt->cfg.token_budget = T4_TOKEN_BUDGET;
    if (rt->cfg.max_prefill_rows == 0)
        rt->cfg.max_prefill_rows = T4_DEFAULT_MAX_PREFILL_ROWS;
    if (rt->cfg.max_prefill_rows > rt->cfg.token_budget)
        rt->cfg.max_prefill_rows = rt->cfg.token_budget;
    if (rt->cfg.max_mixed_prefill_rows > rt->cfg.token_budget)
        rt->cfg.max_mixed_prefill_rows = rt->cfg.token_budget;
    rt->arena_base = arena;

    uint8_t *cur = (uint8_t *)arena;
    uint32_t max_nodes = radix_max_nodes_for(cfg);
    uint32_t hash_cap = next_pow2(max_nodes * 2u);
    uint32_t tok_cap = cfg->max_pages_req * T4_PAGE_SIZE + 64u;
    uint32_t n_leases = cfg->retain_draft_slots ? cfg->retain_draft_slots : 16u;
    if (n_leases < cfg->max_reqs)
        n_leases = cfg->max_reqs;

    void *pool_arena = cur;
    cur += align_up((size_t)cfg->pool_pages * 6u, 64);

    void *radix_arena = cur;
    cur += align_up(radix_arena_bytes_128(max_nodes, hash_cap), 64);

    rt->sched_reqs = (SchedReq *)cur;
    cur += align_up((size_t)cfg->max_reqs * sizeof(SchedReq), 64);

    rt->bt_full = (uint32_t *)cur;
    cur += align_up((size_t)cfg->max_reqs * cfg->max_pages_req * sizeof(uint32_t), 64);

    rt->seqs = (T4SeqState *)cur;
    cur += align_up((size_t)cfg->max_reqs * sizeof(T4SeqState), 64);

    rt->leases = (T4DraftLease *)cur;
    rt->n_leases = n_leases;
    cur += align_up((size_t)n_leases * sizeof(T4DraftLease), 64);

    uint32_t *tok_base = (uint32_t *)cur;

    kv_pool_init(&rt->full_pool, cfg->pool_pages, pool_arena);
    if (radix_init(&rt->radix, max_nodes, hash_cap, radix_arena, &rt->full_pool, NULL) != 0)
        return -2;

    SchedConfig scfg;
    t4_zero(&scfg, sizeof(scfg));
    scfg.reqs = rt->sched_reqs;
    scfg.bt_full = rt->bt_full;
    scfg.bt_swa = NULL;
    scfg.full_pool = &rt->full_pool;
    scfg.swa_pool = NULL;
    scfg.radix = &rt->radix;
    scfg.max_reqs = cfg->max_reqs;
    scfg.max_pages_req = cfg->max_pages_req;
    scfg.token_budget = rt->cfg.token_budget;
    scfg.default_draft_b = T4_VERIFY_ROWS;
    if (sched_init(&rt->sched, &scfg) != 0)
        return -3;

    for (uint32_t i = 0; i < cfg->max_reqs; i++) {
        rt->seqs[i].state = T4_SEQ_FREE;
        rt->seqs[i].draft_ring_id = T4_INVALID_SLOT;
        rt->seqs[i].draft_ring_cow_src = T4_INVALID_SLOT;
        rt->seqs[i].tok_buf = tok_base + (size_t)i * tok_cap;
        rt->seqs[i].tok_buf_cap = tok_cap;
    }
    for (uint32_t i = 0; i < n_leases; i++) {
        rt->leases[i].radix_tail_node = RADIX_NULL;
        rt->leases[i].ring_id = i;
        rt->leases[i].in_use = 0;
        rt->leases[i].valid = 0;
    }

    rt->next_req_id = 1;
    rt->lease_clock = 1;
    rt->markov_call_idx = 0;
    return 0;
}

float t4_philox_rand32(uint64_t seed, uint32_t offset) {
    uint32_t c0 = offset, c1 = 0u, c2 = 0u, c3 = 0u;
    uint32_t k0 = (uint32_t)(seed & 0xFFFFFFFFu);
    uint32_t k1 = (uint32_t)(seed >> 32);
    for (uint32_t r = 0u; r < 10u; ++r) {
        uint64_t p0 = (uint64_t)0xD2511F53u * (uint64_t)c0;
        uint64_t p1 = (uint64_t)0xCD9E8D57u * (uint64_t)c2;
        uint32_t hi0 = (uint32_t)(p0 >> 32), lo0 = (uint32_t)p0;
        uint32_t hi1 = (uint32_t)(p1 >> 32), lo1 = (uint32_t)p1;
        c0 = hi1 ^ c1 ^ k0;
        c1 = lo1;
        c2 = hi0 ^ c3 ^ k1;
        c3 = lo0;
        k0 += 0x9E3779B9u;
        k1 += 0xBB67AE85u;
    }
    union { uint32_t u; float f; } v;
    v.u = 0x3F800000u | (c0 >> 9);
    float u = v.f - 1.0f;
    if (u < 4.6566127342e-10f)
        u = 4.6566127342e-10f;
    return u;
}

int t4_runtime_set_synthetic(T4Runtime *rt, float target_al, uint64_t seed) {
    if (!rt)
        return -1;
    if (target_al == 0.0f) {
        rt->synth_enabled = 0u;
        rt->synth_al = 0.0f;
        for (uint32_t i = 0u; i < T4_DRAFT_K; ++i)
            rt->synth_rates[i] = 0.0f;
        rt->synth_seed = 0u;
        rt->synth_req_counter = 0u;
        return 0;
    }
    if (!(target_al >= 1.0f && target_al <= (float)(T4_DRAFT_K + 1u)))
        return -1;
    double num_drafts = (double)target_al - 1.0;
    uint32_t num_full = (uint32_t)num_drafts;
    if (num_full > T4_DRAFT_K)
        num_full = T4_DRAFT_K;
    float frac = (float)(num_drafts - (double)num_full);
    for (uint32_t i = 0u; i < T4_DRAFT_K; ++i) {
        if (i < num_full)
            rt->synth_rates[i] = 1.0f;
        else if (i == num_full)
            rt->synth_rates[i] = frac;
        else
            rt->synth_rates[i] = 0.0f;
    }
    rt->synth_enabled = 1u;
    rt->synth_al = target_al;
    rt->synth_seed = seed;
    rt->synth_req_counter = 0u;
    return 0;
}

static uint32_t alloc_free_lease_ring(T4Runtime *rt) {
    /* Prefer an unused, invalid slot first; otherwise evict oldest unused LRU lease. */
    uint32_t best = T4_INVALID_SLOT;
    uint64_t best_step = ~0ull;
    for (uint32_t i = 0; i < rt->n_leases; i++) {
        if (rt->leases[i].in_use)
            continue;
        if (!rt->leases[i].valid)
            return i;
        if (rt->leases[i].last_used_step < best_step) {
            best_step = rt->leases[i].last_used_step;
            best = i;
        }
    }
    if (best != T4_INVALID_SLOT) {
        rt->leases[best].valid = 0;
        rt->leases[best].radix_tail_node = RADIX_NULL;
    }
    return best;
}

static void acquire_draft_ring_for_seq(T4Runtime *rt, uint32_t slot,
                                       uint32_t tail_node, uint32_t hit_toks,
                                       const uint32_t *prompt_toks) {
    T4SeqState *seq = &rt->seqs[slot];
    seq->draft_ring_cow_src = T4_INVALID_SLOT;
    seq->draft_ring_oldest = hit_toks;
    seq->draft_ring_valid_end = hit_toks;
    seq->draft_projected_end = hit_toks;
    seq->unproj_aux_cnt = 0;

    if (hit_toks > 0 && tail_node != RADIX_NULL) {
        uint64_t ph = t4_hash_tokens(prompt_toks, hit_toks);
        uint32_t matched = T4_INVALID_SLOT;
        for (uint32_t i = 0; i < rt->n_leases; i++) {
            T4DraftLease *L = &rt->leases[i];
            if (L->valid && L->radix_tail_node == tail_node &&
                L->valid_end == hit_toks && L->prefix_hash == ph &&
                L->oldest_pos <= L->valid_end) {
                matched = i;
                if (!L->in_use)
                    break;
            }
        }
        if (matched != T4_INVALID_SLOT) {
            T4DraftLease *L = &rt->leases[matched];
            if (!L->in_use) {
                L->in_use = 1;
                L->last_used_step = ++rt->lease_clock;
                seq->draft_ring_id = L->ring_id;
                seq->draft_ring_oldest = L->oldest_pos;
                seq->draft_ring_valid_end = L->valid_end;
                seq->draft_projected_end = L->valid_end - L->unproj_aux_cnt;
                seq->unproj_aux_cnt = L->unproj_aux_cnt;
                return;
            }
            /* Concurrent fork on the same retained lease: CoW into a private ring! */
            uint32_t priv = alloc_free_lease_ring(rt);
            if (priv != T4_INVALID_SLOT) {
                rt->leases[priv].in_use = 1;
                rt->leases[priv].valid = 0;
                rt->leases[priv].last_used_step = ++rt->lease_clock;
                seq->draft_ring_id = rt->leases[priv].ring_id;
                seq->draft_ring_cow_src = L->ring_id;
                seq->draft_ring_oldest = L->oldest_pos;
                seq->draft_ring_valid_end = L->valid_end;
                seq->draft_projected_end = L->valid_end - L->unproj_aux_cnt;
                seq->unproj_aux_cnt = L->unproj_aux_cnt;
                return;
            }
        }
    }

    /* No proven retained lease: allocate private empty ring bounded at hit_toks. */
    uint32_t priv = alloc_free_lease_ring(rt);
    if (priv != T4_INVALID_SLOT) {
        rt->leases[priv].in_use = 1;
        rt->leases[priv].valid = 0;
        rt->leases[priv].radix_tail_node = RADIX_NULL;
        rt->leases[priv].last_used_step = ++rt->lease_clock;
        seq->draft_ring_id = rt->leases[priv].ring_id;
    } else {
        seq->draft_ring_id = T4_INVALID_SLOT;
    }
}

static void release_draft_ring_for_seq(T4Runtime *rt, uint32_t slot, int retain) {
    T4SeqState *seq = &rt->seqs[slot];
    uint32_t rid = seq->draft_ring_id;
    if (rid == T4_INVALID_SLOT || rid >= rt->n_leases) {
        seq->draft_ring_id = T4_INVALID_SLOT;
        return;
    }
    T4DraftLease *L = &rt->leases[rid];
    L->in_use = 0;
    L->last_used_step = ++rt->lease_clock;

    uint32_t full_pages = seq->seq_len >> T4_PAGE_SHIFT;
    if (retain && full_pages > 0) {
        uint32_t committed_toks = full_pages << T4_PAGE_SHIFT;
        uint32_t proj_end = seq->draft_projected_end;
        if (proj_end > committed_toks)
            proj_end = committed_toks;
        /* Only retain if the exact unprojected gap within the committed prefix
         * fits in the <= 8 retained aux rows (otherwise materialize first or invalidate). */
        uint32_t unproj_gap = committed_toks - proj_end;
        if (unproj_gap <= T4_RETAIN_AUX_MAX) {
            uint32_t tail_node = RADIX_NULL;
            uint32_t matched = radix_match_prefix(&rt->radix, seq->tok_buf, committed_toks,
                                                  NULL, NULL, &tail_node);
            if (matched == full_pages && tail_node != RADIX_NULL) {
                L->valid = 1;
                L->radix_tail_node = tail_node;
                L->prefix_hash = t4_hash_tokens(seq->tok_buf, committed_toks);
                L->oldest_pos = (committed_toks > T4_DRAFT_WINDOW) ? (committed_toks - T4_DRAFT_WINDOW) : 0u;
                if (seq->draft_ring_oldest > L->oldest_pos)
                    L->oldest_pos = seq->draft_ring_oldest;
                L->valid_end = committed_toks;
                L->unproj_aux_cnt = unproj_gap;
                seq->draft_ring_id = T4_INVALID_SLOT;
                return;
            }
        }
    }
    L->valid = 0;
    L->radix_tail_node = RADIX_NULL;
    seq->draft_ring_id = T4_INVALID_SLOT;
}

static void sync_seq_from_sched(T4Runtime *rt, uint32_t slot) {
    T4SeqState *seq = &rt->seqs[slot];
    const SchedReq *sr = &rt->sched_reqs[slot];
    seq->state = sr->state;
    seq->seq_len = sr->seq_len;
    seq->n_pages_alloc = sr->n_pages_alloc;
    seq->committed_pages = sr->committed_pages;
}

static uint32_t count_evictable_radix_pages(const T4Runtime *rt) {
    /* RadixTree.lru_count counts ONLY current leaf nodes; radix_evict_lru() evicts
     * recursively up to any unpinned ancestor. Because radix_pin_path() increments
     * ref_cnt on every ancestor of every pinned node, a valid non-sys-pinned node
     * with ref_cnt == 0 is guaranteed to be recursively evictable. */
    const uint8_t *nodes = (const uint8_t *)rt->radix.nodes;
    uint32_t max_nodes = rt->radix.max_nodes;
    uint32_t evictable = 0u;
    for (uint32_t i = 0; i < max_nodes; i++) {
        const uint32_t *u = (const uint32_t *)(nodes + (size_t)i * 64u);
        uint32_t pid_full = u[0x0Cu / 4u];
        uint32_t ref_cnt  = u[0x14u / 4u];
        uint32_t flags    = u[0x38u / 4u];
        if ((flags & 1u) && !(flags & 2u) && ref_cnt == 0u && pid_full != RADIX_NULL)
            evictable++;
    }
    return evictable;
}

int t4_can_admit_pages(const T4Runtime *rt, uint32_t prompt_len, uint32_t shared_hit_toks) {
    if (!rt || prompt_len == 0)
        return 0;
    uint32_t hit_pages = shared_hit_toks >> T4_PAGE_SHIFT;
    uint32_t total_pages = (prompt_len + T4_PAGE_SIZE - 1u) >> T4_PAGE_SHIFT;
    uint32_t new_pages = (total_pages > hit_pages) ? (total_pages - hit_pages) : 1u;
    /* Reserve +1 spare page for verify-8 / next decode boundary crossing. */
    uint32_t need = new_pages + 1u;
    uint32_t fast_avail = rt->full_pool.free_top + rt->radix.lru_count;
    if (fast_avail >= need)
        return 1;
    uint32_t evictable = count_evictable_radix_pages(rt);
    return (rt->full_pool.free_top + evictable >= need) ? 1 : 0;
}

int t4_admit_request(T4Runtime *rt, const uint32_t *prompt_toks, uint32_t prompt_len,
                     uint32_t max_new_toks, uint32_t draft_b, uint32_t ignore_eos) {
    if (!rt || !prompt_toks || prompt_len == 0 || max_new_toks == 0)
        return -1;
    if (draft_b == 0 || draft_b > T4_VERIFY_ROWS)
        draft_b = T4_VERIFY_ROWS;

    uint32_t req_pages = (prompt_len + max_new_toks + T4_VERIFY_ROWS + T4_PAGE_SIZE - 1u) >> T4_PAGE_SHIFT;
    if (req_pages > rt->cfg.max_pages_req)
        return -2;

    /* Find free slot via shared scheduler. */
    uint32_t probe_slot = T4_INVALID_SLOT;
    for (uint32_t i = 0; i < rt->cfg.max_reqs; i++) {
        if (rt->sched_reqs[i].state == T4_SEQ_FREE) {
            probe_slot = i;
            break;
        }
    }
    if (probe_slot == T4_INVALID_SLOT)
        return -3;

    T4SeqState *seq = &rt->seqs[probe_slot];
    if (prompt_len + max_new_toks + 16u > seq->tok_buf_cap)
        return -4;
    t4_copy_u32(seq->tok_buf, prompt_toks, prompt_len);

    int32_t slot = sched_submit_req(&rt->sched, rt->next_req_id++, seq->tok_buf,
                                    prompt_len, max_new_toks, draft_b);
    if (slot < 0)
        return -5;

    /* Promote WAITING -> PREFILLING immediately with Radix match + pin so
     * caller sees radix_hit_toks, bt_full, first_private_row, and draft lease. */
    SchedReq *sr = &rt->sched_reqs[slot];
    uint32_t *bt_row = rt->bt_full + (size_t)slot * rt->cfg.max_pages_req;
    for (uint32_t p = 0; p < rt->cfg.max_pages_req; p++)
        bt_row[p] = RADIX_NULL;

    /* Leave at least 1 final prompt token to execute forward for tok0. */
    uint32_t match_limit = (prompt_len > 1u) ? (prompt_len - 1u) : 0u;
    uint32_t tail_node = RADIX_NULL;
    uint32_t hit_pages = 0;
    if (match_limit >= T4_PAGE_SIZE) {
        hit_pages = radix_match_prefix(&rt->radix, seq->tok_buf, match_limit,
                                       bt_row, NULL, &tail_node);
    }
    uint32_t hit_toks = hit_pages << T4_PAGE_SHIFT;

    /* Pin matched radix path FIRST so count_evictable_radix_pages never counts
     * this incoming request's own matched prefix nodes as evictable. */
    if (tail_node != RADIX_NULL)
        radix_pin_path(&rt->radix, tail_node);

    if (!t4_can_admit_pages(rt, prompt_len, hit_toks)) {
        if (tail_node != RADIX_NULL)
            radix_unpin_path(&rt->radix, tail_node);
        sched_cancel_req(&rt->sched, (uint32_t)slot);
        return -6;
    }

    for (uint32_t p = 0; p < hit_pages; p++)
        kv_pool_retain(&rt->full_pool, bt_row[p]);

    sr->radix_hit_pages = hit_pages;
    sr->radix_tail_node = tail_node;
    sr->n_pages_alloc = hit_pages;
    sr->committed_pages = hit_pages;
    sr->prefill_done = hit_toks;
    sr->seq_len = hit_toks;
    sr->admit_step = rt->sched.step_counter;
    sr->state = T4_SEQ_PREFILLING;
    if (rt->sched.n_waiting > 0)
        rt->sched.n_waiting--;
    rt->sched.n_active++;
    rt->sched.stat_radix_hits += hit_toks;

    seq->state = T4_SEQ_PREFILLING;
    seq->prompt_len = prompt_len;
    seq->seq_len = hit_toks;
    seq->max_new_toks = max_new_toks;
    seq->gen_toks = 0;
    seq->ignore_eos = ignore_eos;
    seq->draft_b = draft_b;
    seq->pending_anchor = 0;
    seq->has_anchor = 0;
    seq->resuming = 0;
    seq->resume_target_kv = 0;
    seq->radix_hit_toks = hit_toks;
    seq->first_private_row = hit_toks;
    seq->n_pages_alloc = hit_pages;
    seq->committed_pages = hit_pages;
    seq->synth_req_idx = ++rt->synth_req_counter;
    seq->draft_rounds = 0u;
    seq->draft_accepted = 0u;
    seq->draft_emitted = 0u;

    acquire_draft_ring_for_seq(rt, (uint32_t)slot, tail_node, hit_toks, prompt_toks);
    return slot;
}

int t4_admit_preloaded_decode(T4Runtime *rt, const uint32_t *kv_toks, uint32_t seq_len,
                              uint32_t max_new_toks, uint32_t draft_b, uint32_t anchor_tok) {
    if (!rt || !kv_toks || seq_len == 0 || max_new_toks == 0)
        return -1;
    if (draft_b == 0 || draft_b > T4_VERIFY_ROWS)
        draft_b = T4_VERIFY_ROWS;

    uint32_t need_pages = (seq_len + T4_PAGE_SIZE - 1u) >> T4_PAGE_SHIFT;
    if (need_pages + 2u > rt->cfg.max_pages_req)
        return -2;

    uint32_t probe_slot = T4_INVALID_SLOT;
    for (uint32_t i = 0; i < rt->cfg.max_reqs; i++) {
        if (rt->sched_reqs[i].state == T4_SEQ_FREE) {
            probe_slot = i;
            break;
        }
    }
    if (probe_slot == T4_INVALID_SLOT)
        return -3;

    T4SeqState *seq = &rt->seqs[probe_slot];
    if (seq_len + max_new_toks + 16u > seq->tok_buf_cap)
        return -4;
    t4_copy_u32(seq->tok_buf, kv_toks, seq_len);

    int32_t slot = sched_submit_req(&rt->sched, rt->next_req_id++, seq->tok_buf,
                                    seq_len, max_new_toks, draft_b);
    if (slot < 0)
        return -5;

    SchedReq *sr = &rt->sched_reqs[slot];
    uint32_t *bt_row = rt->bt_full + (size_t)slot * rt->cfg.max_pages_req;
    for (uint32_t p = 0; p < rt->cfg.max_pages_req; p++)
        bt_row[p] = RADIX_NULL;

    if (rt->full_pool.free_top < need_pages)
        radix_evict_lru(&rt->radix, need_pages, 0);
    if (rt->full_pool.free_top < need_pages) {
        sched_cancel_req(&rt->sched, (uint32_t)slot);
        return -6;
    }

    for (uint32_t p = 0; p < need_pages; p++) {
        int32_t pid = kv_pool_alloc(&rt->full_pool);
        if (pid < 0) {
            sched_cancel_req(&rt->sched, (uint32_t)slot);
            return -6;
        }
        bt_row[p] = (uint32_t)pid;
    }

    sr->state = T4_SEQ_DECODING;
    sr->prefill_done = seq_len;
    sr->seq_len = seq_len;
    sr->gen_toks = 0;
    sr->n_pages_alloc = need_pages;
    sr->committed_pages = 0;
    sr->radix_hit_pages = 0;
    sr->radix_tail_node = RADIX_NULL;
    if (rt->sched.n_waiting > 0)
        rt->sched.n_waiting--;
    rt->sched.n_active++;

    seq->state = T4_SEQ_DECODING;
    seq->prompt_len = seq_len;
    seq->seq_len = seq_len;
    seq->max_new_toks = max_new_toks;
    seq->gen_toks = 1; /* anchor_tok already emitted as tok0 */
    seq->emitted_toks[0] = anchor_tok;
    seq->pending_anchor = anchor_tok;
    seq->has_anchor = 1;
    seq->ignore_eos = 0;
    seq->draft_b = draft_b;
    seq->resuming = 0;
    seq->resume_target_kv = 0;
    seq->radix_hit_toks = 0;
    seq->first_private_row = 0;
    seq->n_pages_alloc = need_pages;
    seq->committed_pages = 0;
    acquire_draft_ring_for_seq(rt, (uint32_t)slot, RADIX_NULL, 0, kv_toks);
    seq->draft_ring_oldest = (seq_len > T4_DRAFT_WINDOW) ? (seq_len - T4_DRAFT_WINDOW) : 0u;
    seq->draft_ring_valid_end = seq_len;
    seq->draft_projected_end = seq_len;
    return slot;
}

static int ensure_cow_for_write(T4Runtime *rt, uint32_t slot, uint32_t write_start_pos,
                                T4StepPlan *plan) {
    uint32_t lblk = write_start_pos >> T4_PAGE_SHIFT;
    uint32_t prefix_toks = write_start_pos & (T4_PAGE_SIZE - 1u);
    if (prefix_toks == 0)
        return 0;
    SchedReq *sr = &rt->sched_reqs[slot];
    if (lblk >= sr->n_pages_alloc)
        return 0;
    uint32_t *bt_row = rt->bt_full + (size_t)slot * rt->cfg.max_pages_req;
    uint32_t cur_pid = bt_row[lblk];
    if (cur_pid == RADIX_NULL || cur_pid >= rt->full_pool.num_pages)
        return 0;
    if (rt->full_pool.ref_cnt[cur_pid] <= 1u)
        return 0;

    /* Shared partial page: CoW before any append/verify write! */
    if (rt->full_pool.free_top == 0)
        radix_evict_lru(&rt->radix, 1u, 0);
    int32_t new_pid = kv_pool_alloc(&rt->full_pool);
    if (new_pid < 0)
        return -1;
    if (plan->n_cow_ops >= T4_MAX_COW_OPS) {
        kv_pool_release(&rt->full_pool, (uint32_t)new_pid);
        return -2;
    }

    T4CowCopyOp *op = &plan->cow_ops[plan->n_cow_ops++];
    op->src_page = cur_pid;
    op->dst_page = (uint32_t)new_pid;
    op->n_tokens = prefix_toks;
    op->seq_slot = slot;

    bt_row[lblk] = (uint32_t)new_pid;
    kv_pool_release(&rt->full_pool, cur_pid);
    return 0;
}

int t4_build_step(T4Runtime *rt, T4StepPlan *plan) {
    if (!rt || !plan)
        return -1;
    t4_zero(plan, sizeof(*plan));

    /* Compute decode reservation FIRST, then cap prefill by min(prefill_cap, budget - decode).
     * Mixed steps (reserved_decode > 0) use max_mixed_prefill_rows when set;
     * prefill-only steps (or default max_mixed_prefill_rows == 0) use max_prefill_rows. */
    uint32_t reserved_decode = 0;
    for (uint32_t s = 0; s < rt->cfg.max_reqs; s++) {
        if (rt->sched_reqs[s].state == T4_SEQ_DECODING) {
            uint32_t b = rt->sched_reqs[s].draft_b;
            if (b == 0)
                b = 1;
            if (reserved_decode + b <= rt->cfg.token_budget)
                reserved_decode += b;
        }
    }
    uint32_t rem_budget = (rt->cfg.token_budget > reserved_decode)
                              ? (rt->cfg.token_budget - reserved_decode)
                              : 0u;
    uint32_t prefill_cap = (reserved_decode > 0u && rt->cfg.max_mixed_prefill_rows != 0u)
                               ? rt->cfg.max_mixed_prefill_rows
                               : rt->cfg.max_prefill_rows;
    if (prefill_cap > rem_budget)
        prefill_cap = rem_budget;
    rt->sched.token_budget = reserved_decode + prefill_cap;

    /* Snapshot active slot states BEFORE sched_build_batch so we catch any
     * automatic KV-pressure preemption invoked internally by sched_ensure_pages! */
    uint32_t prev_state[T4_MAX_REQS];
    for (uint32_t s = 0; s < rt->cfg.max_reqs; s++)
        prev_state[s] = rt->sched_reqs[s].state;

    /* Run shared serving/scheduler.asm batch planner! */
    t4_zero(&rt->sbatch, sizeof(rt->sbatch));
    rt->sbatch.tok_meta_ptr = rt->tok_meta_buf;
    rt->sbatch.attn_tiles_ptr = rt->attn_tiles_buf;
    uint32_t m_valid = sched_build_batch(&rt->sched, &rt->sbatch);
    rt->sched.token_budget = rt->cfg.token_budget;

    /* Handle any automatic KV-pressure preemption (including same-step preempt +
     * PASS 2 readmission and repeat preemptions) and any WAITING -> PREFILLING
     * readmission BEFORE building rows/tiles/heads. */
    for (uint32_t s = 0; s < rt->cfg.max_reqs; s++) {
        T4SeqState *vseq = &rt->seqs[s];
        SchedReq *vsr = &rt->sched_reqs[s];
        int was_preempted = ((vsr->flags & 1u) != 0) ||
                            ((prev_state[s] == T4_SEQ_DECODING || prev_state[s] == T4_SEQ_PREFILLING) &&
                             (vsr->state == T4_SEQ_WAITING ||
                              (prev_state[s] == T4_SEQ_DECODING && vsr->state == T4_SEQ_PREFILLING)));
        int was_readmitted = (vsr->state == T4_SEQ_PREFILLING) &&
                             (was_preempted || prev_state[s] == T4_SEQ_WAITING);
        if (was_preempted) {
            /* Clear REQ_FLAG_PREEMPTED so repeat preemptions are detected cleanly. */
            vsr->flags &= ~1u;
            release_draft_ring_for_seq(rt, s, 0);
            vseq->resuming = vseq->has_anchor ? 1u : 0u;
            vseq->resume_target_kv = vsr->prompt_len + vsr->gen_toks;
            if (!was_readmitted) {
                vseq->radix_hit_toks = 0;
                vseq->first_private_row = 0;
                acquire_draft_ring_for_seq(rt, s, RADIX_NULL, 0, vseq->tok_buf);
            }
            sync_seq_from_sched(rt, s);
        }
        if (was_readmitted) {
            uint32_t hit_toks = vsr->radix_hit_pages << T4_PAGE_SHIFT;
            if (!was_preempted)
                release_draft_ring_for_seq(rt, s, 0);
            vseq->radix_hit_toks = hit_toks;
            vseq->first_private_row = hit_toks;
            acquire_draft_ring_for_seq(rt, s, vsr->radix_tail_node, hit_toks, vseq->tok_buf);
            sync_seq_from_sched(rt, s);
        }
    }
    if (m_valid == 0)
        return 0;

    /* Exact 8-row shape for small steps (m_valid <= 8), step-16 through 256 (C=2..32 verify),
     * and step-64 above 256 (mixed/prefill through 1024) to keep disjoint Lamport rings compact. */
    uint32_t m_pad;
    if (m_valid <= 8u)
        m_pad = 8u;
    else if (m_valid <= 256u)
        m_pad = (m_valid + 15u) & ~15u;
    else
        m_pad = (m_valid + 63u) & ~63u;
    plan->m_valid = m_valid;
    plan->m_pad = m_pad;
    plan->n_decode_reqs = rt->sbatch.n_decode_reqs;
    plan->n_prefill_reqs = rt->sbatch.n_prefill_reqs;
    plan->n_decode_toks = rt->sbatch.n_decode_toks;
    plan->n_prefill_toks = rt->sbatch.n_prefill_toks;
    plan->grid_splits = 1;

    uint32_t n_reqs = rt->sbatch.n_decode_reqs + rt->sbatch.n_prefill_reqs;
    plan->n_active_in_step = n_reqs;

    for (uint32_t i = 0; i < n_reqs; i++) {
        uint32_t slot = rt->sbatch.req_slots[i];
        uint32_t start = rt->sbatch.req_tok_start[i];
        uint32_t cnt = rt->sbatch.req_tok_count[i];
        SchedReq *sr = &rt->sched_reqs[slot];
        T4SeqState *seq = &rt->seqs[slot];
        sync_seq_from_sched(rt, slot);

        int is_dec = (sr->state == T4_SEQ_DECODING);
        plan->active_slots[i] = slot;
        plan->active_is_decode[i] = (uint32_t)is_dec;
        plan->active_head_off[i] = plan->n_head;

        /* CoW partial shared page BEFORE any append/verify write! */
        uint32_t first_pos = (uint32_t)(rt->tok_meta_buf[start] & 0xFFFFFFFFull);
        if (ensure_cow_for_write(rt, slot, first_pos, plan) != 0)
            return -2;

        /* Populate per-row T4RowMeta, tok_ids, and compacted LM-head gather. */
        uint32_t head_added = 0;
        for (uint32_t k = 0; k < cnt; k++) {
            uint32_t row = start + k;
            uint32_t pos = (uint32_t)(rt->tok_meta_buf[row] & 0xFFFFFFFFull);
            uint32_t sb = pos >> T4_PAGE_SHIFT;
            uint32_t nsp = splits_for_pos(pos);

            plan->row_meta[row].pos = pos;
            plan->row_meta[row].seq_slot = slot;
            plan->row_meta[row].score_blocks = sb;
            plan->row_meta[row].n_splits = nsp;
            if (nsp > plan->grid_splits)
                plan->grid_splits = nsp;
            if (sb > plan->max_score_blocks)
                plan->max_score_blocks = sb;

            if (is_dec) {
                plan->tok_ids[row] = (k == 0) ? seq->pending_anchor : seq->draft_toks[k - 1];
                T4HeadGatherEntry *he = &plan->head_gather[plan->n_head++];
                he->batch_row = row;
                he->seq_slot = slot;
                he->verify_idx = k;
                he->is_decode = 1;
                head_added++;
            } else {
                plan->tok_ids[row] = seq->tok_buf[pos];
                /* Prefill needs LM head ONLY on the final token of an initial (non-resume) prompt! */
                uint32_t target = sr->prompt_len + sr->gen_toks;
                if (!seq->resuming && (pos + 1u == target)) {
                    T4HeadGatherEntry *he = &plan->head_gather[plan->n_head++];
                    he->batch_row = row;
                    he->seq_slot = slot;
                    he->verify_idx = 0;
                    he->is_decode = 0;
                    head_added++;
                }
            }
        }
        plan->active_head_cnt[i] = head_added;

        /* Emit ScoreTileDesc strictly split at sequence boundaries and <= 16 rows/tile.
         * max_blocks comes from the LAST valid row in each tile! */
        uint32_t off = 0;
        while (off < cnt) {
            uint32_t tlen = cnt - off;
            if (tlen > 16u)
                tlen = 16u;
            if (plan->n_score_tiles >= T4_MAX_SCORE_TILES)
                return -3;
            T4ScoreTileDesc *td = &plan->score_tiles[plan->n_score_tiles++];
            td->q_base = start + off;
            td->q_len = tlen;
            td->seq_slot = slot;
            td->max_blocks = plan->row_meta[start + off + tlen - 1u].score_blocks;
            off += tlen;
        }
    }

    /* Mark ALL padded rows explicitly with seq_slot = T4_INVALID_SLOT (-1)
     * so kernels skip block-table reads, KV/index/aux writes, and MoE routes. */
    for (uint32_t r = m_valid; r < m_pad; r++) {
        plan->tok_ids[r] = 0;
        plan->row_meta[r].pos = T4_INVALID_SLOT;
        plan->row_meta[r].seq_slot = T4_INVALID_SLOT;
        plan->row_meta[r].score_blocks = 0;
        plan->row_meta[r].n_splits = 1;
    }
    return 0;
}

int t4_complete_step(T4Runtime *rt, const T4StepPlan *plan, const uint32_t *head_argmax) {
    if (!rt || !plan)
        return -1;

    for (uint32_t i = 0; i < plan->n_active_in_step; i++) {
        uint32_t slot = plan->active_slots[i];
        SchedReq *sr = &rt->sched_reqs[slot];
        T4SeqState *seq = &rt->seqs[slot];

        if (!plan->active_is_decode[i]) {
            uint32_t pending = sr->pending_toks;
            uint32_t target = sr->prompt_len + sr->gen_toks;
            uint32_t next_done = sr->prefill_done + pending;
            uint32_t is_eos = 0;

            if (next_done >= target) {
                if (seq->resuming) {
                    /* Resumed after preemption: all KV tokens re-prefilled, pending_anchor intact! */
                    seq->resuming = 0;
                    seq->resume_target_kv = 0;
                } else {
                    /* Initial prompt finished: emit tok0 from final prompt row. */
                    uint32_t hoff = plan->active_head_off[i];
                    uint32_t tok0 = (plan->active_head_cnt[i] > 0 && head_argmax)
                                        ? head_argmax[hoff]
                                        : 0u;
                    seq->emitted_toks[seq->gen_toks & (T4_MAX_EMIT_BUF - 1u)] = tok0;
                    seq->gen_toks = 1;
                    seq->pending_anchor = tok0;
                    seq->has_anchor = 1;
                    if (seq->max_new_toks <= 1u || (!seq->ignore_eos && tok0 == rt->cfg.eos_token))
                        is_eos = 1;
                }
            }
            sched_step_complete(&rt->sched, slot, 0, is_eos);
            sync_seq_from_sched(rt, slot);
            if (seq->seq_len > seq->draft_ring_valid_end)
                seq->draft_ring_valid_end = seq->seq_len;
            continue;
        }

        /* Verify-8 / Decode completion accounting */
        uint32_t pending = sr->pending_toks;
        uint32_t hoff = plan->active_head_off[i];
        uint32_t base_pos = sr->seq_len;

        uint32_t tau = 0;
        if (pending > 1u && head_argmax) {
            if (rt->synth_enabled) {
                uint64_t req_seed = rt->synth_seed ^ (seq->synth_req_idx << 32);
                float u = t4_philox_rand32(req_seed, base_pos);
                while (tau < pending - 1u && u < rt->synth_rates[tau])
                    tau++;
            } else {
                while (tau < pending - 1u && head_argmax[hoff + tau] == seq->draft_toks[tau])
                    tau++;
            }
        }

        /* Candidate emitted tokens: draft[0..tau-1] + target_argmax[tau] (tau + 1 tokens) */
        uint32_t cand[8];
        for (uint32_t k = 0; k < tau; k++)
            cand[k] = seq->draft_toks[k];
        cand[tau] = head_argmax ? head_argmax[hoff + tau] : 0u;
        uint32_t cand_cnt = tau + 1u;

        /* Trim at remaining max_new_toks budget and first EOS (unless ignore_eos). */
        uint32_t rem = (seq->max_new_toks > seq->gen_toks) ? (seq->max_new_toks - seq->gen_toks) : 0u;
        if (cand_cnt > rem)
            cand_cnt = rem;

        uint32_t emit_cnt = 0;
        uint32_t hit_eos = 0;
        for (uint32_t k = 0; k < cand_cnt; k++) {
            seq->emitted_toks[(seq->gen_toks + emit_cnt) & (T4_MAX_EMIT_BUF - 1u)] = cand[k];
            emit_cnt++;
            if (!seq->ignore_eos && cand[k] == rt->cfg.eos_token) {
                hit_eos = 1;
                break;
            }
        }

        uint32_t finished = (hit_eos || (seq->gen_toks + emit_cnt >= seq->max_new_toks)) ? 1u : 0u;
        /* Consumed KV inputs:
         *   row 0 = pending_anchor (pos base_pos)
         *   row 1..emit_cnt-1 = accepted drafts draft[0..emit_cnt-2]
         *   (Last emitted token is bonus -> stays pending_anchor if continuing,
         *    or final EOS/cap token if finishing; never commit rejected rows!) */
        uint32_t consumed_kv = emit_cnt;
        if (consumed_kv > 0) {
            seq->tok_buf[base_pos] = seq->pending_anchor;
            for (uint32_t k = 1; k < consumed_kv; k++)
                seq->tok_buf[base_pos + k] = seq->draft_toks[k - 1];
        }
        seq->gen_toks += emit_cnt;
        if (pending > 1u) {
            seq->draft_rounds++;
            seq->draft_accepted += tau;
            seq->draft_emitted += emit_cnt;
        }
        if (!finished && emit_cnt > 0)
            seq->pending_anchor = cand[emit_cnt - 1u];

        sched_step_complete(&rt->sched, slot, consumed_kv, finished);
        sync_seq_from_sched(rt, slot);
        /* Track valid draft ring [oldest, valid_end): clamp/drop rejected slots! */
        seq->draft_ring_valid_end = seq->seq_len;
        if (seq->draft_projected_end > seq->seq_len)
            seq->draft_projected_end = seq->seq_len;
        if (seq->seq_len > T4_DRAFT_WINDOW &&
            seq->draft_ring_oldest < seq->seq_len - T4_DRAFT_WINDOW) {
            seq->draft_ring_oldest = seq->seq_len - T4_DRAFT_WINDOW;
        }
    }
    return 0;
}

int t4_preempt_request(T4Runtime *rt, uint32_t slot) {
    if (!rt || slot >= rt->cfg.max_reqs)
        return -1;
    T4SeqState *seq = &rt->seqs[slot];
    SchedReq *sr = &rt->sched_reqs[slot];
    /* Sync KV-committed generated count to SchedReq before calling shared preempt. */
    uint32_t kv_gen = (seq->seq_len > seq->prompt_len) ? (seq->seq_len - seq->prompt_len) : 0u;
    sr->gen_toks = kv_gen;
    sr->seq_len = seq->seq_len;

    if (sched_preempt_req(&rt->sched, slot) != 0)
        return -2;
    /* Clear sticky REQ_FLAG_PREEMPTED now that preemption state is reconciled. */
    sr->flags &= ~1u;
    /* Invalidate unretained private draft ring on preemption. */
    release_draft_ring_for_seq(rt, slot, 0);
    acquire_draft_ring_for_seq(rt, slot, RADIX_NULL, 0, seq->tok_buf);

    seq->radix_hit_toks = 0;
    seq->first_private_row = 0;
    seq->resuming = seq->has_anchor ? 1u : 0u;
    seq->resume_target_kv = seq->prompt_len + kv_gen;
    sync_seq_from_sched(rt, slot);
    return 0;
}

int t4_cancel_request(T4Runtime *rt, uint32_t slot) {
    if (!rt || slot >= rt->cfg.max_reqs)
        return -1;
    release_draft_ring_for_seq(rt, slot, 0);
    sched_cancel_req(&rt->sched, slot);
    if (rt->sched_reqs[slot].state == T4_SEQ_FINISHED)
        sched_reap_finished(&rt->sched, slot);
    rt->seqs[slot].state = T4_SEQ_FREE;
    rt->seqs[slot].n_pages_alloc = 0;
    rt->seqs[slot].committed_pages = 0;
    return 0;
}

int t4_release_finished(T4Runtime *rt, uint32_t slot) {
    if (!rt || slot >= rt->cfg.max_reqs)
        return -1;
    if (rt->sched_reqs[slot].state != T4_SEQ_FINISHED)
        return -2;
    /* Retain 10 MiB draft KV ring + <=8 unproj aux rows for warm next turn! */
    release_draft_ring_for_seq(rt, slot, 1);
    sched_reap_finished(&rt->sched, slot);
    rt->seqs[slot].state = T4_SEQ_FREE;
    rt->seqs[slot].n_pages_alloc = 0;
    rt->seqs[slot].committed_pages = 0;
    return 0;
}

uint32_t t4_get_phys_page(const T4Runtime *rt, uint32_t slot, uint32_t logical_page) {
    if (!rt || slot >= rt->cfg.max_reqs || logical_page >= rt->cfg.max_pages_req)
        return RADIX_NULL;
    return rt->bt_full[(size_t)slot * rt->cfg.max_pages_req + logical_page];
}

uint32_t t4_clamp_tail_overlap_start(const T4SeqState *seq, uint32_t proposed_start) {
    if (!seq)
        return proposed_start;
    return proposed_start < seq->first_private_row ? seq->first_private_row : proposed_start;
}

uint32_t t4_draft_valid_ctx_len(const T4SeqState *seq, uint32_t query_start_pos) {
    if (!seq || query_start_pos <= seq->draft_ring_oldest)
        return 0u;
    uint32_t end = query_start_pos < seq->draft_ring_valid_end ? query_start_pos : seq->draft_ring_valid_end;
    if (end <= seq->draft_ring_oldest)
        return 0u;
    uint32_t len = end - seq->draft_ring_oldest;
    return len > T4_DRAFT_WINDOW ? T4_DRAFT_WINDOW : len;
}

void t4_next_markov_slot(T4Runtime *rt, uint32_t *out_cur, uint32_t *out_clr) {
    uint32_t cur = rt->markov_call_idx % 3u;
    uint32_t clr = (cur + 2u) % 3u;
    rt->markov_call_idx++;
    if (out_cur)
        *out_cur = cur;
    if (out_clr)
        *out_clr = clr;
}

void t4_mark_draft_projected(T4Runtime *rt, uint32_t slot, uint32_t projected_end) {
    if (!rt || slot >= rt->cfg.max_reqs)
        return;
    T4SeqState *seq = &rt->seqs[slot];
    if (projected_end > seq->seq_len)
        projected_end = seq->seq_len;
    seq->draft_projected_end = projected_end;
    if (projected_end > seq->draft_ring_valid_end)
        seq->draft_ring_valid_end = projected_end;
    if (projected_end > T4_DRAFT_WINDOW &&
        seq->draft_ring_oldest < projected_end - T4_DRAFT_WINDOW) {
        seq->draft_ring_oldest = projected_end - T4_DRAFT_WINDOW;
    }
}
