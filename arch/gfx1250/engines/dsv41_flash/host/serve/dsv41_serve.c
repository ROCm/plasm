/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSv4.1 Flash serving core. See dsv41_serve.h.
 */
#define _POSIX_C_SOURCE 200809L
#include "dsv41_serve.h"
#ifdef DSV41_WITH_STEP1
#include "step1_synth.h"
#include "step1_early.h"
#endif
#include "dsv41_rows.h"   /* DSV41_DRAFT_MAX, DSV41_DRAFT_VERIFY_M */
#if DSV41_DRAFT_MAX > 64
#define CS_MAX_R DSV41_DRAFT_MAX   /* the confidence schedule sees every verify run of a step */
#endif
#include "dsv41_conf_sched.h"
_Static_assert(CS_MAX_R >= DSV41_DRAFT_MAX, "confidence schedule below the verify runs of one step");

#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <string.h>

extern void     kv_pool_init(void *pool, uint32_t cap, void *arena);
extern int      radix_init(void *tree, uint32_t max_nodes, uint32_t hash_cap, void *arena, void *full_pool, void *swa_pool);
extern int      sched_init(void *s, void *cfg);
extern int      sched_submit_req(void *s, uint64_t req_id, const uint32_t *tok_buf, uint32_t prompt_len,
                                 uint32_t max_new_toks, uint32_t draft_b);
extern uint32_t sched_build_batch(void *s, void *batch);
extern uint32_t sched_build_batch_rr(void *s, void *batch, uint32_t *next, uint32_t min_tail);
extern int      sched_step_complete(void *s, uint32_t slot_idx, uint32_t accepted_len, uint32_t is_eos);
extern void     sched_reap_finished(void *s, uint32_t slot_idx);

_Static_assert(sizeof(SvSchedReq) == 256 && offsetof(SvSchedReq, swa_frontier) == 128 && offsetof(SvSchedReq, _pad) == 116 &&
               offsetof(SvSchedReq, committed_pages) == 112, "SchedReq mirror");
extern const uint32_t sched_req_layout[4];   /* scheduler.asm: size, offsets of swa_frontier, _pad, committed_pages */
_Static_assert(sizeof(SvSchedBatch) == 0x48 + 12 * SV_MAX_REQS, "SchedBatch mirror (SCHED_MAX_REQS = SV_MAX_REQS)");
_Static_assert(__builtin_offsetof(SvSchedBatch, req_slots) == 0x48, "SchedBatch.req_slots");
_Static_assert(__builtin_offsetof(SvSchedReq, draft_toks) == 0x50, "SchedReq.draft_toks");

extern uint32_t sched_fast_radix, sched_swa_trim_keep, sched_swa_pressure, sched_swa_radix_commit_first;
extern uint64_t radix_insert_fails;

/* Mirror of serving/serving_consts.inc RadixTree (128 bytes) for shutdown stats. */
typedef struct {
    void *nodes, *hash_tbl, *tok_arena, *node_free_stack, *full_pool, *swa_pool;
    uint32_t max_nodes, hash_cap, hash_mask, node_free_top, live_nodes, lru_head, lru_tail, lru_count;
    uint64_t access_step;
    uint32_t hash_tombstones, hash_entries;
    uint64_t stat_hits, stat_lookups, stat_evictions;
    uint32_t lru_swa_head, lru_swa_tail;
} SvRadixTreeMirror;
_Static_assert(sizeof(SvRadixTreeMirror) == 128, "RadixTree mirror");
_Static_assert(__builtin_offsetof(SvRadixTreeMirror, max_nodes) == 0x30, "RadixTree.max_nodes");
_Static_assert(__builtin_offsetof(SvRadixTreeMirror, node_free_top) == 0x3c, "RadixTree.node_free_top");
_Static_assert(__builtin_offsetof(SvRadixTreeMirror, live_nodes) == 0x40, "RadixTree.live_nodes");

void dsv41_serve_radix_stats(const Dsv41Serve *s, uint32_t *max_nodes, uint32_t *free_nodes,
                             uint32_t *live_nodes, uint64_t *failed_inserts) {
    SvRadixTreeMirror tm;
    memcpy(&tm, s->tree, sizeof tm);
    if (max_nodes) *max_nodes = tm.max_nodes;
    if (free_nodes) *free_nodes = tm.node_free_top;
    if (live_nodes) *live_nodes = tm.live_nodes;
    if (failed_inserts) *failed_inserts = radix_insert_fails;
}

static uint32_t g_big, g_big_mixed, g_fuse_mixed, g_plain, g_early, g_vruns = 16;
/* DSpark confidence-scheduled verify widths (off unless dsv41_serve_conf_sched): SPS(B) table of the model */
static int g_conf, g_conf_has_t, g_conf_lone = 1;
static float g_conf_sps[CS_SPS_N], g_conf_t[CS_GAMMA];
static FILE *g_conf_log;
void dsv41_serve_conf_temps(const float *t) {
    g_conf_has_t = t != NULL;
    for (int q = 0; q < CS_GAMMA; ++q) g_conf_t[q] = t ? t[q] : 1.0f;
}
void dsv41_serve_conf_log(void *file) { g_conf_log = file; }
void dsv41_serve_conf_sched(double fixed_us, double expert_us) {
    g_conf = fixed_us > 0 && expert_us >= 0;
    if (g_conf) cs_sps_model(g_conf_sps, CS_SPS_N, fixed_us, expert_us);
}
void dsv41_serve_conf_lone(uint32_t on) { g_conf_lone = !!on; }
void dsv41_serve_big(uint32_t rows) { g_big = rows; }
void dsv41_serve_plain(uint32_t on) { g_plain = !!on; }
extern uint32_t sched_evict_to, sched_evict_to_swa;
extern uint64_t sched_evict_batches, sched_evict_ahead;
static uint32_t g_evict, g_evict_swa;
void dsv41_serve_evict_batch(uint32_t full, uint32_t swa) { g_evict = full; g_evict_swa = swa; }
void dsv41_serve_evict_stats(uint32_t *full, uint32_t *swa, uint64_t *batches, uint64_t *ahead) {
    *full = sched_evict_to; *swa = sched_evict_to_swa; *batches = sched_evict_batches; *ahead = sched_evict_ahead;
}
void dsv41_serve_early_end(uint32_t keep) { g_early = keep; }
static uint32_t g_early_cf, g_early_mixed;
void dsv41_serve_early_commit_first(uint32_t on) { g_early_cf = !!on; }
void dsv41_serve_early_end_mixed(uint32_t on) { g_early_mixed = !!on; }
void dsv41_serve_big_mixed(uint32_t rows) { g_big_mixed = rows; }
void dsv41_serve_fuse_mixed(uint32_t on) { g_fuse_mixed = !!on; }
#ifdef DSV41_WITH_STEP1
void dsv41_serve_attach_step1(Dsv41Serve *s, Step1ServeBridge *bridge,
                              int (*bind_req)(void *ctx, uint32_t slot,
                                              Step1PagedSwa paged_swa[STEP1_BR_RANKS],
                                              Step1PagedComp paged_comp[STEP1_BR_RANKS]),
                              void *ctx, const float *draft_rope_cos, const float *draft_rope_sin) {
    if (!s) return;
    s->step1 = bridge;
    s->step1_bind_req = bind_req;
    s->step1_ctx = ctx;
    s->step1_draft_rope_cos = draft_rope_cos;
    s->step1_draft_rope_sin = draft_rope_sin;
}
#endif
int dsv41_serve_wide_decode(uint32_t runs) {
    if (runs < 16 || runs > DSV41_DRAFT_MAX) return -1;
    g_vruns = runs;
    return 0;
}
extern uint32_t sched_decode_cap, sched_mixed_budget;

