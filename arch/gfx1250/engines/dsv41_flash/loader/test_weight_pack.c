/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSV41_WEIGHT_PACK: small weights in shared 2 MB pages (dsv41_weight_pack.h).
 *   1  planner, no files: every layer at both levels and random lists. No overlap, borders, alignment, groups together, pages well used;
 *      the check itself must refuse broken plans.
 *   2  with a checkpoint directory: headers only, all 44 layers. The packed load fills the same fields as the plain one, every weight
 *      lies in an allocation of its rank, no two overlap, nothing but the small weights shares a page.
 *   3  the same directory: layers 1, 2 and 40 and the step's own weights with their data, byte for byte against the plain load.
 * usage: test_weight_pack [CHECKPOINT_DIR] */
#define _DEFAULT_SOURCE
#include "dsv41_model_loader.h"
#include "dsv41_weight_pack.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

static int bad;
#define CHECK(c, ...) do { if (!(c)) { bad = 1; printf("FAIL line %d: ", __LINE__); printf(__VA_ARGS__); puts(""); } } while (0)

/* 0 = a legal plan */
static int plan_bad(const WpItem *it, uint32_t n, int np) {
    if (np < 0 || np > (int)WP_MAX_PAGE) return 1;
    uint32_t used[WP_MAX_PAGE] = {0};
    for (uint32_t i = 0; i < n; ++i) {
        if (it[i].page >= (uint32_t)np || it[i].off % WP_ALIGN || (uint64_t)it[i].off + it[i].bytes > WP_PAGE) return 2;
        used[it[i].page] = 1;
        for (uint32_t j = 0; j < i; ++j)
            if (it[i].page == it[j].page && it[i].off < it[j].off + it[j].bytes && it[j].off < it[i].off + it[i].bytes) return 3;
    }
    for (int p = 0; p < np; ++p) if (!used[p]) return 4;
    for (uint32_t i = 0; i < n;) {   /* a group that fits into a page lies in one */
        uint64_t s = 0;
        uint32_t j = i, one = 1;
        for (; j < n && it[j].group == it[i].group; ++j) { s += (it[j].bytes + 255ull) & ~255ull; one &= it[j].page == it[i].page; }
        if (s <= WP_PAGE && !one) return 5;
        i = j;
    }
    return 0;
}
static uint32_t layer_list(int L, int level, WpItem *it) {
    uint32_t n = 0;
    for (uint32_t k = 0; k < WP_KINDS; ++k) {
        uint64_t sz[4];
        dsv41_model_expected_wref_fields(L, WP_ORDER[k], 1, sz);
        for (int j = 0; j < 4; ++j) if (wp_moves(level, WP_ORDER[k], sz[j])) it[n++] = (WpItem){(uint32_t)sz[j], WP_ORDER[k], 0, 0};
    }
    return n;
}
static void planner(void) {
    static WpItem it[256];
    uint8_t seen[W_COUNT] = {0};
    for (uint32_t k = 0; k < WP_KINDS; ++k) { CHECK(!seen[WP_ORDER[k]], "weight %u twice in WP_ORDER", WP_ORDER[k]); seen[WP_ORDER[k]] = 1; }
    for (int w = 1; w < W_COUNT; ++w) CHECK(seen[w] || w == W_FINAL || w == W_MOE_GU || w == W_MOE_DN, "weight %d has no place in WP_ORDER", w);
    for (int L = 0; L < 43; ++L) for (int level = 1; level <= 2; ++level) {
        const uint32_t n = layer_list(L, level, it);
        const int np = wp_plan(it, n), b = plan_bad(it, n, np);
        CHECK(!b && n >= 8, "layer %d level %d: rule %d broken, %u weights, %d pages", L, level, b, n, np);
        CHECK(level == 1 ? np == 2 && n == 8 : np >= 2 && np <= 4, "layer %d level %d: %d pages", L, level, np);
        uint32_t f = 0;
        for (uint32_t i = 0; i < n; ++i) if (it[i].group == W_HC_ATTN || it[i].group == W_HC_FFN) f += it[i].off == 0;
        CHECK(level == 2 || f == 2, "layer %d: a seam does not start its page", L);
        if (L == 3 && level == 2) CHECK(np == 2, "a plain target layer takes %d pages", np);
    }
    uint64_t s = 1;
#define RN (s = s * 6364136223846793005ull + 1442695040888963407ull, (uint32_t)(s >> 33))
    uint32_t full = 0, split = 0;
    for (int t = 0; t < 200000; ++t) {
        const uint32_t n = 1 + RN % 40;
        uint32_t g = 0;
        uint64_t sum = 0;
        for (uint32_t i = 0; i < n; ++i) { g += RN % 3 == 0; const uint32_t c = RN % 8; it[i] = (WpItem){c == 0 ? WP_PAGE - RN % 3 : c < 3 ? 1 + RN % (WP_PAGE - 1) : 1 + RN % 70000, g, 77, 77}; sum += (it[i].bytes + 255ull) & ~255ull; }
        const int np = wp_plan(it, n);
        if (np < 0) { ++full; CHECK(sum > 6ull * WP_PAGE, "list %d refused, %llu bytes", t, (unsigned long long)sum); continue; }   /* first fit leaves less than half of all but one page free, groups aside */
        const int b = plan_bad(it, n, np);
        CHECK(!b, "random list %d: rule %d broken", t, b);
        for (uint32_t i = 1; i < n; ++i) split += it[i].group == it[i - 1].group && it[i].page != it[i - 1].page;
        if (bad) return;
    }
    CHECK(full && split, "random lists never full (%u) or never split (%u)", full, split);
    it[0] = (WpItem){0, 0, 0, 0}; CHECK(wp_plan(it, 1) == -1, "empty weight taken");
    it[0] = (WpItem){WP_PAGE + 1, 0, 0, 0}; CHECK(wp_plan(it, 1) == -1, "weight above 2 MB taken");
    it[0] = (WpItem){WP_PAGE, 0, 9, 9}; CHECK(wp_plan(it, 1) == 1 && !it[0].page && !it[0].off, "weight of one page");
    CHECK(wp_plan(it, 0) == 0, "empty list");
    /* broken plans */
    const uint32_t n = layer_list(3, 2, it);
    const int np = wp_plan(it, n);
    WpItem k = it[2];
    it[2].off = it[1].off; CHECK(plan_bad(it, n, np) == 3, "overlap not seen"); it[2] = k;
    it[2].off += 64; CHECK(plan_bad(it, n, np) == 2, "alignment not seen"); it[2] = k;
    it[2].off = WP_PAGE - 256 + 0; it[2].bytes = 257; CHECK(plan_bad(it, n, np) == 2, "border not seen"); it[2] = k;
    it[2].page = 1; it[2].off = WP_PAGE - 256; CHECK(plan_bad(it, n, np) == 5, "torn group not seen"); it[2] = k;
    CHECK(plan_bad(it, n, np + 1) == 4, "empty page not seen");
    CHECK(!plan_bad(it, n, np), "the plan itself");
    printf("planner: 43 layers x 2 levels, 200000 random lists (%u full, %u torn above 2 MB), broken plans refused\n", full, split);
}

