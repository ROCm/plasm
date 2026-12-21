/*
 * serving/test_kv_host_tier.c
 * CPU tests for the host-DRAM KV tier (radix_tree.asm built with
 * -DPLASM_KV_HOST_TIER): evict -> host -> match -> page-in cycles, host-arena
 * exhaustion (host LRU drop), refcounts/pins, insert adoption, probe, XFER_PEND
 * eviction fence, and a randomized soak with an emulated device/host memory
 * that executes the queued copies exactly as the engine must (page-outs, then
 * page-ins) and checks every matched page's content.
 *
 * Pure CPU test, zero GPU access. Link with paged_kv.o + radix_tree.o built
 * with -DPLASM_KV_HOST_TIER (make -C serving test-tier).
 */
#include <assert.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define RADIX_NULL 0xFFFFFFFFu
#define RADIX_NODE_VALID      1u
#define RADIX_NODE_PINNED_SYS 2u
#define RADIX_NODE_SWA_LIVE   4u
#define RADIX_NODE_IN_LRU     8u
#define RADIX_NODE_HOST       16u
#define RADIX_NODE_HOST_SWA   32u
#define RADIX_NODE_IN_HLRU    64u
#define RADIX_NODE_XFER_PEND  128u
#define RADIX_NODE_OUT_PEND   256u

typedef struct { uint32_t *free_stack; uint16_t *ref_cnt; uint32_t num_pages, free_top, alloc_count, _pad; } KvPool;
typedef struct {
    uint64_t block_hash;
    uint32_t parent_idx, pid_full, pid_swa, ref_cnt, child_cnt, tok_arena_off;
    uint32_t lru_full_prev, lru_full_next;
    uint32_t dev_child_cnt;   /* lru_swa_prev in the flag-off layout */
    uint32_t lru_swa_next;
    uint64_t last_access_step;
    uint32_t flags;
    uint32_t host_slot;       /* _pad in the flag-off layout */
} RadixNode;
typedef struct { uint64_t block_hash; uint32_t parent_idx, node_idx; } RadixHashSlot;
typedef struct RadixHostTier RadixHostTier;
typedef struct {
    RadixNode *nodes; RadixHashSlot *hash_tbl; uint32_t *tok_arena; uint32_t *node_free_stack;
    KvPool *full_pool, *swa_pool;
    uint32_t max_nodes, hash_cap, hash_mask, node_free_top, live_nodes, lru_head, lru_tail, lru_count;
    uint64_t access_step; uint32_t hash_tombstones, hash_entries;
    uint64_t stat_hits, stat_lookups, stat_evictions;
    RadixHostTier *tier;      /* _pad in the flag-off layout */
} RadixTree;
typedef struct { uint32_t dev_full, dev_swa, host_slot, node; } KvXfer;
struct RadixHostTier {
    uint32_t *slot_free_stack, *slot_owner, *slot_prev, *slot_next;
    KvXfer *out_list, *in_list;
    uint32_t n_slots, free_top, hlru_head, hlru_tail, hlru_count, max_xfer, n_out, n_in;
    uint64_t stat_pageouts, stat_pageins, stat_host_drops, stat_adopts, stat_xfer_full, _pad;
};
_Static_assert(sizeof(RadixNode) == 64, "RadixNode");
_Static_assert(offsetof(RadixNode, dev_child_cnt) == 0x28, "dev_child_cnt");
_Static_assert(offsetof(RadixNode, host_slot) == 0x3C, "host_slot");
_Static_assert(sizeof(RadixTree) == 128, "RadixTree");
_Static_assert(offsetof(RadixTree, tier) == 0x78, "tier");
_Static_assert(sizeof(RadixHostTier) == 128, "RadixHostTier");
_Static_assert(offsetof(RadixHostTier, n_slots) == 0x30, "n_slots");
_Static_assert(offsetof(RadixHostTier, stat_pageouts) == 0x50, "stats");
_Static_assert(sizeof(KvXfer) == 16, "KvXfer");

extern void     kv_pool_init(KvPool *pool, uint32_t num_pages, void *mem_arena);
extern int32_t  kv_pool_alloc(KvPool *pool);
extern void     kv_pool_retain(KvPool *pool, uint32_t page_id);
extern int32_t  kv_pool_release(KvPool *pool, uint32_t page_id);
extern uint32_t kv_pool_free_count(const KvPool *pool);
extern int32_t  radix_init(RadixTree *, uint32_t, uint32_t, void *, KvPool *, KvPool *);
extern uint32_t radix_match_prefix(RadixTree *, const uint32_t *, uint32_t, uint32_t *, uint32_t *, uint32_t *);
extern int32_t  radix_insert(RadixTree *, const uint32_t *, uint32_t, const uint32_t *, const uint32_t *);
extern void     radix_pin_path(RadixTree *, uint32_t);
extern void     radix_unpin_path(RadixTree *, uint32_t);
extern uint32_t radix_evict_lru(RadixTree *, uint32_t, uint32_t);
extern int32_t  radix_tier_init(RadixHostTier *, uint32_t n_slots, uint32_t max_xfer, void *arena);
extern void     radix_tier_attach(RadixTree *, RadixHostTier *);
extern void     radix_tier_xfer_done(RadixTree *);
extern uint32_t radix_probe_prefix(RadixTree *, const uint32_t *, uint32_t, uint32_t *);

#define CHECK(c) do { if (!(c)) { fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #c); exit(1); } } while (0)

/* ---------------- fixture + emulated memory ---------------- */
#define MAXP 4096
#define MAXS 4096
typedef struct {
    KvPool full, swa; RadixTree tree; RadixHostTier tier;
    void *fa, *sa, *ra, *ta;
    uint64_t dev_full[MAXP], dev_swa[MAXP];   /* emulated device KV (signature per page) */
    uint64_t host_full[MAXS], host_swa[MAXS]; /* emulated host arena */
    uint32_t npages, nslots;
} Fx;