int dsv41_serve_init(Dsv41Serve *s, Dsv41Engine *e, Dsv41EngineText *x, const Dsv41TextConfig *cfg,
                     uint32_t max_reqs, uint32_t max_pages_req, uint32_t pool_pages, uint32_t *bt_full,
                     uint32_t *bt_swa, uint32_t eos, const char **why) {
    return dsv41_serve_init2(s, e, x, cfg, max_reqs, max_pages_req, pool_pages, pool_pages, bt_full, bt_swa, eos, why);
}

int dsv41_serve_init2(Dsv41Serve *s, Dsv41Engine *e, Dsv41EngineText *x, const Dsv41TextConfig *cfg,
                      uint32_t max_reqs, uint32_t max_pages_req, uint32_t pool_pages, uint32_t swa_pages,
                      uint32_t *bt_full, uint32_t *bt_swa, uint32_t eos, const char **why) {
    memset(s, 0, sizeof *s);
    if (!max_reqs || max_reqs > SV_MAX_REQS || !max_pages_req || !pool_pages || !bt_full || !bt_swa || !cfg ||
        pool_pages > 1u << 30 || swa_pages < 16 || swa_pages > pool_pages) {   /* SWA pressure is handled by preemption */
        *why = "serve config"; return -1;
    }
    if (sched_req_layout[0] != sizeof(SvSchedReq) || sched_req_layout[1] != offsetof(SvSchedReq, swa_frontier) ||
        sched_req_layout[2] != offsetof(SvSchedReq, _pad) || sched_req_layout[3] != offsetof(SvSchedReq, committed_pages)) {
        *why = "scheduler built with another SchedReq layout"; return -1;
    }
    s->big = g_big; s->plain = g_plain; s->fuse_mixed = g_fuse_mixed;
    if (s->big && (s->big <= SV_BUDGET || s->big > PL_MAX_M_BIG || !e || e->max_m < s->big ||
                   (!s->plain && !(e->flags & PL_MID_PREFILL)))) {
        *why = "big steps need SV_BUDGET < rows <= PL_MAX_M_BIG, engine max_m >= rows and PL_MID_PREFILL (unless plain)"; return -1;
    }
    if (s->plain && (g_big_mixed || (e && (e->flags & PL_SEED_HEAD)))) {
        *why = "plain decode: no mixed budget, no PL_SEED_HEAD"; return -1;
    }
    if (g_early) {
        if (s->plain || !e || !(e->flags & PL_MID_PREFILL)) { *why = "early end needs PL_MID_PREFILL and DSpark decode"; return -1; }
        if (g_early < SV_PAGE || g_early > (1u << 20)) { *why = "early end: keep at least one page of the prompt end"; return -1; }
        s->early_keep = g_early; s->early_warm = dsv41_early_end_warm(); s->early_dist = dsv41_early_end_dist(g_early);
    }
    if (g_early_mixed) {
        if (!s->early_keep || s->plain || !e || !(e->flags & PL_MID_PREFILL)) {
            *why = "early end mixed needs EARLY_END > 0, PL_MID_PREFILL and DSpark decode"; return -1;
        }
        s->early_mixed_on = 1;
    }
    const uint32_t budget = s->big ? s->big : SV_BUDGET;
    if (g_big_mixed && (!s->big || g_big_mixed < SV_BUDGET || g_big_mixed > s->big)) {
        *why = "big mixed rows need big steps and SV_BUDGET <= rows <= the big step rows"; return -1;
    }
    /* DSpark decode keeps the verify step size: 16 runs / SV_BUDGET rows, or the wide decode limits */
    s->vruns = g_vruns;
    s->vrows = g_vruns <= 16 ? SV_BUDGET : 6 * g_vruns < DSV41_DRAFT_VERIFY_M ? 6 * g_vruns : DSV41_DRAFT_VERIFY_M;
    if (s->vruns > 16 && (!s->big || s->plain)) { *why = "wide decode steps need big steps and DSpark"; return -1; }
    if (s->vruns > 16 && s->big < s->vrows) { *why = "wide decode steps need big step rows >= 6 per run"; return -1; }
    sched_decode_cap = s->big && !s->plain ? (s->vrows < s->big ? s->vrows : s->big) : 0;
    sched_mixed_budget = g_big_mixed;           /* decode rows + prefill rows of an iteration with decode */
    s->e = e; s->x = x; s->cfg = *cfg; s->eos = eos;
    const char *rr = getenv("DSV41_DECODE_RR");
    s->rr_policy = rr && !strcmp(rr,"2") ? 2 : rr && !strcmp(rr,"1");
    s->max_reqs = max_reqs; s->max_pages_req = max_pages_req; s->pool_pages = pool_pages; s->swa_pages = swa_pages;
    s->cfg.swa_pages = swa_pages;           /* SWA page ids index the SWA pool planes */
    s->cfg.slots = 4 * max_reqs;            /* four CSA2 tail slots per request slot */
    s->bt_full = bt_full; s->bt_swa = bt_swa;
    s->full_arena = calloc(1, (size_t)(pool_pages + 64) * 6u);
    s->swa_arena = calloc(1, (size_t)(swa_pages + 64) * 6u);
    /* One node per full page: eviction runs only when pages are short, so with fewer nodes than pages
     * every insert fails once the nodes are used up. The hash table stays at most half full. */
    uint32_t radix_nodes = 65536u;
    while (radix_nodes < pool_pages) radix_nodes *= 2;
    const uint32_t radix_hash = 2 * radix_nodes;
    s->tree_arena = calloc(1, (size_t)radix_nodes * 132u + (size_t)radix_hash * 16u + 64u);
    if (!s->tree_arena) {
        free(s->full_arena); free(s->swa_arena);
        s->full_arena = s->swa_arena = NULL;
        *why = "radix tree alloc failed";
        return -2;
    }
    s->meta = calloc(budget * 4u, 8); s->tiles = calloc(4096, 8); s->q_off = calloc(1024, 8); s->seq_lens = calloc(1024, 8);
    if (!s->full_arena || !s->swa_arena || !s->meta || !s->tiles || !s->q_off || !s->seq_lens) {
        free(s->full_arena); free(s->swa_arena); free(s->tree_arena);
        free(s->meta); free(s->tiles); free(s->q_off); free(s->seq_lens);
        s->full_arena = s->swa_arena = s->tree_arena = NULL;
        s->meta = s->tiles = s->q_off = s->seq_lens = NULL;
        *why = "serve alloc"; return -2;
    }
    kv_pool_init(s->full_pool, pool_pages, s->full_arena);
    kv_pool_init(s->swa_pool, swa_pages, s->swa_arena);
    if (radix_init(s->tree, radix_nodes, radix_hash, s->tree_arena, s->full_pool, s->swa_pool)) { *why = "radix init"; return -3; }
    uint64_t c[8] = {
        (uint64_t)(uintptr_t)s->reqs, (uint64_t)(uintptr_t)bt_full, (uint64_t)(uintptr_t)bt_swa,
        (uint64_t)(uintptr_t)s->full_pool, (uint64_t)(uintptr_t)s->swa_pool, (uint64_t)(uintptr_t)s->tree,
        ((uint64_t)max_pages_req << 32) | max_reqs, ((uint64_t)(s->plain ? 1 : SV_DRAFT_B) << 32) | budget};
    /* O(prompt) radix admission instead of the stock rescan (same hits and refs);
     * configure before the first admission */
    sched_fast_radix = 1;
    /* Keep the last 4K prompt tokens eligible for SWA reuse, including the
     * 128 tokens needed before a branch. Pool pressure can still evict them. */
    sched_swa_trim_keep = 256;
    sched_swa_pressure = 1;
    sched_evict_to = g_evict < pool_pages / 8 ? g_evict : pool_pages / 8;
    sched_evict_to_swa = g_evict_swa < swa_pages / 8 ? g_evict_swa : swa_pages / 8;
    sched_evict_batches = sched_evict_ahead = 0;
    /* Early end with the switch: offer everything from there on (up to the trim keep), not only the last 8
     * before a chunk end. A hit just below the prompt end finds more then, but the unbroken run lets the trim remove the
     * older chunk ends, and multi-turn requests lose hits there. The frontier check in radix_insert does not depend on it. */
    sched_swa_radix_commit_first = s->early_keep && g_early_cf;   /* both ways: init may run again with the switch off */
    if (sched_init(s->sched, c)) { *why = "sched init"; return -4; }
    s->batch.tok_meta_ptr = (uint64_t)(uintptr_t)s->meta;
    s->batch.attn_tiles_ptr = (uint64_t)(uintptr_t)s->tiles;
    s->batch.q_offsets_ptr = (uint64_t)(uintptr_t)s->q_off;
    s->batch.seq_lens_ptr = (uint64_t)(uintptr_t)s->seq_lens;
    return 0;
}

