/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU test of the early end of prefill steps (dsv41_serve_early_end) and of its cache rule.
 *
 * The device is a taint model of the 40 layers plus the 3 draft layers. Every row of the sliding-window pool keeps,
 * for each layer, the hash of the token prefix it was computed from, or 0 when it is not right: written by a row
 * whose layer input was not right, or not written at all (a cut step poisons layers 21..39 and the draft).
 * A step follows the ids that the engine really gets (extend_ptr / extend_ids of the text wire, the full page
 * table of the run): the output of a layer is right only if its input is right and all rows it reads hold the
 * hash of this request's own prefix. A logits row with a wrong last layer gives a wrong token. So one read of KV that
 * was not written, or was made from it, shows as a wrong text, and is counted as well.
 * After every step all pages that the prefix cache publishes must be right in all 43 layers.
 *   test_early_end ENGRAM_LUT BLOB_DIR...
 *   EE_SLOW=1: the stock radix insert (sched_fast_radix 0) instead of the resuming one.
 *   EE_MUTATE=warm0|warm16|dist: break the rule; the test must fail.
 */
#define main serve_main
#include "test_serve.c"
#undef main
#include "../plan/dsv41_step_plan.h"

#define T_POOL 2048u          /* = POOL: the index inputs of test_serve's fill() */
#define T_MPR  600u
#define T_SLOTS 24u
#define T_CTX  9600u
#define LAYERS 43u            /* 40 + DSpark */
enum { STOP = 20, KEEP = 64 };

static uint64_t tag[T_POOL * 16][LAYERS], ftag[T_POOL * 16];
static U tfull[T_SLOTS][T_MPR], tswa[T_SLOTS][T_MPR];
static uint64_t H[T_SLOTS][T_CTX + 1];
static U hn[T_SLOTS]; static uint64_t hid[T_SLOTS];
static uint64_t bad_logits, bad_draft, bad_full, bad_node, cut_rows, rows_all, cut_steps, bad_cut;
static uint64_t fused;               /* prompt chunks of several rows inside a decode step */
static U missed;                    /* steps with a used miss counter of a long prompt (short-first) */
static U cut_long, uncut_long;       /* long prompts between short ones: with and without cut steps */
static U published;                 /* most complete window pages seen in the tree */
static const char *mut;
extern void sched_cancel_req(void *s, uint32_t slot);
extern void sched_reap_finished(void *s, uint32_t slot);
extern uint32_t sched_swa_radix_commit_first, sched_fast_radix, sched_short_first, sched_short_age;

static uint64_t mix(uint64_t h, U t) {
    h = (h ^ (t + 0x9E3779B97F4A7C15ull)) * 0xBF58476D1CE4E5B9ull;
    h ^= h >> 29; h *= 0x94D049BB133111EBull; h ^= h >> 32;
    return h ? h : 1;
}
static U next_tok(uint64_t h) { return (U)((h >> 7) % 129000u); }

/* launch lists: the first cut and the first full mid-prefill step of each shape */
typedef struct { U M, batch, n, nq, pos; Dsv41Launch l[PL_MAX_LAUNCH]; uint8_t bar[PL_MAX_LAUNCH]; U grid[PL_MAX_LAUNCH]; FakeEnq q[PL_MAX_LAUNCH]; } Shape;
static Shape *shp[2]; static U nshp[2];
enum { MAXSHP = 256 };
static uint64_t far_n, far_r, far_all, far_d;   /* full steps with a chunk that could be cut: number, rows of such chunks, all rows, with decode rows */
static void keep_shape(const Dsv41Engine *en, const Dsv41TextBatch *t) {
    const int c = t->early_end != 0;
    for (U i = 0; i < nshp[c]; ++i) if (shp[c][i].M == t->rows && shp[c][i].batch == t->batch && shp[c][i].pos == t->before[0].position) return;
    if (nshp[c] == MAXSHP || (t->batch == 1 && nshp[c] >= MAXSHP / 2)) return;
    Shape *s = &shp[c][nshp[c]++];
    const Dsv41Plan *p = &en->plan[0];
    s->pos = t->before[0].position; s->M = t->rows; s->batch = t->batch; s->n = p->n; s->nq = 0;
    for (U i = 0; i < p->n; ++i) { s->l[i] = p->l[i]; s->grid[i] = en->grid[0][i]; }
    for (U i = 0; i < fake_n; ++i) if (fake_log[i].gpu == 0 && s->nq < PL_MAX_LAUNCH) s->q[s->nq++] = fake_log[i];
}