static void fx_init(Fx *f, uint32_t npages, uint32_t nslots, uint32_t max_xfer, uint32_t max_nodes) {
    memset(f, 0, sizeof(*f));
    f->npages = npages; f->nslots = nslots;
    f->fa = calloc(npages, 6); f->sa = calloc(npages, 6);
    kv_pool_init(&f->full, npages, f->fa);
    kv_pool_init(&f->swa, npages, f->sa);
    uint32_t hc = 1; while (hc < 2 * max_nodes) hc <<= 1;
    f->ra = calloc((size_t)max_nodes * 132 + (size_t)hc * 16, 1);
    CHECK(radix_init(&f->tree, max_nodes, hc, f->ra, &f->full, &f->swa) == 0);
    f->ta = calloc((size_t)nslots * 16 + (size_t)max_xfer * 32 + 16, 1);
    CHECK(radix_tier_init(&f->tier, nslots, max_xfer, f->ta) == 0);
    radix_tier_attach(&f->tree, &f->tier);
}
static void fx_free(Fx *f) { free(f->fa); free(f->sa); free(f->ra); free(f->ta); }

/* Engine emulation of ergo_kv_tier_flush: page-outs, then page-ins, then done. */
/* Pairs of one copy dispatch run concurrently: no two live entries of a list may
 * share a destination (page-out: host slot; page-in: device pages). Cancelled
 * entries (both pages RADIX_NULL) are skipped by the kernel. */
static void check_list_disjoint(const KvXfer *l, uint32_t n, int out_dir, uint32_t nslots, uint32_t npages) {
    uint8_t *seen_s = calloc(nslots ? nslots : 1, 1), *seen_f = calloc(npages, 1), *seen_w = calloc(npages, 1);
    for (uint32_t i = 0; i < n; i++) {
        const KvXfer *x = &l[i];
        if (x->dev_full == RADIX_NULL && x->dev_swa == RADIX_NULL) { CHECK(x->node == RADIX_NULL); continue; }
        CHECK(x->host_slot < nslots);
        if (out_dir) { CHECK(!seen_s[x->host_slot]); seen_s[x->host_slot] = 1; }
        else {
            CHECK(!seen_f[x->dev_full]); seen_f[x->dev_full] = 1;
            if (x->dev_swa != RADIX_NULL) { CHECK(!seen_w[x->dev_swa]); seen_w[x->dev_swa] = 1; }
        }
    }
    free(seen_s); free(seen_f); free(seen_w);
}

static void apply_xfers(Fx *f) {
    RadixHostTier *t = &f->tier;
    check_list_disjoint(t->out_list, t->n_out, 1, f->nslots, f->npages);
    check_list_disjoint(t->in_list, t->n_in, 0, f->nslots, f->npages);
    for (uint32_t i = 0; i < t->n_out; i++) {
        KvXfer *x = &t->out_list[i];
        if (x->dev_full == RADIX_NULL && x->dev_swa == RADIX_NULL) continue;   /* cancelled */
        CHECK(x->dev_full < f->npages && x->host_slot < f->nslots);
        f->host_full[x->host_slot] = f->dev_full[x->dev_full];
        f->host_swa[x->host_slot] = (x->dev_swa != RADIX_NULL) ? f->dev_swa[x->dev_swa] : 0;
    }
    for (uint32_t i = 0; i < t->n_in; i++) {
        KvXfer *x = &t->in_list[i];
        CHECK(x->dev_full < f->npages && x->host_slot < f->nslots);
        f->dev_full[x->dev_full] = f->host_full[x->host_slot];
        if (x->dev_swa != RADIX_NULL) f->dev_swa[x->dev_swa] = f->host_swa[x->host_slot];
    }
    radix_tier_xfer_done(&f->tree);
    CHECK(t->n_in == 0 && t->n_out == 0);
}

static uint64_t sig(const uint32_t *tok, uint32_t p, uint32_t salt) {
    uint64_t h = 1469598103934665603ull ^ salt;
    for (uint32_t i = 0; i < (p + 1) * 16; i++) { h ^= tok[i]; h *= 1099511628211ull; }
    return h | 1;
}

/* Invariant checker over the whole tree + tier + pools.
 * req_full_refs[page] = extra refs held by "requests" outside the tree. */