int dsv41_serve_submit_owned(Dsv41Serve *s, uint64_t req_id, uint32_t *t, uint32_t len, uint32_t max_new,
                             uint32_t ignore_eos) {
    /* the scheduler's own budget is left loose: this core ends requests with is_eos at max_new */
    const int slot = sched_submit_req(s->sched, req_id, t, len, max_new + 16, s->plain ? 1 : SV_DRAFT_B);
    if (slot < 0 || (uint32_t)slot >= s->max_reqs) return -3;
    s->tok[slot] = t; s->tok_cap[slot] = len + max_new + 16; s->emitted[slot] = 0; s->max_new[slot] = max_new;
    s->n_draft[slot] = 0; s->carry[slot] = 0; s->conf_has[slot] = 0;   /* carry: rows of a big step not yet reported */
    s->ignore_eos[slot] = (uint8_t)(ignore_eos != 0);
    s->prompt_counted[slot] = 0;
    dsv41_text_init(&s->st[slot], req_id, 4u * (uint32_t)slot);
    return slot;
}

int dsv41_serve_submit_ex(Dsv41Serve *s, uint64_t req_id, const uint32_t *prompt, uint32_t len, uint32_t max_new,
                          uint32_t flags) {
    if (!prompt || !len || !max_new || !req_id || len > (1u << 24) || max_new > (1u << 24)) return -1;
    for (uint32_t k = 0; k < len; ++k) if (prompt[k] >= SV_VOCAB) return -1;   /* the Engram LUT and the embedding */
    if (len + max_new > dsv41_serve_context_limit(s)) return -1;
    const uint32_t cap = len + max_new + 16;
    uint32_t *t = calloc(cap, 4);
    if (!t) return -2;
    memcpy(t, prompt, 4ull * len);
    const uint32_t ign = flags & SV_SUBMIT_IGNORE_EOS;
    if (s->ofl) {
        const int d = dsv41_offload_defer(s, req_id, t, len, max_new, ign);
        if (d > 0) return SV_DEFERRED;
        if (d < 0) { free(t); return -2; }
    }
    const int slot = dsv41_serve_submit_owned(s, req_id, t, len, max_new, ign);
    if (slot < 0) free(t);
    return slot;
}