/* ---- loads: the address rule of the runtime, memory mapped only when touched */
typedef struct { uint64_t va, n; int r; } Span;
static Span sp[200000];
static uint32_t nsp;
static uint64_t cur[4];
static int shift_;   /* self test: pages off the border */
static void *a_vram(void *c, int r, size_t n, uint64_t *va) {
    (void)c;
    if (!cur[r]) cur[r] = 0x300000000000ull + ((uint64_t)r << 40);
    const uint64_t z = (n + 4095) & ~4095ull, step = z >= WP_PAGE ? WP_PAGE : 65536;
    const uint64_t a = (step == WP_PAGE ? (cur[r] + step - 1) & ~(step - 1) : cur[r]) + (n == WP_PAGE && shift_ ? 65536 : 0);
    cur[r] = a + ((z + step - 1) & ~(step - 1));
    void *p = mmap((void *)(uintptr_t)a, z, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE | MAP_FIXED, -1, 0);
    if (p == MAP_FAILED || nsp == 200000) { *va = 0; return NULL; }
    sp[nsp++] = (Span){a, n, r};
    *va = a;
    return p;
}
static void f_vram(void *c, int r, void *p, size_t n) {
    (void)c; (void)r;
    munmap(p, (n + 4095) & ~(size_t)4095);
    for (uint32_t i = 0; i < nsp; ++i) if (sp[i].va == (uint64_t)(uintptr_t)p) { sp[i] = sp[--nsp]; return; }
    CHECK(0, "free of an unknown buffer");
}
static int load(Dsv41Model *m, const char *dir, int level, uint64_t mask, int dry) {
    const Dsv41MemOps ops = {.alloc_vram = a_vram, .free_vram = f_vram};
    Dsv41LoadConfig c = {.model_dir = dir, .layer_mask = mask, .dry_plan_only = dry, .skip_engram_tables = 1, .tile_moe_gu = 1, .tile_moe_dn = 1, .plane_gemm = 1, .weight_pack = level};
    char err[512] = "";
    const int rc = dsv41_model_load(&c, &ops, m, err, sizeof err);
    if (rc && level >= 0 && level <= 2 && !shift_) { bad = 1; printf("FAIL load level %d: %s\n", level, err); }
    return rc;
}
/* every weight of the model as (address, bytes), in a fixed order; 0 where the model has none */
typedef struct { uint64_t va, n; int r, small; } Wt;
static uint32_t weights(const Dsv41Model *m, Wt *o) {
    uint32_t n = 0;
    for (int r = 0; r < 4; ++r) {
        for (int L = 0; L < (int)DSV41_MODEL_LAYERS; ++L) for (int w = 1; w < W_COUNT; ++w) {
            uint64_t sz[4];
            dsv41_model_expected_wref_fields(L, w, 1, sz);
            const Dsv41WRef *x = &m->w[r][L][w];
            const uint64_t p[4] = {x->a, x->b, x->c, x->d};
            for (int j = 0; j < 4; ++j) o[n++] = (Wt){p[j], p[j] ? sz[j] : 0, r, w == W_FINAL || wp_moves(2, w, sz[j])};
        }
        const Dsv41DraftWeights *d = &m->draft_weights[r];
        const struct { const void *p; uint64_t n; } g[] = {{d->embed, 0}, {d->head, 0}, {d->main_norm, 10240}, {d->kv_norm, 3 * 512 * 2}, {d->markov_embed, 0}, {d->markov_head, 0}, {d->confidence, 5376 * 2}};
        for (uint32_t i = 0; i < sizeof g / sizeof *g; ++i) o[n++] = (Wt){(uint64_t)(uintptr_t)g[i].p, g[i].n, r, g[i].n != 0};
        for (int j = 0; j < 2; ++j) o[n++] = (Wt){m->engram_base[r].gw[j], m->engram_base[r].gw[j] ? 4 * 5120 * 4 : 0, r, 1};
    }
    return n;
}
static int by_va(const void *a, const void *b) { const uint64_t x = ((const Wt *)a)->va, y = ((const Wt *)b)->va; return (x > y) - (x < y); }
static int span_cmp(const void *a, const void *b) { const uint64_t x = ((const Span *)a)->va, y = ((const Span *)b)->va; return (x > y) - (x < y); }
static const Span *span_of(uint64_t va) { uint32_t lo = 0, hi = nsp; while (lo < hi) { const uint32_t k = (lo + hi) / 2; if (sp[k].va + sp[k].n <= va) lo = k + 1; else hi = k; } return lo < nsp && sp[lo].va <= va ? &sp[lo] : NULL; }
enum { NW = 4 * (44 * W_COUNT * 4 + 16) };
static Wt w0[NW], w1[NW], ws[NW];
static void where(const Dsv41Model *m, const Dsv41Model *plain, int level) {
    qsort(sp, nsp, sizeof *sp, span_cmp);
    const uint32_t n0 = weights(plain, w0), n = weights(m, w1);
    uint32_t moved = 0;
    CHECK(n == n0, "lists");
    for (uint32_t i = 0; i < n; ++i) {
        CHECK(!w1[i].va == !w0[i].va, "weight %u: %#llx, plain %#llx", i, (unsigned long long)w1[i].va, (unsigned long long)w0[i].va);
        if (!w1[i].va) continue;
        const Span *s = span_of(w1[i].va);
        CHECK(s && s->r == w1[i].r && w1[i].va + w1[i].n <= s->va + s->n, "weight %u is not inside an allocation of its rank", i);
        if (!s) continue;
        const int shared = s->n == WP_PAGE && w1[i].n != WP_PAGE;
        CHECK(!shared || (w1[i].small && !(s->va & (WP_PAGE - 1))), "weight %u in a page it should not be in", i);
        CHECK(level != 2 || shared == w1[i].small, "weight %u: small %d, shared %d", i, w1[i].small, shared);
        moved += shared;
    }
    memcpy(ws, w1, n * sizeof *ws);
    qsort(ws, n, sizeof *ws, by_va);
    for (uint32_t i = 1; i < n; ++i) CHECK(!ws[i - 1].va || ws[i - 1].va + ws[i - 1].n <= ws[i].va, "weights overlap at %#llx", (unsigned long long)ws[i].va);
    CHECK(level ? moved && m->weight_pack_pages : !moved && !m->weight_pack_pages, "level %d: %u weights moved, %u pages", level, moved, m->weight_pack_pages);
    printf("  level %d: %5u weights a rank in %3u shared pages, %.3f GB a rank (%+.1f MB)\n", level, moved / 4, m->weight_pack_pages, m->weight_vram_per_rank[0] / 1e9,
           ((double)m->weight_vram_per_rank[0] - (double)plain->weight_vram_per_rank[0]) / 1e6);
}
static void loads(const char *dir) {
    static Dsv41Model m[3];
    puts("all layers, headers only");
    for (int v = 0; v < 3; ++v) if (load(&m[v], dir, v, 0, 1)) return;
    for (int v = 0; v < 3; ++v) where(&m[v], &m[0], v);
    for (int v = 0; v < 3; ++v) dsv41_model_free(&m[v]);
    CHECK(!nsp, "%u buffers left", nsp);
    static Dsv41Model x;
    CHECK(load(&x, dir, 3, 0, 1) < 0 && load(&x, dir, -1, 0, 1) < 0, "level out of range taken");
    shift_ = 1; CHECK(load(&x, dir, 1, 0, 1) < 0 && load(&x, dir, 2, 0, 1) < 0, "pages off the 2 MB border taken"); shift_ = 0;
    CHECK(!nsp, "%u buffers left after a refused load", nsp);
    puts("layers 1, 2, 40 and the step's own weights, with data");
    for (int v = 0; v < 3; ++v) if (load(&m[v], dir, v, 1ull << 1 | 1ull << 2 | 1ull << 40, 0)) return;
    for (int v = 1; v < 3; ++v) {
        where(&m[v], &m[0], v);
        uint64_t bytes = 0;
        uint32_t df = 0, nz = 0, live = 0;
        const uint32_t n = weights(&m[0], w0);
        weights(&m[v], w1);
        for (uint32_t i = 0; i < n; ++i) if (w0[i].va && w0[i].n) {
            const uint8_t *a = (const uint8_t *)(uintptr_t)w0[i].va, *b = (const uint8_t *)(uintptr_t)w1[i].va;
            df += memcmp(a, b, w0[i].n) != 0;
            bytes += w0[i].n;
            ++live;
            for (uint64_t k = 0; k < w0[i].n; ++k) if (b[k]) { ++nz; break; }
        }
        CHECK(!df && nz + 8 > live, "level %d: %u weights with other bytes", v, df);
        printf("  level %d: %.2f GB equal to the plain load, %u weights, %u of them all zero\n", v, bytes / 1e9, live, live - nz);
    }
    for (int v = 0; v < 3; ++v) dsv41_model_free(&m[v]);
}
int main(int c, char **v) {
    setvbuf(stdout, NULL, _IOLBF, 0);
    planner();
    if (c > 1) loads(v[1]); else puts("no checkpoint directory given: planner only");
    puts(bad ? "WEIGHT_PACK_FAIL" : "WEIGHT_PACK_OK");
    return bad;
}