static void check_invariants(Fx *f, const uint16_t *req_full_refs, const uint16_t *req_swa_refs) {
    RadixTree *T = &f->tree; RadixHostTier *H = &f->tier;
    uint32_t mx = T->max_nodes;
    uint32_t *nchild = calloc(mx, 4), *ndev = calloc(mx, 4);
    uint16_t *fref = calloc(f->npages, 2), *sref = calloc(f->npages, 2);
    uint8_t *slot_used = calloc(f->nslots ? f->nslots : 1, 1);
    uint32_t live = 0, hosts = 0;
    for (uint32_t i = 0; i < mx; i++) {
        RadixNode *n = &T->nodes[i];
        if (!(n->flags & RADIX_NODE_VALID)) continue;
        live++;
        if (n->parent_idx != RADIX_NULL) {
            CHECK(T->nodes[n->parent_idx].flags & RADIX_NODE_VALID);
            nchild[n->parent_idx]++;
            if (!(n->flags & RADIX_NODE_HOST)) {
                ndev[n->parent_idx]++;
            }
        }
        if (n->flags & RADIX_NODE_HOST) {
            hosts++;
            CHECK(n->pid_full == RADIX_NULL && n->pid_swa == RADIX_NULL);
            CHECK(n->host_slot < f->nslots);
            CHECK(H->slot_owner[n->host_slot] == i);
            CHECK(!slot_used[n->host_slot]); slot_used[n->host_slot] = 1;
            CHECK(n->ref_cnt == 0);
            CHECK(!(n->flags & (RADIX_NODE_IN_LRU | RADIX_NODE_XFER_PEND)));
            if (H->n_out == 0) CHECK(!(n->flags & RADIX_NODE_OUT_PEND));
            if (n->parent_idx != RADIX_NULL && (T->nodes[n->parent_idx].flags & RADIX_NODE_HOST)) { /* ok */ }
        } else {
            CHECK(n->pid_full != RADIX_NULL);
            CHECK(n->host_slot == RADIX_NULL);
            CHECK(!(n->flags & RADIX_NODE_IN_HLRU));
            fref[n->pid_full]++;
            if (n->pid_swa != RADIX_NULL) sref[n->pid_swa]++;
            /* a device node's parent is a device node */
            if (n->parent_idx != RADIX_NULL) CHECK(!(T->nodes[n->parent_idx].flags & RADIX_NODE_HOST));
        }
    }
    CHECK(live == T->live_nodes);
    for (uint32_t i = 0; i < mx; i++) {
        RadixNode *n = &T->nodes[i];
        if (!(n->flags & RADIX_NODE_VALID)) continue;
        CHECK(n->child_cnt == nchild[i]);
        CHECK(n->dev_child_cnt == ndev[i]);
        int host = !!(n->flags & RADIX_NODE_HOST);
        int want_lru = !host && n->ref_cnt == 0 && n->dev_child_cnt == 0 && !(n->flags & RADIX_NODE_PINNED_SYS);
        CHECK(!!(n->flags & RADIX_NODE_IN_LRU) == want_lru);
        int want_hlru = host && n->child_cnt == 0;
        CHECK(!!(n->flags & RADIX_NODE_IN_HLRU) == want_hlru);
    }
    /* device LRU list walk */
    uint32_t cnt = 0, prev = RADIX_NULL;
    for (uint32_t u = T->lru_head; u != RADIX_NULL; u = T->nodes[u].lru_full_next) {
        CHECK(T->nodes[u].flags & RADIX_NODE_IN_LRU);
        CHECK(T->nodes[u].lru_full_prev == prev); prev = u; cnt++; CHECK(cnt <= mx);
    }
    CHECK(prev == T->lru_tail && cnt == T->lru_count);
    /* host LRU list walk */
    cnt = 0; prev = RADIX_NULL;
    for (uint32_t s = H->hlru_head; s != RADIX_NULL; s = H->slot_next[s]) {
        CHECK(H->slot_prev[s] == prev); prev = s; cnt++;
        uint32_t o = H->slot_owner[s];
        CHECK(o != RADIX_NULL && (T->nodes[o].flags & RADIX_NODE_IN_HLRU) && T->nodes[o].host_slot == s);
        CHECK(cnt <= f->nslots);
    }
    CHECK(prev == H->hlru_tail && cnt == H->hlru_count);
    /* slot accounting (between flushes: no deferred slots) */
    if (H->n_in == 0) CHECK(H->free_top + hosts == H->n_slots);
    /* pool refcounts == tree refs + request refs */
    for (uint32_t p = 0; p < f->npages; p++) {
        uint32_t wf = fref[p] + (req_full_refs ? req_full_refs[p] : 0);
        uint32_t ws = sref[p] + (req_swa_refs ? req_swa_refs[p] : 0);
        CHECK(f->full.ref_cnt[p] == wf);
        CHECK(f->swa.ref_cnt[p] == ws);
    }
    free(nchild); free(ndev); free(fref); free(sref); free(slot_used);
}

/* Request emulation (what scheduler pass 2 + commit do): match (pages in),
 * retain + pin, allocate the tail with eviction, flush the copies, verify the
 * matched content, "forward" the tail (write signatures), commit, release. */
typedef struct { uint32_t full[512], swa[512]; uint32_t n, hit, last; } Req;
static uint16_t g_req_fref[MAXP], g_req_sref[MAXP];

static int req_alloc_page(Fx *f, KvPool *pool) {
    int32_t p = kv_pool_alloc(pool);
    if (p < 0) { radix_evict_lru(&f->tree, 1, 1); p = kv_pool_alloc(pool); }
    return p;
}

static uint32_t run_request(Fx *f, const uint32_t *tok, uint32_t npages, uint32_t salt, int verify) {
    Req r; memset(&r, 0, sizeof r);
    r.last = RADIX_NULL;
    r.hit = radix_match_prefix(&f->tree, tok, npages * 16,
                               r.full, r.swa, &r.last);
    for (uint32_t p = 0; p < r.hit; p++) {
        kv_pool_retain(&f->full, r.full[p]); g_req_fref[r.full[p]]++;
        if (r.swa[p] != RADIX_NULL) { kv_pool_retain(&f->swa, r.swa[p]); g_req_sref[r.swa[p]]++; }
    }
    if (r.last != RADIX_NULL) radix_pin_path(&f->tree, r.last);
    uint32_t n = r.hit;
    for (; n < npages; n++) {
        int32_t a = req_alloc_page(f, &f->full);
        if (a < 0) break;
        int32_t b = req_alloc_page(f, &f->swa);
        if (b < 0) { kv_pool_release(&f->full, (uint32_t)a); break; }
        r.full[n] = (uint32_t)a; r.swa[n] = (uint32_t)b;
        g_req_fref[a]++; g_req_sref[b]++;
    }
    apply_xfers(f);                         /* before the forward */
    if (verify) for (uint32_t p = 0; p < r.hit; p++) {
        CHECK(f->dev_full[r.full[p]] == sig(tok, p, salt));
        if (r.swa[p] != RADIX_NULL) CHECK(f->dev_swa[r.swa[p]] == (sig(tok, p, salt) ^ 0x5A5Au));
    }
    for (uint32_t p = r.hit; p < n; p++) {  /* forward writes the tail */
        f->dev_full[r.full[p]] = sig(tok, p, salt);
        f->dev_swa[r.swa[p]] = sig(tok, p, salt) ^ 0x5A5Au;
    }
    if (n) CHECK(radix_insert(&f->tree, tok, n * 16, r.full, r.swa) >= 0);
    if (r.last != RADIX_NULL) radix_unpin_path(&f->tree, r.last);
    for (uint32_t p = 0; p < n; p++) {
        kv_pool_release(&f->full, r.full[p]); g_req_fref[r.full[p]]--;
        if (r.swa[p] != RADIX_NULL) { kv_pool_release(&f->swa, r.swa[p]); g_req_sref[r.swa[p]]--; }
    }
    return r.hit;
}