int dsv41_serve_submit(Dsv41Serve *s, uint64_t req_id, const uint32_t *prompt, uint32_t len, uint32_t max_new) {
    return dsv41_serve_submit_ex(s, req_id, prompt, len, max_new, 0);
}

/* a request admitted (or re-admitted after preemption) at prefill_done = h > 0 (radix prefix hit):
 * position h, no tail (h is a multiple of 16), Engram history of the h prompt tokens */
static int resume(Dsv41Serve *s, uint32_t slot, uint32_t h) {
#ifdef DSV41_WITH_STEP1
    /* Preemption / re-admission: drop any ring ownership with zero copy (never overwrite radix pages). */
    if (s->step1) step1_serve_bridge_drop_slot(s->step1, slot);
#endif
    Dsv41TextState *st = &s->st[slot];
    dsv41_text_init(st, s->reqs[slot].req_id, 4u * slot);
    if (!h) return 0;
    if (h & 15) return -1;
    int32_t *c = malloc(4ull * h);
    if (!c) return -1;
    for (uint32_t k = 0; k < h; ++k) c[k] = (int32_t)s->cfg.compressed[s->tok[slot][k]];
    const int rc = dsv41_engram_commit(&st->history, c, h, h);
    free(c);
    if (rc) return -1;
    st->position = h;
    s->radix_resumes++;
    return 0;
}

typedef struct { uint32_t slot, start, rows, defer, dec; } Item;   /* defer: big part of a prompt-final chunk;
                                                                     * dec: plain decode (one seed row, the anchor) */

static uint64_t now_ns(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec;
}

/* rows the scheduler reserves for the next verify: the real pending inputs, never past max_new */
static void set_draft_b(Dsv41Serve *s, uint32_t slot) {
    const uint32_t left = s->max_new[slot] > s->emitted[slot] ? s->max_new[slot] - s->emitted[slot] : 1;
    uint32_t b = s->n_draft[slot] < left ? s->n_draft[slot] : left;
    s->reqs[slot].draft_b = b ? b : 1;
}

static void finish_req(Dsv41Serve *s, uint32_t slot) {
#ifdef DSV41_WITH_STEP1
    if (s->step1) step1_serve_bridge_drop_slot(s->step1, slot);
#endif
    sched_reap_finished(s->sched, slot);
    s->tc_gen[slot]++;
    free(s->tok[slot]); s->tok[slot] = NULL;
    memset(&s->st[slot], 0, sizeof s->st[slot]);
}

/* emit one generated token; returns 1 when the request must stop */
static int put_token(Dsv41Serve *s, uint32_t slot, uint32_t t) {
    const SvSchedReq *r = &s->reqs[slot];
    s->tok[slot][r->prompt_len + s->emitted[slot]] = t;
    s->emitted[slot]++;
    const int stop = (t == s->eos && !s->ignore_eos[slot]) || s->emitted[slot] >= s->max_new[slot];
    if (s->emit) s->emit(s->emit_ctx, r->req_id, t, stop);
    return stop;
}

#ifdef DSV41_WITH_STEP1
/* Early tokens: the bridge calls this inside step1_bridge_run, for the request of that step. */
static struct {
    void (*flush)(void *ctx, uint64_t req_id);
    void *flush_ctx;
    uint32_t armed, slot, n;   /* n: tokens of this step that went out already */
    int stop;
} g_early_tok;
void dsv41_serve_early_flush(void (*flush)(void *ctx, uint64_t req_id), void *ctx) { g_early_tok.flush = flush; g_early_tok.flush_ctx = ctx; }
int dsv41_serve_early_tokens(void *ctx, const int32_t *tok, uint32_t n) {
    Dsv41Serve *s = ctx;
    if (!g_early_tok.armed) return -1;
    g_early_tok.armed = 0;
    const uint64_t id = s->reqs[g_early_tok.slot].req_id;
    for (uint32_t q = 0; q < n && !g_early_tok.stop; ++q, ++g_early_tok.n) g_early_tok.stop = put_token(s, g_early_tok.slot, (uint32_t)tok[q]);
    if (g_early_tok.flush) g_early_tok.flush(g_early_tok.flush_ctx, id);
    return 0;
}
#endif

/* Synthetic acceptance length al / 100 tokens per verify, the anchor counted as one. Minimum variance:
 * floor(al / 100) tokens, and one more with the probability that is left (3.51: 3 or 4 tokens, .49 / .51).
 * A deterministic SplitMix64 draw per request and position keeps the
 * cut stable across retries, grouping and preemption. */
uint32_t dsv41_synthetic_len(uint32_t al, uint64_t seed, uint64_t id, uint32_t position, uint32_t width) {
    uint64_t z = (seed ^ id) + (position + 1ull) * 0x9e3779b97f4a7c15ull;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ull;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebull;
    z ^= z >> 31;
    const uint32_t k = al / 100 + ((z >> 32) < (((uint64_t)(al % 100) << 32) + 50) / 100);
    return k < width ? k : width;
}