static int taint(void *ctx, Dsv41Engine *en, Dsv41EngineText *xx) {
    (void)ctx;
    const Dsv41TextBatch *t = &xx->t;
    static uint8_t in[DSV41_ROWS], next[DSV41_ROWS];
    static U slot_of[DSV41_ROWS], pos_of[DSV41_ROWS];
    if (t->no_logits) keep_shape(en, t);
    for (U j = t->verifies; j < t->batch && t->verifies; ++j) if (t->wire.runs[j].width > 1) fused++;
    fake_n = 0;
    rows_all += t->rows;
    if (sv.early_keep) {   /* what the server must report for full steps (early_mixed) */
        U f = 0;
        for (U j = t->verifies; j < t->batch; ++j) {
            const Dsv41DraftRun *q = &t->wire.runs[j]; const SvSchedReq *r = &sv.reqs[(U)(t->live[j] - sv.st)];
            if (q->position + q->width + dsv41_early_end_dist(KEEP) <= r->prompt_len + r->gen_toks) f += q->width;
        }
        if (f && !t->early_end) { far_n++; far_r += f; far_all += t->rows; far_d += t->verifies != 0; }
    }
    if (t->early_end) {
        cut_steps++; cut_rows += t->rows;
        if (t->verifies || !t->no_logits) bad_cut++;
    }
    for (U j = 0; j < t->batch; ++j) {   /* prefix hashes of every run's tokens */
        const Dsv41DraftRun *run = &t->wire.runs[j];
        const U sl = (U)(t->live[j] - sv.st), p0 = t->before[j].position;
        if (hid[sl] != t->live[j]->id || hn[sl] > p0) { hid[sl] = t->live[j]->id; hn[sl] = 0; H[sl][0] = 0x1234567; }
        for (U p = hn[sl]; p < p0; ++p) H[sl][p + 1] = mix(H[sl][p], sv.tok[sl][p]);
        for (U k = 0; k < run->width; ++k) {
            H[sl][p0 + k + 1] = mix(H[sl][p0 + k], t->tokens[run->first + k]);
            slot_of[run->first + k] = sl; pos_of[run->first + k] = p0 + k;
            in[run->first + k] = 1;
        }
        hn[sl] = p0;   /* verify rows may be rejected: hash them again from the committed text */
        /* long-context KV: all rows before the run are read through the full page table (written by all steps) */
        for (U p = 0; p < p0; ++p) if (ftag[t->runs[j].pids[p >> 4] * 16u + (p & 15)] != H[sl][p + 1]) { bad_full++; break; }
    }
    for (U L = 0; L < 40; ++L) {
        const int off = t->early_end && L > STOP;
        for (U r = 0; r < t->rows; ++r) {
            const uint64_t h = in[r] && !off ? H[slot_of[r]][pos_of[r] + 1] : 0;
            tag[t->phys[r]][L] = h;
            if (L >= 37) tag[t->phys[r]][L + 3] = h;        /* draft KV: made from the inputs of layers 37..39 */
        }
        if (off) continue;
        for (U r = 0; r < t->rows; ++r) {
            const U a = (U)t->wire.extend_ptr[r], b = (U)t->wire.extend_ptr[r + 1], p = pos_of[r];
            next[r] = in[r];
            if (b - a != (p < 127 ? p + 1 : 128)) { printf("  FAIL window of %u rows at position %u\n", b - a, p); ++fails; return -1; }
            for (U i = a; i < b && next[r]; ++i)
                next[r] = tag[t->wire.extend_ids[i]][L] == H[slot_of[r]][p - (b - 1 - i) + 1];
        }
        if (L == STOP) for (U j = 0; j < t->batch; ++j) {   /* inputs of the last long-context layer */
            const Dsv41DraftRun *run = &t->wire.runs[j];
            for (U k = 0; k < run->width; ++k)
                ftag[t->runs[j].pids[(run->position + k) >> 4] * 16u + ((run->position + k) & 15)] =
                    in[run->first + k] ? H[slot_of[run->first + k]][run->position + k + 1] : 0;
        }
        memcpy(in, next, t->rows);
    }
    for (int r = 0; r < en->n_rank; ++r) {
        U *top = dsv41_engine_buf(en, r, B_TOP_IDS), *dk = dsv41_engine_buf(en, r, B_DKEEP), *dn = dsv41_engine_buf(en, r, B_DNEXT);
        for (U j = 0; j < t->batch && !t->no_logits; ++j) {
            const Dsv41DraftRun *run = &t->wire.runs[j];
            const U sl = slot_of[run->first], p0 = run->position;
            /* a prefill run that shares a verify step gets logits too; only the row that ends the prompt is used */
            const U used = j < t->verifies || p0 + run->width == sv.reqs[sl].prompt_len + sv.reqs[sl].gen_toks;
            for (U h = 0; h < run->width; ++h) {
                const U ok = in[run->first + h];
                if (!ok && used && !r && (j < t->verifies || h + 1 == run->width)) bad_logits++;
                const U v = next_tok(H[sl][p0 + h + 1]) + !ok;
                if (xx->seed_head) { if (h + 1 == run->width) top[j] = v; } else top[run->first + h] = v;
            }
            if (j < t->verifies) {
                U k = 1;
                while (k < run->width && t->tokens[run->first + k] == top[run->first + k - 1]) k++;
                dk[j] = k;
                const U row = run->first + k - 1, a = (U)t->wire.extend_ptr[row], b = (U)t->wire.extend_ptr[row + 1];
                U good = 1;
                for (U L = 40; L < LAYERS; ++L) for (U i = a; i < b; ++i)
                    good &= tag[t->wire.extend_ids[i]][L] == H[sl][pos_of[row] - (b - 1 - i) + 1];
                if (!good && !r) bad_draft++;
                uint64_t h = H[sl][p0 + k];
                for (U q = 0; q < 6; ++q) {
                    const U v = q ? next_tok(h) : top[row];
                    dn[6 * j + q] = v + (q && (pos_of[row] + q) % 7 == 0);
                    h = mix(h, v);
                }
            }
        }
        *(U *)dsv41_engine_buf(en, r, B_LAMPORT_ERR) = 0;
        *(U *)dsv41_engine_buf(en, r, B_DERR) = 0;
    }
    return 0;
}