static void make_seq(uint32_t *tok, uint32_t npages, uint32_t base) {
    for (uint32_t i = 0; i < npages * 16; i++) tok[i] = base * 100003u + i * 7u + 1u;
}

/* ---------------- tests ---------------- */
static void test_basic_cycle(void) {
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 64, 32, 64, 256);
    uint32_t tok[8 * 16]; make_seq(tok, 8, 1);
    CHECK(run_request(f, tok, 8, 0, 1) == 0);
    check_invariants(f, g_req_fref, g_req_sref);
    CHECK(kv_pool_free_count(&f->full) == 64 - 8);

    /* probe on a device-resident prefix */
    uint32_t hp = 99;
    CHECK(radix_probe_prefix(&f->tree, tok, 8 * 16, &hp) == 8 && hp == 0);

    /* evict everything -> 8 page-outs, deepest first */
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);
    CHECK(f->tier.n_out == 8);
    CHECK(kv_pool_free_count(&f->full) == 64 && kv_pool_free_count(&f->swa) == 64);
    CHECK(f->tree.live_nodes == 8);
    for (uint32_t i = 0; i < 8; i++) {
        KvXfer *x = &f->tier.out_list[i];
        RadixNode *n = &f->tree.nodes[x->node];
        CHECK((n->flags & (RADIX_NODE_HOST | RADIX_NODE_HOST_SWA)) == (RADIX_NODE_HOST | RADIX_NODE_HOST_SWA));
        CHECK(n->host_slot == x->host_slot);
    }
    CHECK(f->tree.nodes[f->tier.out_list[0].node].child_cnt == 0);   /* leaf first */
    apply_xfers(f);
    check_invariants(f, g_req_fref, g_req_sref);
    CHECK(radix_probe_prefix(&f->tree, tok, 8 * 16, &hp) == 8 && hp == 8);
    CHECK(f->tier.n_in == 0);                                          /* probe has no side effects */

    /* match again -> 8 page-ins with correct data */
    CHECK(run_request(f, tok, 8, 0, 1) == 8);
    CHECK(f->tier.stat_pageins == 8 && f->tier.stat_pageouts == 8);
    check_invariants(f, g_req_fref, g_req_sref);
    CHECK(f->tier.free_top == 32);

    /* XFER_PEND fence: a queued page-in blocks device eviction of that node */
    uint32_t out[8], outs[8], last;
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);
    apply_xfers(f);
    CHECK(radix_match_prefix(&f->tree, tok, 8 * 16, out, outs, &last) == 8);
    CHECK(f->tier.n_in == 8);
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 0);                    /* fenced */
    apply_xfers(f);
    for (int p = 0; p < 8; p++) CHECK(f->dev_full[out[p]] == sig(tok, p, 0));
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);                    /* fence lifted */
    apply_xfers(f);
    check_invariants(f, g_req_fref, g_req_sref);
    fx_free(f); free(f);
    printf("  [OK] basic evict->host->match->page-in cycle, probe, XFER_PEND fence\n");
}

static void test_branch_partial(void) {
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 64, 32, 64, 256);
    uint32_t a[8 * 16], b[8 * 16]; make_seq(a, 8, 2); memcpy(b, a, sizeof a);
    for (uint32_t i = 4 * 16; i < 8 * 16; i++) b[i] ^= 0xABCDu;      /* diverge at page 4 */
    run_request(f, a, 8, 0, 1);
    CHECK(run_request(f, b, 8, 0, 1) == 4);
    CHECK(f->tree.live_nodes == 12);
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 12);
    apply_xfers(f);
    check_invariants(f, g_req_fref, g_req_sref);
    CHECK(run_request(f, b, 8, 0, 1) == 8);                           /* shared 4 + b's 4 paged in */
    check_invariants(f, g_req_fref, g_req_sref);
    uint32_t hp; CHECK(radix_probe_prefix(&f->tree, a, 8 * 16, &hp) == 8 && hp == 4);
    CHECK(run_request(f, a, 8, 0, 1) == 8);
    check_invariants(f, g_req_fref, g_req_sref);
    fx_free(f); free(f);
    printf("  [OK] shared prefix + branch: partial host residency, dev_child_cnt\n");
}

static void test_host_exhaustion(void) {
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 64, 4, 64, 256);                                      /* 4 host slots only */
    uint32_t tok[8 * 16]; make_seq(tok, 8, 3);
    run_request(f, tok, 8, 0, 1);
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);
    CHECK(f->tier.stat_host_drops == 4);
    CHECK(f->tree.live_nodes == 4);
    apply_xfers(f);                                                   /* slot reuse within one flush */
    check_invariants(f, g_req_fref, g_req_sref);
    CHECK(run_request(f, tok, 8, 0, 1) == 4);                         /* pages 0..3 back from host */
    check_invariants(f, g_req_fref, g_req_sref);
    /* zero-slot tier == plain drop */
    Fx *g = calloc(1, sizeof(Fx));
    fx_init(g, 64, 0, 16, 256);
    run_request(g, tok, 8, 0, 1);
    CHECK(radix_evict_lru(&g->tree, 64, 64) == 8);
    CHECK(g->tree.live_nodes == 0 && g->tier.n_out == 0);
    check_invariants(g, g_req_fref, g_req_sref);
    /* out_list full -> leaf drop fallback, then stop at an interior node with host children */
    Fx *h = calloc(1, sizeof(Fx));
    fx_init(h, 64, 32, 2, 256);
    run_request(h, tok, 8, 0, 1);
    uint32_t ev = radix_evict_lru(&h->tree, 64, 64);
    CHECK(h->tier.n_out == 2 && ev == 2);                             /* page-out 7, 6; 5 has host child -> stop */
    apply_xfers(h);
    check_invariants(h, g_req_fref, g_req_sref);
    fx_free(f); free(f); fx_free(g); free(g); fx_free(h); free(h);
    printf("  [OK] host-arena exhaustion: host-LRU drop, zero-slot tier, out_list full\n");
}