static int run_group(Dsv41Serve *s, const Item *it_in, uint32_t n, uint32_t verifies, const char **why) {
#ifdef DSV41_WITH_STEP1
    if (s->step1 && s->step1_bind_req && n > 0) {
        const uint32_t slot0 = it_in[0].slot, start0 = it_in[0].start, rows0 = it_in[0].rows;
        const uint32_t end_pages0 = (start0 + rows0 + SV_PAGE - 1u) / SV_PAGE;
        if (step1_serve_bridge_can_handle(s->step1, n, verifies, rows0, (int)s->plain,
                                          s->synthetic_al, slot0, start0, end_pages0)) {
            Dsv41TextState *st = &s->st[slot0];
            if (st->position != start0) { *why = "text position differs from the scheduler"; return -1; }
            Step1BridgeReq req;
            memset(&req, 0, sizeof(req));
            req.slot           = slot0;
            req.req_id         = st->id;
            req.seq_len        = start0;
            req.n_draft        = rows0;
            req.draft_toks     = s->draft[slot0];
            req.bt_full        = s->bt_full + (uint64_t)slot0 * s->max_pages_req;
            req.n_pages        = end_pages0;
            memcpy(req.engram_hist, st->history.history, sizeof(req.engram_hist));
            req.prior_slot     = st->prior;
            req.dst_prior_slot = st->slot_base;
            req.compressed_lut = s->cfg.compressed;
            req.vocab_size     = SV_VOCAB;
            req.draft_rope_cos = s->step1_draft_rope_cos;
            req.draft_rope_sin = s->step1_draft_rope_sin;
            if (s->step1_bind_req(s->step1_ctx, slot0, req.paged_swa, req.paged_comp) != 0) {
                *why = "step1 bind request failed";
                return -1;
            }
            for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) req.paged_comp[r].prior_slot = st->prior;
            const uint64_t t0 = now_ns();
            Step1BridgeResult sres;
            const uint32_t forced = s->synthetic_al
                ? dsv41_synthetic_len(s->synthetic_al, s->synthetic_seed, st->id, start0, rows0) : 0;
#if STEP1_TP == 8
            if (forced && s->step1->overlap_prep)
                req.next_forced = dsv41_synthetic_len(s->synthetic_al, s->synthetic_seed,
                                                      st->id, start0 + forced, rows0);
#endif
            const uint32_t before = s->emitted[slot0];
            g_early_tok.armed = 1; g_early_tok.slot = slot0; g_early_tok.n = 0; g_early_tok.stop = 0;
            const int brc = step1_bridge_run(s->step1, &req, &sres, why, s->synthetic_al, forced);
            g_early_tok.armed = 0;
            if (brc != 0) return -1;
            if (forced) {
                s->synthetic_full_runs++;
                s->synthetic_full_accepted += sres.accepted;
            }
            const uint64_t t1 = now_ns();
            s->ns_step += t1 - t0; s->ns_v_step += t1 - t0;
            s->steps++; s->verify_steps++; s->verify_runs++;
            s->rows += rows0; s->accepted += sres.accepted;
            s->step1_steps++; s->step1_accepted += sres.accepted;
            if (rows0 > s->max_step_rows) s->max_step_rows = rows0;
            if (rows0 > s->max_verify_rows) s->max_verify_rows = rows0;
            if (1u > s->max_step_runs) s->max_step_runs = 1u;
            if (1u > s->max_verify_runs) s->max_verify_runs = 1u;

            st->position = sres.seq_len_next;
            st->prior    = sres.prior_slot_next;
            memcpy(st->history.history, sres.engram_hist_next, sizeof(st->history.history));
            st->anchor   = sres.next_draft[0];
            int stop = g_early_tok.stop;                       /* the bridge compared the early tokens with sres.emitted */
            for (uint32_t q = g_early_tok.n; q < sres.accepted && !stop; ++q)
                stop = put_token(s, slot0, sres.emitted[q]);
            for (uint32_t q = 0; q < SV_DRAFT_B; ++q) s->draft[slot0][q] = sres.next_draft[q];
            s->n_draft[slot0] = sres.n_draft_next;
            s->conf_has[slot0] = 0;
            const uint32_t adv = stop ? (s->emitted[slot0] - before) : sres.accepted;
            const int state = sched_step_complete(s->sched, slot0, adv, (uint32_t)stop);
            if (state < 0) { *why = "sched_step_complete"; return -1; }
            if (state == SV_FINISHED || stop) {
                if (state != SV_FINISHED) { *why = "request stopped but the scheduler did not finish it"; return -1; }
                finish_req(s, slot0);
            } else if (s->n_draft[slot0]) {
                set_draft_b(s, slot0);
            }
            s->ns_finish += now_ns() - t1;
            return 1;
        }
        /* Fallback to dsv41_engine: drop/evict any matching ring owner cleanly */
        for (uint32_t j = 0; j < n; ++j) {
            const uint32_t slot = it_in[j].slot;
            Dsv41TextState *st = &s->st[slot];
            if (step1_serve_bridge_is_resident(s->step1, slot, st->id)) {
                Step1PagedSwa pswa[STEP1_BR_RANKS];
                Step1PagedComp pcomp[STEP1_BR_RANKS];
                uint32_t out_prior = DSV41_NO_TAIL;
                if (s->step1_bind_req(s->step1_ctx, slot, pswa, pcomp) != 0 ||
                    step1_serve_bridge_evict(s->step1, slot, st->id, st->position,
                                             st->slot_base, &out_prior, pswa, pcomp) != 0) {
                    *why = "step1 evict before fallback failed";
                    return -1;
                }
                st->prior = out_prior;
            }
        }
    }