/* every window page that the prefix cache offers must be right in all layers */
static void check_tree(void) {
    const uint8_t *nodes = (const uint8_t *)(uintptr_t)sv.tree[0];
    const U max = (U)sv.tree[6];
    U live = 0;
    for (U n = 0; n < max; ++n) {
        const U *nd = (const U *)(nodes + 64ull * n), fl = nd[14], pid = nd[4];
        if (!(fl & 1) || pid == ~0u) continue;
        ++live;
        U bad = 0;
        for (U r = 0; r < 16; ++r) for (U L = 0; L < LAYERS; ++L) bad |= !tag[pid * 16 + r][L] || tag[pid * 16 + r][L] != tag[pid * 16 + r][0];
        bad_node += bad;
    }
    if (live > published) published = live;
}

/* ---- requests */
enum { MAXQ = 4096 };
typedef struct { U *p, len, gen, n, wrong, done, hit, cancelled; int slot; uint64_t h; } Req;
static Req rq[MAXQ]; static U nrq, open_n;
static void emit2(void *ctx, uint64_t id, U t, int last) {
    (void)ctx;
    Req *q = &rq[id - 1];
    q->wrong += t != next_tok(q->h);
    q->h = mix(q->h, t); q->n++;
    if (last) { q->done++; q->hit = sv.reqs[q->slot].radix_hit_pages; open_n--; }
}
static U submit(const U *p, U len, U gen) {
    Req *q = &rq[nrq];
    if (nrq == MAXQ) { printf("  FAIL request table\n"); exit(1); }
    memset(q, 0, sizeof *q);
    q->p = malloc(4ull * len); memcpy(q->p, p, 4ull * len); q->len = len; q->gen = gen; q->h = 0x1234567;
    for (U i = 0; i < len; ++i) q->h = mix(q->h, p[i]);
    q->slot = dsv41_serve_submit(&sv, ++nrq, p, len, gen);
    CHECK(q->slot >= 0, "submit of %u tokens: %d", len, q->slot);
    if (q->slot >= 0) open_n++;
    return nrq - 1;
}
static void cancel(U q) {
    const U sl = (U)rq[q].slot;
    if (rq[q].done || rq[q].cancelled || sv.reqs[sl].req_id != q + 1) return;
    sched_cancel_req(sv.sched, sl);
    sched_reap_finished(sv.sched, sl);
    free(sv.tok[sl]); sv.tok[sl] = NULL; sv.carry[sl] = 0; memset(&sv.st[sl], 0, sizeof sv.st[sl]);
    rq[q].cancelled = 1; open_n--;
}
static int step(void) {
    const char *why = "";
    const int rc = dsv41_serve_iteration(&sv, &why);
    if (rc < 0) { printf("  FAIL iteration: %s\n", why); ++fails; return -1; }
    check_tree();
    return rc;
}
static void drain(void) { for (int i = 0; open_n && i < 20000; ++i) if (step() < 0) { open_n = 0; return; } CHECK(!open_n, "%u requests did not finish", open_n); }
static void verdict(U q) { CHECK(rq[q].cancelled || (!rq[q].wrong && rq[q].n == rq[q].gen && rq[q].done == 1), "request %u: %u of %u tokens, %u wrong", q, rq[q].n, rq[q].gen, rq[q].wrong); }