static void test_refcounts_pins(void) {
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 16, 32, 64, 256);
    uint32_t tok[8 * 16]; make_seq(tok, 8, 4);
    run_request(f, tok, 8, 0, 1);
    uint32_t out[8], outs[8], last;
    CHECK(radix_match_prefix(&f->tree, tok, 8 * 16, out, outs, &last) == 8);
    radix_pin_path(&f->tree, last);
    CHECK(radix_evict_lru(&f->tree, 16, 16) == 0);                    /* pinned: nothing moves */
    /* a request still holding the leaf's page: paging it out frees nothing -> skipped (busy) */
    kv_pool_retain(&f->full, out[7]); g_req_fref[out[7]]++;
    radix_unpin_path(&f->tree, last);
    CHECK(radix_evict_lru(&f->tree, 16, 16) == 0);
    CHECK(f->tier.n_out == 0);
    check_invariants(f, g_req_fref, g_req_sref);
    kv_pool_release(&f->full, out[7]); g_req_fref[out[7]]--;
    CHECK(radix_evict_lru(&f->tree, 16, 16) == 8);
    CHECK(kv_pool_free_count(&f->full) == 16);
    apply_xfers(f);
    check_invariants(f, g_req_fref, g_req_sref);
    fx_free(f); free(f);
    printf("  [OK] refcounts + pins: pinned never paged out, request-held (busy) page never copied\n");
}

static void test_partial_device_pool(void) {
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 16, 32, 64, 256);
    uint32_t tok[8 * 16]; make_seq(tok, 8, 5);
    run_request(f, tok, 8, 0, 1);
    CHECK(radix_evict_lru(&f->tree, 16, 16) == 8);
    apply_xfers(f);
    int32_t hold[16]; for (int i = 0; i < 13; i++) { hold[i] = kv_pool_alloc(&f->full); g_req_fref[hold[i]]++; }
    uint32_t out[8], outs[8], last = 77;
    CHECK(radix_match_prefix(&f->tree, tok, 8 * 16, out, outs, &last) == 3);   /* 3 free full pages */
    CHECK(last != RADIX_NULL && f->tree.nodes[last].pid_full == out[2]);
    CHECK(f->tier.n_in == 3);
    apply_xfers(f);
    for (int p = 0; p < 3; p++) CHECK(f->dev_full[out[p]] == sig(tok, p, 0));
    check_invariants(f, g_req_fref, g_req_sref);
    for (int i = 0; i < 13; i++) { kv_pool_release(&f->full, (uint32_t)hold[i]); g_req_fref[hold[i]]--; }
    CHECK(run_request(f, tok, 8, 0, 1) == 8);
    check_invariants(f, g_req_fref, g_req_sref);
    fx_free(f); free(f);
    printf("  [OK] device pool short: partial page-in, last_node = last paged-in node\n");
}

static void test_adopt(void) {
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 64, 32, 64, 256);
    uint32_t tok[12 * 16]; make_seq(tok, 12, 6);
    run_request(f, tok, 8, 0, 1);
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);
    apply_xfers(f);
    /* a request that computed the same 8 pages itself (never matched) commits them */
    uint32_t full[12], swa[12];
    for (int p = 0; p < 12; p++) {
        full[p] = (uint32_t)kv_pool_alloc(&f->full); swa[p] = (uint32_t)kv_pool_alloc(&f->swa);
        g_req_fref[full[p]]++; g_req_sref[swa[p]]++;
        f->dev_full[full[p]] = sig(tok, p, 0); f->dev_swa[swa[p]] = sig(tok, p, 0) ^ 0x5A5Au;
    }
    CHECK(radix_insert(&f->tree, tok, 12 * 16, full, swa) >= 0);
    CHECK(f->tier.stat_adopts == 8 && f->tier.free_top == 32);
    CHECK(f->tree.live_nodes == 12);
    check_invariants(f, g_req_fref, g_req_sref);
    for (int p = 0; p < 12; p++) {
        kv_pool_release(&f->full, full[p]); g_req_fref[full[p]]--;
        kv_pool_release(&f->swa, swa[p]); g_req_sref[swa[p]]--;
    }
    check_invariants(f, g_req_fref, g_req_sref);
    CHECK(run_request(f, tok, 12, 0, 1) == 12);
    check_invariants(f, g_req_fref, g_req_sref);
    fx_free(f); free(f);
    printf("  [OK] radix_insert adopts the caller's page for host nodes (+ extends below)\n");
}

static uint64_t rng = 0x9E3779B97F4A7C15ull;
static uint32_t rnd(void) { rng ^= rng << 13; rng ^= rng >> 7; rng ^= rng << 17; return (uint32_t)rng; }

static void test_soak(void) {
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 160, 96, 512, 1024);
    enum { NS = 24, MAXPG = 24 };
    static uint32_t seqs[NS][MAXPG * 16];
    uint32_t len[NS];
    /* sessions share system-prompt prefixes (agentic: multi-turn, growing context) */
    for (int s = 0; s < NS; s++) {
        make_seq(seqs[s], MAXPG, 1000 + (uint32_t)s);
        uint32_t shared = (s % 3) * 4;   /* 0, 4 or 8 shared pages with session 0 */
        memcpy(seqs[s], seqs[0], shared * 16 * 4);
        len[s] = 4 + rnd() % 4;
    }
    uint64_t hits = 0, total = 0;
    for (int it = 0; it < 20000; it++) {
        int s = (int)(rnd() % NS);
        uint32_t h = run_request(f, seqs[s], len[s], 0, 1);
        hits += h; total += len[s];
        if (len[s] < MAXPG && (rnd() & 1)) len[s]++;               /* next turn grows */
        if ((rnd() % 17) == 0) { radix_evict_lru(&f->tree, 40 + rnd() % 120, 40 + rnd() % 120); apply_xfers(f); }
        if ((it % 97) == 0) check_invariants(f, g_req_fref, g_req_sref);
    }
    check_invariants(f, g_req_fref, g_req_sref);
    printf("  [OK] soak 20000 requests: hit %.1f%%, page-outs %llu, page-ins %llu, host drops %llu, adopts %llu, refused %llu\n",
           100.0 * (double)hits / (double)total,
           (unsigned long long)f->tier.stat_pageouts, (unsigned long long)f->tier.stat_pageins,
           (unsigned long long)f->tier.stat_host_drops, (unsigned long long)f->tier.stat_adopts,
           (unsigned long long)f->tier.stat_xfer_full);
    CHECK(f->tier.stat_pageins > 0 && f->tier.stat_host_drops > 0);
    fx_free(f); free(f);
}