#endif
    Dsv41TextRun runs[DSV41_MAX_RUNS];
    Item ord[DSV41_MAX_RUNS];
    uint8_t q_ok[DSV41_MAX_RUNS];
    Dsv41Engine *e = s->e;
    uint32_t skip = !verifies && !s->plain && (e->flags & PL_MID_PREFILL);   /* plain steps always take logits */
    uint32_t cut = skip && s->early_keep, far = 0, cut_runs = 0;
    for (uint32_t j = 0; j < n; ++j) {
        const SvSchedReq *r = &s->reqs[it_in[j].slot];
        const uint32_t ok = s->early_keep && !s->plain && j >= verifies && !it_in[j].dec && !it_in[j].defer &&
                            (uint64_t)it_in[j].start + it_in[j].rows + s->early_dist <= (uint64_t)r->prompt_len + r->gen_toks;
        q_ok[j] = (uint8_t)ok;
        if (s->early_keep && !s->plain) cut &= ok;
        if (ok) { far += it_in[j].rows; cut_runs++; }
    }
    const uint32_t mixed_cut = !cut && s->early_mixed_on && cut_runs > 0 && cut_runs < n;
    uint32_t keep_runs = 0, keep_rows = 0;
    const Item *it = it_in;
    if (mixed_cut) {
        /* Stage B ordering: [0..verifies-1] decode, [verifies..keep_runs-1] near-end prompt, [keep_runs..n-1] cuttable prompt LAST */
        uint32_t pos = 0;
        for (uint32_t j = 0; j < verifies; ++j) { ord[pos++] = it_in[j]; keep_rows += it_in[j].rows; }
        for (uint32_t j = verifies; j < n; ++j) if (!q_ok[j]) { ord[pos++] = it_in[j]; keep_rows += it_in[j].rows; }
        keep_runs = pos;
        for (uint32_t j = verifies; j < n; ++j) if (q_ok[j]) ord[pos++] = it_in[j];
        it = ord;
    }
    for (uint32_t j = 0; j < n; ++j) {
        const uint32_t slot = it[j].slot, start = it[j].start, rows = it[j].rows;
        const Dsv41TextState *st = &s->st[slot];
        /* Final prompt chunk needs its first token. Replays with output
         * pending restore the previous anchor and need no new token. */
        if ((!s->emitted[slot] && start+rows == s->reqs[slot].prompt_len) || it[j].dec) skip=0;
        if (st->position != start) { *why = "text position differs from the scheduler"; return -1; }
        /* tile cache: a prefill chunk may follow an admission, a radix resume, a restore or a preemption, all
         * of which can rewrite committed page-table entries; verify and plain decode rows never do */
        if (j >= verifies && !it[j].dec) s->tc_gen[slot]++;
        const uint32_t first_page = start < 127 ? 0 : (start - 127) / SV_PAGE, end_pages = (start + rows + SV_PAGE - 1) / SV_PAGE;
        uint32_t *full = s->bt_full + (uint64_t)slot * s->max_pages_req, *swa = s->bt_swa + (uint64_t)slot * s->max_pages_req;
        runs[j] = (Dsv41TextRun){&s->st[slot], j>=verifies ? s->tok[slot] + start : s->draft[slot], rows, 0,
                                 swa + first_page, first_page, end_pages - first_page, full, full, end_pages};
        if (s->synthetic_al && j < verifies)
            runs[j].forced = dsv41_synthetic_len(s->synthetic_al, s->synthetic_seed, st->id, start, rows);
    }
    uint64_t t0 = now_ns(), t1;
    if (dsv41_text_prepare_mixed(&s->cfg, runs, n, verifies, s->parity, &s->x->t)) { *why = "text prepare"; return -1; }
    s->x->t.no_logits = skip;
    s->x->t.early_end = cut && skip;
    s->x->t.keep_runs = mixed_cut ? keep_runs : 0;
    s->x->t.keep_rows = mixed_cut ? keep_rows : 0;
    /* a row that needs right KV in every layer must not read below the request's frontier */
    for (uint32_t j = 0; j < n && s->early_keep; ++j) {
        const SvSchedReq *r = &s->reqs[it[j].slot];
        const uint32_t E = it[j].start + it[j].rows;
        if (r->swa_frontier && ((E >= r->prompt_len + r->gen_toks && (uint64_t)r->swa_frontier * SV_PAGE + 127 > E - 1u) ||
                                ((j < verifies || it[j].dec) && (uint64_t)r->swa_frontier * SV_PAGE + 127 > it[j].start))) {
            *why = "early end: a prompt end reads KV below the frontier"; return -1;
        }
    }
    s->x->t.plain = s->plain;
    t1 = now_ns(); s->ns_prepare += t1 - t0; if (verifies) s->ns_v_prepare += t1 - t0; t0 = t1;
    const uint64_t ix0 = e->ns_index, kg0 = e->ns_kargs;
    if (dsv41_engine_text_step(e, s->x, why)) return -1;
    t1 = now_ns(); s->ns_step += t1 - t0;
    if (verifies) { s->ns_v_step += t1 - t0; s->ns_v_index += e->ns_index - ix0; s->ns_v_kargs += e->ns_kargs - kg0; }
    t0 = t1;
    if (s->wait && s->wait(s->wait_ctx, e, s->x)) { s->x->stepped = 0; *why = "device wait"; return -1; }
    t1 = now_ns(); s->ns_wait += t1 - t0; t0 = t1;
    Dsv41TextResult res[DSV41_MAX_RUNS];
    if (dsv41_engine_text_finish(e, s->x, res, &s->parity, why)) return -1;
    uint32_t cs_n = 0, cs_slot[CS_MAX_R];
    float cs_z[CS_MAX_R * CS_GAMMA];
    s->steps++; s->rows += s->x->t.rows;
    if (s->x->t.early_end) {   /* before any commit: no window page below the frontier may reach the prefix cache */
        s->early_steps++; s->early_rows += s->x->t.rows;
        for (uint32_t j = 0; j < n; ++j) {
            const uint32_t nf = (it[j].start + it[j].rows + s->early_warm + SV_PAGE - 1u) / SV_PAGE;
            if (nf > s->reqs[it[j].slot].swa_frontier) s->reqs[it[j].slot].swa_frontier = nf;
        }
    } else if (mixed_cut) {   /* Stage B: only cut runs [keep_runs..n-1] advance their frontier */
        s->early_b_steps++; s->early_b_dec_steps += verifies != 0;
        s->early_b_cut_rows += s->x->t.rows - keep_rows;
        s->early_b_hi_rows += s->x->t.rows; s->early_b_lo_rows += keep_rows;
        for (uint32_t j = keep_runs; j < n; ++j) {
            const uint32_t nf = (it[j].start + it[j].rows + s->early_warm + SV_PAGE - 1u) / SV_PAGE;
            if (nf > s->reqs[it[j].slot].swa_frontier) s->reqs[it[j].slot].swa_frontier = nf;
        }
    } else if (far) {
        s->early_mixed++; s->early_far_rows += far; s->early_mixed_rows += s->x->t.rows; s->early_mixed_dec += verifies != 0;
    }
    if (s->x->t.rows > s->max_step_rows) s->max_step_rows = s->x->t.rows;
    if (n > s->max_step_runs) s->max_step_runs = n;
    if (!verifies) s->seed_steps++;
    else {
        s->verify_steps++; if (verifies<n) s->mixed_steps++;
        if (verifies > s->max_verify_runs) s->max_verify_runs = verifies;
        if (s->x->t.verify_rows > s->max_verify_rows) s->max_verify_rows = s->x->t.verify_rows;
        s->narrow_wide_steps += s->x->t.rows <= SV_BUDGET && (SV_DRAFT_B - 1) * verifies > SV_BUDGET;
    }
    for (uint32_t j = 0; j < n; ++j) {
        const uint32_t slot = it[j].slot, rows = it[j].rows, k = res[j].accepted;
        SvSchedReq *r = &s->reqs[slot];
        int stop = 0;
        uint32_t adv;
        const uint32_t before = s->emitted[slot];
        if (it[j].dec) {                                         /* plain decode: anchor in, one token out */
            stop = put_token(s, slot, res[j].next[0]);
            s->draft[slot][0] = res[j].next[0]; s->n_draft[slot] = 1; s->conf_has[slot] = 0;
            adv = 1;
        } else if (j>=verifies) {
            adv = rows;
            if (it[j].defer) { s->carry[slot] += adv; continue; }   /* completed with the final row */
            adv += s->carry[slot];
            s->carry[slot] = 0;
            /* the prefill target is prompt + generated tokens already in KV (gen_toks; the pending anchor is
             * not in KV): a replay after preemption ends there too */
            if (it[j].start + rows == r->prompt_len + r->gen_toks) {   /* it[j].start: this row block */
                if (!before) {                                   /* first prefill: the first token (TTFT) */
                    stop = put_token(s, slot, res[j].next[0]);
                    s->draft[slot][0] = res[j].next[0]; s->n_draft[slot] = 1; s->conf_has[slot] = 0;
                } else {                                         /* replay: the pending anchor stays the input */
                    s->st[slot].anchor = s->draft[slot][0];
                }
            }
        } else {
            s->verify_runs++; s->accepted += k;
            if (g_conf_log && s->conf_has[slot]) {   /* calibration: the verified draft's confidences + outcome */
                struct { float z[5]; uint32_t width, kept; } rec;
                memcpy(rec.z, s->conf_prev[slot], sizeof rec.z); rec.width = rows; rec.kept = k;
                if (fwrite(&rec, sizeof rec, 1, g_conf_log) != 1) { *why = "confidence log write"; return -1; }
            }
            if (s->synthetic_al && rows == SV_DRAFT_B) {
                s->synthetic_full_runs++;
                s->synthetic_full_accepted += k;
            }
            for (uint32_t q = 1; q < k && !stop; ++q) stop = put_token(s, slot, s->draft[slot][q]);
            if (!stop) stop = put_token(s, slot, res[j].next[0]);
            for (uint32_t q = 0; q < SV_DRAFT_B; ++q) s->draft[slot][q] = res[j].next[q];
            s->n_draft[slot] = SV_DRAFT_B;
            memcpy(s->conf_prev[slot], res[j].conf, sizeof s->conf_prev[slot]); s->conf_has[slot] = 1;
            /* KV keeps only inputs whose tokens are written: on a stop mid-keep, advance by what was emitted */
            adv = stop ? s->emitted[slot] - before : k;
        }
        const int state = sched_step_complete(s->sched, slot, adv, (uint32_t)stop);
        if (state < 0) { *why = "sched_step_complete"; return -1; }
        if (state == SV_FINISHED || stop) {
            if (state != SV_FINISHED) { *why = "request stopped but the scheduler did not finish it"; return -1; }
            finish_req(s, slot);
        } else {
            if (s->n_draft[slot]) set_draft_b(s, slot);
            if (g_conf && j < verifies) {   /* cs_n < verifies <= CS_MAX_R */   /* a new 5-token draft with its confidences */
                cs_slot[cs_n] = slot;
                for (int q = 0; q < CS_GAMMA; ++q) cs_z[cs_n * CS_GAMMA + q] = res[j].conf[q];
                ++cs_n;
            }
        }
    }
    if (cs_n) {   /* DSpark Algorithm 1 over this step's verify requests: next width = anchor + ell drafts */
        uint32_t ell[CS_MAX_R];
        /* expected prefill rows of the next step: this step's (long prompts keep chunking); they read experts too */
        const uint32_t base = s->x->t.rows > s->x->t.verify_rows ? s->x->t.rows - s->x->t.verify_rows : 0;
        /* a lone request (no other verify, no prefill rows) keeps the full width, which the c16 cost model would
         * charge for distinct experts */
        if (g_conf_lone && cs_n == 1 && base == 0) { ell[0] = CS_GAMMA; s->conf_lone++; }
        else if (cs_schedule(cs_z, cs_n, base, g_conf_has_t ? g_conf_t : NULL, g_conf_sps, CS_SPS_N, ell)) { *why = "confidence schedule"; return -1; }
        for (uint32_t i = 0; i < cs_n; ++i) {
            s->n_draft[cs_slot[i]] = 1 + ell[i];
            s->conf_rows += 1 + ell[i]; s->conf_runs++;
            set_draft_b(s, cs_slot[i]);
        }
    }
    s->ns_finish += now_ns() - t0;
    return 1;
}