static uint64_t rng = 88172645463325252ull;
static U rnd(U n) { rng ^= rng << 13; rng ^= rng >> 7; rng ^= rng << 17; return (U)(rng % n); }
static void fresh(U *p, U n) { for (U i = 0; i < n; ++i) p[i] = rnd(129000); }

static Dsv41TextConfig tcfg;
static U short_first;               /* short prompts first, its miss counter lives in SvSchedReq._pad[0] */
static uint64_t far_total;
static U evict_n; static uint64_t evict_runs;   /* batch eviction in part 6 */
static void far_check(void) {
    CHECK(mut || (sv.early_mixed == far_n && sv.early_far_rows == far_r && sv.early_mixed_rows == far_all && sv.early_mixed_dec == far_d),
          "steps with a chunk that could be cut: %llu, the test counts %llu", (unsigned long long)sv.early_mixed, (unsigned long long)far_n);
    far_total += far_n; far_n = far_r = far_all = far_d = 0;
}
static void server(U big, U early, U commit_first, U swa_pages) {
    far_check();
    const char *why = "";
    dsv41_serve_big(big); dsv41_serve_early_end(early); dsv41_serve_early_commit_first(commit_first); dsv41_serve_evict_batch(evict_n, evict_n);
    dsv41_serve_fuse_mixed(short_first != 0);
    dsv41_serve_big_mixed(short_first && big == 1024 ? 256 : 0);   /* small chunks next to decode rows: fused in the wide build */
    if (DSV41_DRAFT_MAX >= 64) dsv41_serve_wide_decode(big >= 384 ? 64 : 42);
    sched_short_first = short_first; sched_short_age = 3;
    free(sv.full_arena); free(sv.swa_arena); free(sv.tree_arena); free(sv.meta); free(sv.tiles); free(sv.q_off); free(sv.seq_lens);
    for (U i = 0; i < T_SLOTS; ++i) free(sv.tok[i]);
    memset(tag, 0, sizeof tag); memset(ftag, 0, sizeof ftag); memset(hid, 0, sizeof hid);
    if (dsv41_serve_init2(&sv, &e, &x, &tcfg, T_SLOTS, T_MPR, T_POOL, swa_pages, &tfull[0][0], &tswa[0][0], 129200, &why)) {
        printf("serve init: %s\nEARLY_END_FAIL\n", why); exit(1);
    }
    sv.wait = taint; sv.emit = emit2;
    CHECK(sched_swa_radix_commit_first == (early && commit_first), "window pages offered: %u, early end %u, switch %u", sched_swa_radix_commit_first, early, commit_first);
    for (U i = 0; i < T_SLOTS; ++i) CHECK(!sv.reqs[i].swa_frontier, "slot %u starts with a frontier", i);
    sched_swa_radix_commit_first = commit_first;
    if (getenv("EE_SLOW")) sched_fast_radix = 0;
    if (early && mut) {
        if (!strcmp(mut, "warm0")) sv.early_warm = 0;                          /* mark only the cut pages themselves */
        if (!strcmp(mut, "warm16")) sv.early_warm -= 32;                       /* one page short at least */
        if (!strcmp(mut, "dist")) { sv.early_dist -= 256; sv.early_warm -= 256; }   /* cuts too near the prompt end */
    }
}