static void test_node_reclaim(void) {
    /* 12-node tree: 8 host nodes + a new 8-page sequence -> insert reclaims host nodes */
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 64, 32, 64, 12);
    uint32_t a[8 * 16], b[8 * 16]; make_seq(a, 8, 8); make_seq(b, 8, 9);
    run_request(f, a, 8, 0, 1);
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);
    apply_xfers(f);
    CHECK(run_request(f, b, 8, 0, 1) == 0);
    CHECK(f->tree.live_nodes == 12);
    CHECK(f->tier.stat_host_drops == 4);
    uint32_t hp; CHECK(radix_probe_prefix(&f->tree, b, 8 * 16, &hp) == 8 && hp == 0);
    CHECK(radix_probe_prefix(&f->tree, a, 8 * 16, &hp) == 4 && hp == 4);
    check_invariants(f, g_req_fref, g_req_sref);
    /* (with all 12 nodes on device an insert cannot reclaim: -1, as in the baseline) */
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);                   /* b0..b7 to host (a0..a3 already there) */
    apply_xfers(f);
    CHECK(run_request(f, a, 8, 0, 1) == 4);                           /* a0..a3 paged in, tail reclaims b nodes */
    CHECK(f->tier.stat_host_drops == 8);
    CHECK(radix_probe_prefix(&f->tree, a, 8 * 16, &hp) == 8 && hp == 0);
    check_invariants(f, g_req_fref, g_req_sref);
    fx_free(f); free(f);
    printf("  [OK] node pool exhausted: radix_insert reclaims host-LRU nodes\n");
}

static void test_detached(void) {
    /* tier build, tier detached: eviction drops like the flag-off build */
    Fx *f = calloc(1, sizeof(Fx));
    fx_init(f, 64, 32, 64, 256);
    radix_tier_attach(&f->tree, NULL);
    uint32_t tok[8 * 16]; make_seq(tok, 8, 7);
    run_request(f, tok, 8, 0, 1);
    CHECK(radix_evict_lru(&f->tree, 64, 64) == 8);
    CHECK(f->tree.live_nodes == 0 && f->tier.n_out == 0);
    CHECK(kv_pool_free_count(&f->full) == 64);
    fx_free(f); free(f);
    printf("  [OK] tier detached: plain drop\n");
}


/* =====================================================================
 * End-to-end through the real scheduler (scheduler.asm): AgentX-like
 * multi-turn sessions (shared system prompt, growing context, short
 * outputs, think time). Emulated KV: every forward writes, per scheduled
 * token, val(stream, pos) into its full page (and SWA page) slot; copies are
 * applied (page-outs, then page-ins) after sched_build_batch and before the
 * "forward"; every position a scheduled token attends to is checked.
 * ===================================================================== */
#define SCHED_MAX_REQS 128u
#define REQ_STATE_FREE 0u
#define REQ_STATE_WAITING 1u
#define REQ_STATE_PREFILLING 2u
#define REQ_STATE_DECODING 3u
#define REQ_STATE_FINISHED 4u
typedef struct { uint32_t tok_offset, seq_pos, req_slot, tile_m; } AttnTileDesc;
typedef struct {
    void *reqs, *bt_full, *bt_swa; KvPool *full_pool, *swa_pool; RadixTree *radix;
    uint32_t max_reqs, max_pages_req, token_budget, default_draft_b;
} SchedConfig;
typedef struct {
    uint64_t req_id;
    uint32_t state, slot_idx, prompt_len, prefill_done, seq_len, max_new_toks;
    uint32_t gen_toks, draft_b, radix_tail_node, radix_hit_pages, n_pages_alloc;
    uint32_t pending_toks, last_tok_start, flags;
    uint32_t *tok_buf_ptr; uint64_t admit_step; uint32_t draft_toks[8];
    uint32_t committed_pages; uint32_t _pad[3];
} SchedReq;
typedef struct {
    uint32_t M_total, M_pad16, n_decode_reqs, n_prefill_reqs;
    uint32_t n_decode_toks, n_prefill_toks, n_lmhead_toks, n_attn_tiles;
    uint32_t preempted_count, _pad0;
    uint64_t *tok_meta_ptr; AttnTileDesc *attn_tiles_ptr; uint32_t *q_offsets_ptr; uint32_t *seq_lens_ptr;
    uint32_t req_slots[SCHED_MAX_REQS], req_tok_start[SCHED_MAX_REQS], req_tok_count[SCHED_MAX_REQS];
} SchedBatch;
typedef struct {
    SchedReq *reqs; uint32_t *bt_full, *bt_swa; KvPool *full_pool, *swa_pool; RadixTree *radix;
    uint32_t max_reqs, max_pages_req, token_budget, default_draft_b;
    uint32_t n_active, n_waiting, n_finished_total, n_preemptions;
    uint64_t step_counter, stat_radix_hits, stat_prefill_toks, stat_decode_toks, stat_swa_evicted, stat_radix_commits;
} Scheduler;
_Static_assert(sizeof(SchedReq) == 128, "SchedReq");
_Static_assert(sizeof(Scheduler) == 128, "Scheduler");
extern int32_t  sched_init(Scheduler *, const SchedConfig *);
extern int32_t  sched_submit_req(Scheduler *, uint64_t, const uint32_t *, uint32_t, uint32_t, uint32_t);
extern uint32_t sched_build_batch(Scheduler *, SchedBatch *);
extern int32_t  sched_step_complete(Scheduler *, uint32_t, uint32_t, uint32_t);
extern void     sched_reap_finished(Scheduler *, uint32_t);