int dsv41_serve_iteration(Dsv41Serve *s, const char **why) {
    const uint64_t tb = now_ns();
    if (s->ofl) dsv41_offload_tick(s);
    /* Mode 1 rotates at the first skipped decode. Mode 2 may fill
     * the last four or five rows of a pure, non-synthetic verify batch.
     * Leave space for prefill when a prompt is already waiting. */
    uint32_t tail = 0;
    if (s->rr_policy == 2 && !s->plain && !s->synthetic_al) {
        tail = 4;
        for (uint32_t i = 0; i < s->max_reqs; ++i)
            if (s->reqs[i].state == SV_WAITING || s->reqs[i].state == SV_PREFILLING) { tail = 0; break; }
    }
    const uint32_t M = s->rr_policy ? sched_build_batch_rr(s->sched, &s->batch, &s->rr_cursor, tail)
                                   : sched_build_batch(s->sched, &s->batch);
    if (s->ofl) dsv41_offload_pressure(s);   /* after the batch holds its pages (a just-restored prefix too) */
    if (!M) {
        if (s->ofl) dsv41_offload_idle(s);   /* copies must not wait for a step that waits for them */
        return 0;
    }
    const uint32_t n = s->batch.n_decode_reqs + s->batch.n_prefill_reqs;
    if (n > SV_MAX_REQS) { *why = "batch request count"; return -1; }
    Item seed[SV_MAX_REQS], ver[2 * SV_MAX_REQS];
    uint32_t ns = 0, nv = 0;
    for (uint32_t i = 0; i < n; ++i) {
        const uint32_t slot = s->batch.req_slots[i], cnt = s->batch.req_tok_count[i];
        if (slot >= s->max_reqs || !cnt || !s->tok[slot]) { *why = "batch slot"; return -1; }
        SvSchedReq *r = &s->reqs[slot];
        if (r->state == SV_PREFILLING) {
            if (!s->prompt_counted[slot]) {
                s->prompt_counted[slot] = 1;
                s->prompt_tokens += r->prompt_len;
                const uint64_t hit_toks = (uint64_t)r->radix_hit_pages * SV_PAGE;
                s->cached_prompt_tokens += hit_toks < r->prompt_len ? hit_toks : r->prompt_len;
            }
            if (s->st[slot].position != r->prefill_done && resume(s, slot, r->prefill_done)) { *why = "radix resume"; return -1; }
            seed[ns++] = (Item){slot, r->prefill_done, cnt, 0, 0};
        } else if (r->state == SV_DECODING) {
            if (!s->n_draft[slot]) { *why = "decode without an anchor"; return -1; }
            if (s->plain) { seed[ns++] = (Item){slot, s->st[slot].position, 1, 0, 1}; continue; }
            const uint32_t rows = cnt < s->n_draft[slot] ? cnt : s->n_draft[slot];
            ver[nv++] = (Item){slot, s->st[slot].position, rows, 0, 0};
        } else { *why = "batch request state"; return -1; }
    }
    int steps = 0;
    if (s->plain) {   /* one logits step: the scheduler capped the rows at the budget */
        s->ns_batch += now_ns() - tb;
        for (uint32_t g = 0; g < ns; g += DSV41_MAX_RUNS) {
            const int rc = run_group(s, seed + g, ns - g < DSV41_MAX_RUNS ? ns - g : DSV41_MAX_RUNS, 0, why);
            if (rc < 0) return rc;
            steps += rc;
        }
        return steps;
    }
    uint32_t nn = n, total = 0;
    for (uint32_t i = 0; i < nv; ++i) total += ver[i].rows;
    for (uint32_t i = 0; i < ns; ++i) total += seed[i].rows;
    const uint32_t mm = s->e->max_m, vrows = s->vrows < mm ? s->vrows : mm,
                   vruns_m = s->vruns < mm / 5 ? s->vruns : mm / 5,
                   vruns = vruns_m < (uint32_t)DSV41_DRAFT_MAX ? vruns_m : (uint32_t)DSV41_DRAFT_MAX;
    /* Opt-in mixed fusion (DSV41_FUSE_MIXED=1): keep pure-seed split (16-run cap), fuse only when
     * both verify and seed runs are present and the combined batch fits one verify group. */
    const int fuse_ok = s->fuse_mixed && nv && ns && total <= vrows && n <= vruns;
    /* big steps only when the batch does not fit the normal steps (one step of <= SV_BUDGET rows, <= 16 runs) */
    if (s->big && ns && !fuse_ok && (total > SV_BUDGET || n > 16)) {
        /* big mid-prefill steps first: every chunk but the last row of a prompt-final chunk */
        Item big[SV_MAX_REQS];
        uint32_t nb = 0, keep = 0;
        for (uint32_t i = 0; i < ns; ++i) {
            Item *it = &seed[i];
            const SvSchedReq *r = &s->reqs[it->slot];
            const uint32_t fin = it->start + it->rows == r->prompt_len + r->gen_toks, part = it->rows - fin;
            if (part) { big[nb++] = (Item){it->slot, it->start, part, fin, 0}; it->start += part; it->rows -= part; }
            if (it->rows) seed[keep++] = *it;
        }
        s->ns_batch += now_ns() - tb;
        for (uint32_t g = 0; g < nb; ) {
            uint32_t k = 0, m = 0;
            /* no logits, so the seed head's 16 run ends do not bound these: as many runs as a verify group */
            while (g + k < nb && k < s->vruns && m + big[g + k].rows <= s->big) m += big[g + k++].rows;
            if (!k) { *why = "big prefill chunk above the big step"; return -1; }
            const int rc = run_group(s, big + g, k, 0, why);
            if (rc < 0) return rc;
            if (!s->x->t.no_logits) { *why = "big step with logits"; return -1; }
            steps += rc; s->big_steps++; s->big_rows += m;
            g += k;
        }
        ns = keep;
        nn = nv + ns;
        if (!nn) return steps;
    } else s->ns_batch += now_ns() - tb;
    /* Scheduler already capped the sum of all widths at SV_BUDGET (decode at SV_BUDGET with big steps).
     * Only the final group of verifies can have room for seed runs. */
    memcpy(ver + nv, seed, ns * sizeof *seed);
    /* groups of <= vruns runs and <= vrows rows (16 / 96 without wide decode, where the scheduler's row
     * budget makes this fixed groups of 16) */
    /* both also fit the engine arena: verify rows <= max_m, draft rows 5B <= max_m */
    for (uint32_t g = 0; g < nn; ) {
        uint32_t k = 0, v = 0, m = 0;
        const uint32_t cap = g < nv ? vruns : 16;   /* seed-only steps: the seed head serves <= 16 run ends */
        while (g + k < nn && k < cap && m + ver[g + k].rows <= vrows) {
            m += ver[g + k].rows; v += g + k < nv; ++k;
        }
        if (!k) { *why = "verify run above the step rows"; return -1; }
        const int rc = run_group(s, ver + g, k, v, why);
        if (rc < 0) return rc;
        steps += rc;
        g += k;
    }
    return steps;
}