static U buf[T_CTX], buf2[T_CTX];
int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s ENGRAM_LUT BLOB_DIR...\n", argv[0]); return 2; }
    FILE *f = fopen(argv[1], "rb");
    if (!f || fread(lut, sizeof lut, 1, f) != 1) { printf("no LUT\nEARLY_END_FAIL\n"); return 1; }
    fclose(f);
    mut = getenv("EE_MUTATE");
    const char *only_cf = getenv("EE_CF");
    setvbuf(stdout, NULL, _IOLBF, 0);
    const char *why = "";
    if (dsv41_engine_init(&e, EN_RANKS, 1024, 63, T_CTX, (const char *const *)argv + 2, 1, &why)) { printf("engine init: %s\nEARLY_END_FAIL\n", why); return 1; }
    rot = malloc((size_t)T_CTX * 64 * sizeof(float)); rot_yarn = malloc((size_t)T_CTX * 64 * sizeof(float));
    dsv41_rope_table(rot, T_CTX, 0); dsv41_rope_table(rot_yarn, T_CTX, 1);
    uint8_t *dummy = aligned_alloc(4096, 1 << 20);
    memset(dummy, 0, 1 << 20);
    fill(dummy);
    for (int r = 0; r < e.n_rank; ++r) { x.in[r].words = 1u << 28; x.in[r].candidate_count = 1u << 28; }   /* sized for 1024 rows */
    if (dsv41_engram_init_spec(1, 2, spec) || dsv41_engram_init_spec(14, 2, spec + 1)) return 1;
    tcfg = (Dsv41TextConfig){lut, spec, rot, T_CTX, 0, 0};
    shp[0] = calloc(MAXSHP, sizeof(Shape)); shp[1] = calloc(MAXSHP, sizeof(Shape));

    /* 0. the numbers */
    const U W = dsv41_early_end_warm(), D = dsv41_early_end_dist(KEEP);
    CHECK(dsv41_early_end_layer() == STOP && W == 127 * 18 && D == KEEP + 128 + W, "layer %u, warm %u, distance %u", dsv41_early_end_layer(), W, D);
    printf("stop after layer %u, all layers right %u tokens after the last cut, distance %u (keep %u)\n", dsv41_early_end_layer(), W, D, KEEP);
    {   /* refusals */
        dsv41_serve_big(1024); dsv41_serve_early_end(8);
        CHECK(dsv41_serve_init2(&sv, &e, &x, &tcfg, T_SLOTS, T_MPR, T_POOL, T_POOL, &tfull[0][0], &tswa[0][0], 129200, &why) < 0, "keep below one page accepted");
        memset(&sv, 0, sizeof sv);
    }

    /* 0b. several prompts in one cut step. The scheduler gives the first prompt all rows that are left, so its steps with
     * several prompts always hold a prompt end; the step itself is built here for 2, 4 and 16 prompts */
    for (U n = 2; n <= 16; n = n * n > 16 ? 17 : n * n) for (U cut = 0; cut < 2; ++cut) {
        static Dsv41TextState st[16]; static U pg[16][16], tk[64];
        Dsv41TextRun r[16];
        Dsv41TextConfig c = tcfg; c.swa_pages = T_POOL; c.slots = 64;
        fresh(tk, 64);
        for (U j = 0; j < n; ++j) {
            dsv41_text_init(&st[j], 500 + j, 4 * j);
            for (U k = 0; k < 16; ++k) pg[j][k] = 16 * j + k;
            r[j] = (Dsv41TextRun){&st[j], tk, 64 - j, 0, pg[j], 0, 4, pg[j], pg[j], 4};
        }
        CHECK(!dsv41_text_prepare_mixed(&c, r, n, 0, sv.parity, &x.t), "prepare %u prompts", n);
        x.t.no_logits = 1; x.t.early_end = cut;
        fake_n = 0;
        CHECK(!dsv41_engine_text_step(&e, &x, &why), "%u prompts, cut %u: %s", n, cut, why);
        keep_shape(&e, &x.t);
        x.stepped = 0; fake_n = 0;
    }

    for (U v = 0; v < 12; ++v) {
        const U big = v & 1 ? 256 : 1024, cf = v >> 1 & 1, on = v >> 2 == 1 ? 0 : KEEP;
        if (only_cf && (cf != (U)(only_cf[0] - '0') || !on)) continue;   /* EE_CF=0|1: only this setting, only with the early end */
        short_first = v >> 2 == 2 ? 1000 : 0;
        const uint64_t c0 = cut_steps;
        /* 1. branches off a long prompt, seen from the last cut end */
        const U E = 6000, C = (E - D) / big * big, fr = (C + W + 15) / 16 * 16;
        const struct { const char *name; U at; } br[] = {{"cut end", C}, {"cut end + 256", C + 256}, {"cut end + 1024", C + 1024}, {"frontier", fr},
            {"frontier + 1 page", fr + 16}, {"frontier + 7 pages", fr + 112}, {"frontier + 8 pages", fr + 128}, {"prompt end - 64", E - 64},
            {"prompt end - 33", E - 33}, {"middle of the cut range", C / 2 + 5}};
        printf("rows %u, %s, %s: cut end %u, frontier %u;", big, cf ? "all window pages offered" : "only at chunk ends", on ? short_first ? "early end, short prompts first, mixed fusion" : "early end" : "off", C, fr);
        for (U b = 0; b < sizeof br / sizeof *br; ++b) {
            server(big, on, cf, T_POOL);
            fresh(buf, E);
            const U a = submit(buf, E, 40);
            drain(); verdict(a);
            memcpy(buf2, buf, 4 * br[b].at);
            fresh(buf2 + br[b].at, 3000);
            const U q = submit(buf2, br[b].at + 3000, 30);
            drain(); verdict(q);
            const U full = br[b].at / 16;
            printf(" %s: %u of %u", br[b].name, rq[q].hit, full);
            if (on && br[b].at < fr + 128) CHECK(!rq[q].hit, "branch at %s resumed on %u pages", br[b].name, rq[q].hit);
            if (cf && br[b].at > E - 3900 && (!on || br[b].at >= fr + 128))   /* the trim keeps 4,096 tokens */
                CHECK(rq[q].hit == full, "branch at %s: %u of %u pages", br[b].name, rq[q].hit, full);
            /* and once more: the second request has filled in the pages that the first did not offer */
            memcpy(buf + br[b].at, buf2 + br[b].at, 4 * 1500);
            fresh(buf + br[b].at + 1500, 900);
            const U q2 = submit(buf, br[b].at + 2400, 20);
            drain(); verdict(q2);
        }
        printf("\n");
        CHECK(on ? cut_steps > c0 : cut_steps == c0, "%llu cut steps", (unsigned long long)(cut_steps - c0));

        /* 2. next turns: prompt + reply + new text, the resume point is the old prompt end */
        server(big, on, cf, T_POOL);
        U len = 5000; fresh(buf, len);
        for (U turn = 0; turn < 5; ++turn) {
            const U q = submit(buf, len, 37); drain(); verdict(q);
            if (turn) CHECK(rq[q].hit * 16 + KEEP + 16 >= len - 500, "turn %u resumed at %u of %u", turn, rq[q].hit * 16, len - 500);
            for (U i = 0; i < 500; ++i) buf[len + i] = rnd(129000);   /* the reply is sent back differently */
            len += 500;
        }

        /* 3. cancel after cut steps, then the same prompt again; preemption during prefill and during decode */
        for (U k = 1; k <= 7; ++k) {
            server(big, on, cf, T_POOL);
            fresh(buf, E);
            U a = submit(buf, E, 25);
            for (U i = 0; i < k; ++i) step();
            cancel(a);
            a = submit(buf, E, 25); drain(); verdict(a);
            fresh(buf, E);
            a = submit(buf, E, 25);
            for (U i = 0; i < k; ++i) step();
            const U was = sv.reqs[rq[a].slot].prefill_done;
            if (sv.reqs[rq[a].slot].state == SV_PREFILLING || sv.reqs[rq[a].slot].state == SV_DECODING)
                CHECK(sched_preempt_req(sv.sched, (U)rq[a].slot) >= 0, "preempt at %u", was);
            CHECK(!sv.reqs[rq[a].slot].swa_frontier, "the frontier outlives the preemption");
            drain(); verdict(a);
        }

        /* 4. two and four requests with one prefix at the same time; the longer one reads what the shorter wrote */
        for (U k = 0; k < 6; ++k) {
            server(big, on, cf, T_POOL);
            fresh(buf, 9000);
            const U a = submit(buf, 3000 + 400 * k, 30);
            for (U i = 0; i < k; ++i) step();
            const U b = submit(buf, 6500, 30);
            for (U i = 0; i < k; ++i) step();
            memcpy(buf2, buf, sizeof buf2); fresh(buf2 + 5000, 2000);
            const U c = submit(buf2, 7000, 30), d = submit(buf, 6500, 12);
            drain(); verdict(a); verdict(b); verdict(c); verdict(d);
        }

        /* 5. prompts around the distance: no cut below distance + 1 row, a cut from there on */
        for (U k = 0; k < 24; ++k) {
            server(big, on, cf, T_POOL);
            const U L = k < 6 ? 1 + k * 413 : k < 12 ? D - 5 + k - 6 : D + big - 6 + k - 12;
            const uint64_t c1 = cut_steps;
            fresh(buf, L);
            const U a = submit(buf, L, 20); drain(); verdict(a);
            if (L < D + 1) CHECK(cut_steps == c1, "prompt of %u tokens was cut", L);
            if (on && L >= D + big) CHECK(cut_steps > c1, "prompt of %u tokens was not cut", L);
            if (L < D + big) CHECK(cut_steps == c1, "prompt of %u tokens was cut", L);
        }

        /* 5b. a long prompt between short ones: its frontier only grows until it ends, and holds for the cache */
        for (U k = 0; on && k < 6; ++k) {
            server(big, on, cf, T_POOL);
            static U s1[900]; U last = 0, pre = 0, seen = 0;
            fresh(buf, 7000);
            const U a = submit(buf, 7000, 30), sl = (U)rq[a].slot, first = nrq;
            for (U i = 0; !rq[a].done && i < 4000; ++i) {
                if (i % (k + 1) == 0 && i < 40 && open_n < T_SLOTS - 2) { const U n = 100 + rnd(800); fresh(s1, n); submit(s1, n, 1 + rnd(12)); }
                const U pd = sv.reqs[sl].prefill_done;
                if (step() < 0) break;
                if (rq[a].done) break;
                if (!last) pre = pd;   /* start of the first cut chunk: the pages before it are complete */
                CHECK(sv.reqs[sl].swa_frontier >= last, "the frontier went from %u to %u", last, sv.reqs[sl].swa_frontier);
                last = sv.reqs[sl].swa_frontier; seen += sv.reqs[sl]._pad[0] != 0;
            }
            drain(); verdict(a);
            for (U q = first; q < nrq; ++q) verdict(q);
            /* short prompts in every step: no step is cut (stage A cuts whole steps only) */
            if (!last) { uncut_long++; continue; }
            cut_long++;
            missed += seen;
            const U at[] = {last * 16 - 16, last * 16, last * 16 + 16, last * 16 + 112, last * 16 + 128};
            for (U b = 0; b < 5; ++b) {
                memcpy(buf2, buf, 4 * at[b]); fresh(buf2 + at[b], 1200);
                const U q = submit(buf2, at[b] + 1200, 10); drain(); verdict(q);
                if (b < 4) CHECK(rq[q].hit * 16 <= pre, "branch %u at %u, frontier %u: resumed on %u pages", b, at[b], last * 16, rq[q].hit);
                else if (cf) CHECK(rq[q].hit * 16 == at[b], "branch at %u: resumed at %u", at[b], rq[q].hit * 16);
            }
        }

        /* 6. random mix, small window pool: eviction and new insertion, pressure, cancel, preemption */
        for (U seed = 0; seed < 6; ++seed) {
            evict_n = seed & 2 ? 200 : 0;
            server(big, on, cf, seed & 1 ? 700 : T_POOL);
            evict_n = 0;
            static U base[4][T_CTX];
            for (U i = 0; i < 4; ++i) fresh(base[i], T_CTX);
            const U first = nrq;
            for (U i = 0; i < 260; ++i) {
                if (open_n < 1 + rnd(4)) {
                    U *b = base[rnd(4)];
                    const U L = 200 + rnd(6800), cutat = rnd(3) ? L - rnd(L < 2500 ? L : 2500) : L;
                    memcpy(buf, b, 4 * cutat); fresh(buf + cutat, L - cutat);
                    if (rnd(4) == 0) memcpy(b, buf, 4 * L);
                    submit(buf, L, 1 + rnd(40));
                }
                if (step() < 0) break;
                if (rnd(12) == 0) for (U q = first + rnd(nrq - first); q < nrq; ++q) if (!rq[q].done && !rq[q].cancelled) { cancel(q); break; }
                if (rnd(8) == 0) for (U q = first; q < nrq; ++q) {
                    const U sl = (U)rq[q].slot;
                    if (!rq[q].done && !rq[q].cancelled && (sv.reqs[sl].state == SV_PREFILLING || sv.reqs[sl].state == SV_DECODING)) { sched_preempt_req(sv.sched, sl); break; }
                }
            }
            drain();
            { U a, b; uint64_t k, m; dsv41_serve_evict_stats(&a, &b, &k, &m); evict_runs += k; }
            for (U q = first; q < nrq; ++q) { verdict(q); free(rq[q].p); }
            nrq = first;
        }
        printf("  last run: %llu steps with decode and prompt rows, largest decode step %u rows; %llu requests hit the cache, %llu cut steps, failed so far %d\n",
               (unsigned long long)sv.mixed_steps, sv.max_verify_rows, (unsigned long long)sv.radix_resumes, (unsigned long long)(cut_steps - c0), fails);
        for (U q = 0; q < nrq; ++q) free(rq[q].p);
        nrq = 0;
    }

    /* 7. launch lists: a cut step is the first part of the full mid-prefill step of the same shape */
    U cmp = 0, multi = 0;
    for (U i = 0; i < nshp[1]; ++i) for (U j = 0; j < nshp[0]; ++j) {
        const Shape *c = &shp[1][i], *a = &shp[0][j];
        if (c->M != a->M || c->batch != a->batch || (c->batch == 1 && c->pos != a->pos)) continue;
        int gone[K_COUNT] = {0};
        /* the number of index scoring / selection launches depends on the context length: with several runs of
         * other lengths only the rest is compared */
#define LEN_DEP(k) (c->batch > 1 && ((k) == K_INDEX_IQW || (k) == K_INDEX_H32 || (k) == K_SELECT || (k) == K_SELECT1))
        U same = c->n < a->n && c->nq == c->n && a->nq == a->n;
        for (U k = 0, m = 0; same; ++k, ++m) {
            while (k < c->n && LEN_DEP(c->l[k].kernel)) ++k;
            while (m < a->n && LEN_DEP(a->l[m].kernel)) ++m;
            if (k >= c->n) break;
            const Dsv41Launch *p = &c->l[k], *q = &a->l[m];
            same = m < a->n && p->kernel == q->kernel && p->layer == q->layer && p->M == q->M && p->block == q->block && p->cluster == q->cluster &&
                   p->lamport_slot == q->lamport_slot && p->round == q->round && p->grid_wgs == q->grid_wgs && c->grid[k] == a->grid[m] &&
                   c->q[k].desc == a->q[m].desc && c->q[k].sys == a->q[m].sys && c->q[k].block_x == a->q[m].block_x && c->q[k].grid_x == a->q[m].grid_x;
            if (!same) printf("  launch %u / %u: %s layer %u grid %u, %s layer %u grid %u, barrier %d %d\n", k, m, dsv41_kernels[p->kernel].blob, p->layer, c->grid[k],
                              dsv41_kernels[q->kernel].blob, q->layer, a->grid[m], c->q[k].sys, a->q[m].sys);
        }
        CHECK(same, "launch list of a cut step, M %u, %u runs: not the first part of the full step", c->M, c->batch);
        for (U k = c->n; k < a->n; ++k) { gone[a->l[k].kernel]++; CHECK(a->l[k].layer >= STOP, "launch of layer %u gone", a->l[k].layer); }
        const Dsv41Launch *z = &c->l[c->n - 1];
        CHECK(z->layer == STOP && (z->kernel == K_DUAL_QKV || z->kernel == K_WQB_IN), "last launch: kernel %u of layer %u", z->kernel, z->layer);
        multi += c->batch > 1;
        if (!cmp++) {
            printf("M %u, %u runs: %u launches (%u packets) instead of %u (%u); gone:", c->M, c->batch, c->n, c->nq, a->n, a->nq);
            for (U k = 0; k < K_COUNT; ++k) if (gone[k]) printf(" %s %d", dsv41_kernels[k].blob, gone[k]);
            U nob = 0; for (U k = 0; k < c->nq; ++k) nob += c->q[k].sys >= 2;
            printf("\n  packets without a full barrier in the cut step: %u, all of them the same as in the full step\n", nob);
        }
    }
    CHECK(cmp, "no shape seen both cut and full");
    printf("launch lists compared: %u pairs, %u of them with several prompts in the step\n", cmp, multi);
    CHECK(multi, "no step with several prompts seen both cut and full");
    CHECK(!bad_logits && !bad_draft && !bad_full && !bad_node && !bad_cut, "reads of KV that is not right: %llu logits rows, %llu drafts, %llu long-context pages, %llu published pages; %llu illegal cuts",
          (unsigned long long)bad_logits, (unsigned long long)bad_draft, (unsigned long long)bad_full, (unsigned long long)bad_node, (unsigned long long)bad_cut);
    CHECK(evict_runs > 20, "only %llu batch evictions", (unsigned long long)evict_runs);
    printf("%llu batch evictions in the random runs\n", (unsigned long long)evict_runs);
    printf("%llu prompt chunks ran inside decode steps\n", (unsigned long long)fused);
    printf("long prompts between short ones: %u with cut steps, %u without\n", cut_long, uncut_long);
    CHECK(missed > 20, "the miss counter of short-first was used in %u steps only", missed);
    CHECK(cut_long > 10, "only %u long prompts between short ones were cut", cut_long);
    CHECK(cut_steps > 100, "only %llu cut steps", (unsigned long long)cut_steps);
    printf("%llu cut steps, %llu of %llu rows; at most %u window pages in the prefix cache\n", (unsigned long long)cut_steps, (unsigned long long)cut_rows, (unsigned long long)rows_all, published);
    far_check(); CHECK(mut || far_total > 100, "only %llu full steps with a chunk that could be cut", (unsigned long long)far_total);
    printf("full steps with a chunk that could be cut: %llu, equal to the server's count\n", (unsigned long long)far_total);
    printf(fails ? "EARLY_END_FAIL (%d)\n" : "EARLY_END_OK\n", fails);
    return fails != 0;
}