#define E_PAGES   2048u          /* device pool: 32K tokens */
#define E_MAXP    512u           /* pages per request (8192 tokens) */
#define E_NSESS   12u            /* ~12 x 5K-token contexts > device pool */
#define E_STREAM  (E_MAXP * 16u)
#ifndef E_SWA_WIN
#define E_SWA_WIN 2048u          /* KV_SWA_WINDOW_DEFAULT of the objects under test */
#endif
typedef struct {
    uint32_t stream[E_STREAM];
    uint32_t ctx;                /* tokens committed by previous turns */
    int32_t  slot;               /* -1 = thinking */
    uint32_t think, turns, sid, prompt;
} Sess;
static uint64_t edev_full[E_PAGES * 16], edev_swa[E_PAGES * 16];
static uint64_t ehost_full[8192 * 16], ehost_swa[8192 * 16];
static uint64_t e_swa_holes, e_idle, e_turns, e_out_total, e_out_swa, e_out_cancelled;
static uint64_t eval_tok(uint32_t t, uint32_t pos) { return ((uint64_t)t << 32) | (pos + 1u); }

static void e_apply(RadixTree *T, RadixHostTier *H) {
    if (!T->tier) return;
    check_list_disjoint(H->out_list, H->n_out, 1, H->n_slots, E_PAGES);
    check_list_disjoint(H->in_list, H->n_in, 0, H->n_slots, E_PAGES);
    for (uint32_t i = 0; i < H->n_out; i++) {
        KvXfer *x = &H->out_list[i];
        if (x->dev_full == RADIX_NULL && x->dev_swa == RADIX_NULL) { e_out_cancelled++; continue; }
        memcpy(&ehost_full[x->host_slot * 16], &edev_full[x->dev_full * 16], 128);
        e_out_total++;
        if (x->dev_swa != RADIX_NULL) { e_out_swa++; memcpy(&ehost_swa[x->host_slot * 16], &edev_swa[x->dev_swa * 16], 128); }
        else memset(&ehost_swa[x->host_slot * 16], 0, 128);
    }
    for (uint32_t i = 0; i < H->n_in; i++) {
        KvXfer *x = &H->in_list[i];
        memcpy(&edev_full[x->dev_full * 16], &ehost_full[x->host_slot * 16], 128);
        if (x->dev_swa != RADIX_NULL) memcpy(&edev_swa[x->dev_swa * 16], &ehost_swa[x->host_slot * 16], 128);
    }
    radix_tier_xfer_done(T);
}

static void e_new_session(Sess *s, uint32_t sid) {
    s->sid = sid; s->ctx = 0; s->slot = -1; s->turns = 0; s->think = rnd() % 8;
    for (uint32_t i = 0; i < E_STREAM; i++)
        s->stream[i] = (i < 512) ? (7u + i * 13u) : (sid * 2654435761u + i * 40503u) | 1u;  /* shared 512-tok system prompt */
}

/* Returns the radix-hit fraction of prompt tokens. */
static double e_run(uint32_t nslots, int attach, uint32_t steps, uint64_t *pageins_out) {
    static KvPool full, swa; static RadixTree tree; static RadixHostTier tier;
    static uint8_t fa[E_PAGES * 6], sa[E_PAGES * 6];
    static uint8_t ra[16384 * 132 + 32768 * 16];
    static uint8_t ta[8192 * 16 + 4096 * 32];
    static SchedReq reqs[4]; static uint32_t bt_full[4 * E_MAXP], bt_swa[4 * E_MAXP];
    static Sess sess[E_NSESS];
    static uint64_t tok_meta[1024]; static AttnTileDesc tiles[256]; static SchedBatch batch;
    memset(edev_full, 0, sizeof edev_full); memset(edev_swa, 0, sizeof edev_swa);
    kv_pool_init(&full, E_PAGES, fa); kv_pool_init(&swa, E_PAGES, sa);
    CHECK(radix_init(&tree, 16384, 32768, ra, &full, &swa) == 0);
    CHECK(radix_tier_init(&tier, nslots, 4096, ta) == 0);
    if (attach) radix_tier_attach(&tree, &tier);
    SchedConfig cfg = { reqs, bt_full, bt_swa, &full, &swa, &tree, 4, E_MAXP, 512, 1 };
    Scheduler sch; CHECK(sched_init(&sch, &cfg) == 0);
    memset(&batch, 0, sizeof batch);
    batch.tok_meta_ptr = tok_meta; batch.attn_tiles_ptr = tiles;
    uint32_t next_sid = 1;
    for (uint32_t i = 0; i < E_NSESS; i++) e_new_session(&sess[i], next_sid++);
    uint64_t prompt_toks = 0, checked = 0;
    for (uint32_t step = 0; step < steps; step++) {
        /* sessions whose think time ran out start their next turn */
        for (uint32_t i = 0; i < E_NSESS; i++) {
            Sess *s = &sess[i];
            if (s->slot >= 0) continue;
            if (s->think) { s->think--; continue; }
            uint32_t add = 200 + rnd() % 900;
            if (s->turns == 0) add += 512;
            uint32_t prompt = s->ctx + add;
            uint32_t gen = 4 + rnd() % 28;
            if (prompt + gen + 16 > E_STREAM || s->turns >= 8) { e_new_session(s, next_sid++); continue; }
            int32_t sl = sched_submit_req(&sch, s->sid, s->stream, prompt, gen, 1);
            if (sl < 0) continue;
            s->slot = sl; s->prompt = prompt; prompt_toks += prompt;
        }
        uint32_t m = sched_build_batch(&sch, &batch);
        e_apply(&tree, &tier);                       /* engine: ergo_kv_tier_flush */
        if (m == 0) { e_idle++; continue; }
        uint32_t nr = batch.n_decode_reqs + batch.n_prefill_reqs;
        for (uint32_t k = 0; k < nr; k++) {
            uint32_t sl = batch.req_slots[k];
            SchedReq *r = &reqs[sl];
            uint32_t t0 = batch.req_tok_start[k], tc = batch.req_tok_count[k];
            CHECK(tc > 0);
            uint32_t start = (uint32_t)tok_meta[t0];
            const uint32_t *st = r->tok_buf_ptr;
            /* attention context: full layers see [0, start), SWA layers the last window */
            for (uint32_t p = 0; p < start; p++) {
                uint32_t pg = bt_full[sl * E_MAXP + (p >> 4)];
                CHECK(pg < E_PAGES);
                CHECK(edev_full[pg * 16 + (p & 15)] == eval_tok(st[p], p));
                checked++;
            }
            uint32_t w0 = start > E_SWA_WIN ? ((start - E_SWA_WIN + 15) & ~15u) : 0;
            for (uint32_t p = w0; p < start; p++) {
                uint32_t pg = bt_swa[sl * E_MAXP + (p >> 4)];
                if (pg >= E_PAGES) {           /* pre-existing serving-core issue (no guard without tier) */
                    CHECK(!attach);
                    e_swa_holes++;
                    break;
                }
                CHECK(edev_swa[pg * 16 + (p & 15)] == eval_tok(st[p], p));
            }
            /* forward: write this step's tokens */
            for (uint32_t j = 0; j < tc; j++) {
                uint32_t p = (uint32_t)tok_meta[t0 + j];
                CHECK((uint32_t)(tok_meta[t0 + j] >> 32) == sl);
                uint32_t pf = bt_full[sl * E_MAXP + (p >> 4)], ps = bt_swa[sl * E_MAXP + (p >> 4)];
                CHECK(pf < E_PAGES && ps < E_PAGES);
                edev_full[pf * 16 + (p & 15)] = eval_tok(st[p], p);
                edev_swa[ps * 16 + (p & 15)] = eval_tok(st[p], p);
            }
        }
        for (uint32_t k = 0; k < nr; k++) {
            uint32_t sl = batch.req_slots[k];
            int32_t stt = sched_step_complete(&sch, sl, reqs[sl].state == REQ_STATE_DECODING ? 1 : 0, 0);
            if (stt == (int32_t)REQ_STATE_FINISHED) {
                for (uint32_t i = 0; i < E_NSESS; i++) if (sess[i].slot == (int32_t)sl) {
                    sess[i].ctx = reqs[sl].seq_len; sess[i].slot = -1;
                    sess[i].turns++; sess[i].think = 2 + rnd() % 40; e_turns++;
                }
                sched_reap_finished(&sch, sl);
            }
        }
        if (attach && (step % 50) == 0) {
            /* tree/tier invariants (request refs unknown here: skip the pool check) */
            RadixTree *T = &tree; uint32_t hosts = 0;
            for (uint32_t i = 0; i < T->max_nodes; i++) {
                RadixNode *n = &T->nodes[i];
                if (!(n->flags & RADIX_NODE_VALID)) continue;
                if (n->flags & RADIX_NODE_HOST) { hosts++; CHECK(tier.slot_owner[n->host_slot] == i); }
                else CHECK(n->pid_full != RADIX_NULL && full.ref_cnt[n->pid_full] > 0);
            }
            CHECK(tier.free_top + hosts == tier.n_slots);
        }
    }
    CHECK(checked > 0);
    if (getenv("KVT_DEBUG"))
        fprintf(stderr, "    page-outs with an SWA page: %llu / %llu (cancelled in-flush: %llu)\n", (unsigned long long)e_out_swa,
                (unsigned long long)e_out_total, (unsigned long long)e_out_cancelled),
        fprintf(stderr, "    idle steps %llu turns %llu waiting %u active %u decode %llu\n", (unsigned long long)e_idle,
                (unsigned long long)e_turns, sch.n_waiting, sch.n_active, (unsigned long long)sch.stat_decode_toks);
    e_idle = e_turns = 0;
    if (getenv("KVT_DEBUG"))
        fprintf(stderr, "    run(nslots=%u attach=%d): hits %llu/%llu prefill %llu commits %llu preempt %u | out %llu in %llu drops %llu adopts %llu refused %llu live %u free_full %u\n",
                nslots, attach, (unsigned long long)sch.stat_radix_hits, (unsigned long long)prompt_toks,
                (unsigned long long)sch.stat_prefill_toks, (unsigned long long)sch.stat_radix_commits, sch.n_preemptions,
                (unsigned long long)tier.stat_pageouts, (unsigned long long)tier.stat_pageins,
                (unsigned long long)tier.stat_host_drops, (unsigned long long)tier.stat_adopts,
                (unsigned long long)tier.stat_xfer_full, tree.live_nodes, kv_pool_free_count(&full));
    if (pageins_out) *pageins_out = tier.stat_pageins;
    return (double)sch.stat_radix_hits / (double)prompt_toks;
}

static void test_sched_agentic(void) {
    uint64_t pi = 0;
    e_swa_holes = 0;
    double off = e_run(0, 0, 6000, NULL);
    uint64_t holes = e_swa_holes;
    double zero = e_run(0, 1, 6000, NULL);
    double on = e_run(8192, 1, 6000, &pi);
    printf("  [OK] scheduler-driven AgentX sessions, KV content verified every step:\n"
           "       radix hit (prompt tokens): no tier %.1f%%, tier w/ 0 slots %.1f%%, host tier %.1f%% (page-ins %llu)\n",
           100 * off, 100 * zero, 100 * on, (unsigned long long)pi);
    printf("       baseline (no tier, no SWA guard): %llu request-steps attended an SWA page that was\n"
           "       never kept (bt_swa = RADIX_NULL inside the window) -> pre-existing issue, see KV_TIER.md\n",
           (unsigned long long)holes);
    CHECK(on > zero);
}

int main(void) {
    printf("test_kv_host_tier (PLASM_KV_HOST_TIER)\n");
    test_basic_cycle();
    test_branch_partial();
    test_host_exhaustion();
    test_refcounts_pins();
    test_partial_device_pool();
    test_adopt();
    test_node_reclaim();
    test_detached();
    test_soak();
    test_sched_agentic();
    printf("ALL KV HOST TIER TESTS PASSED\n");
    return 0;
}
