// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Dry server only (SV_DRY): a stand-in GPU for the one-launch step.
 *
 * It takes the packets of step1_gpu4 (target, copy kernel, draft on each of four queues), reads what the bridge wrote to
 * "device" memory, and follows the model of the dry server: token at position P = 7 P + 3 + 1009 f, f = the first prompt
 * token. Some drafts are wrong on purpose. Every KV row carries a value made from its token, position, layer and rank.
 * The engine's dry step writes and checks the same values in the pages, so a row that a hand-off, the copy kernel, a page
 * table or a pointer table gets wrong stops the server in the next step of either path.
 *
 *   DSV41_DRY_STEP1_FAULT=KIND:N   from one-launch step N on: timeout, stop, diverge, guard, dropcopy (copy kernel does nothing), tail (wrong compressor input), lasttail (only in the step before the length limit), nostamp (a group without exit stamp)
 *   DSV41_DRY_STEP1_DRAFT_US=N     the wait lasts N us longer than the target (early tokens: N < 1,000,000)
 *   DSV41_DRY_STEP1_MISS=R:L:KEY   the weight KEY of layer L is missing on rank R
 */
#ifdef SV_DRY
#include "step1_main.h"
#include "step1_synth_check.h"

#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "step1_pack.h"
#include "step1_mem.h"

typedef uint32_t U;
typedef struct { int sys; void *desc; uint32_t grid, block, lds; C1Args args; uint64_t wt;
#if STEP1_TP == 8
    void *karg;
#endif
} Pkt;
static struct {
    Step1MainArgs a;
    Step1Gpu4Ctx *g;
    Step1ServeBridge *b;
    Dsv41ServeWait wait;
    void *wait_ctx;
    Pkt q[4][12];
    U nq[4], kicks;
    int ran, ran_rc;      /* early tokens: the ranks ran at the doorbell */
    char fault[16];
    unsigned long fault_at;
    unsigned long long steps, rows_engine, checked_swa, checked_comp, checked_tail, hist[7], odd_in, wrap, both_sides;
    U top_page;
    uint64_t weight, pool;
    int has_dry_cls, has_dry_best;
    int dry_cls[4], dry_best[4];
} D;
static int k_kmd, k_kms, k_ip, k_is, k_kwd, k_kws, k_ckv, k_csc, k_btab, k_cplan;

__attribute__((format(printf, 1, 2))) static int bad(const char *f, ...) {
    va_list v;
    va_start(v, f);
    fprintf(stderr, "server: dry one-launch step: ");
    vfprintf(stderr, f, v);
    fputc('\n', stderr);
    va_end(v);
    return -1;
}
static uint64_t mix(U tok, U pos, U what, U rank) {
    uint64_t z = ((uint64_t)tok << 32 | pos) + (what * 8ull + rank + 1) * 0x9e3779b97f4a7c15ull;
    z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ull;
    z = (z ^ (z >> 27)) * 0x94d049bb133111ebull;
    return z ^ (z >> 31);
}
static void put(void *p, size_t n, uint64_t v) { for (size_t i = 0; i < n; i += 4) memcpy((uint8_t *)p + i, (uint8_t *)&v + (i & 4), 4); }
static int same(const void *p, size_t n, uint64_t v) {
    U x;
    for (size_t i = 0; i < n; i += 4) { memcpy(&x, (const uint8_t *)p + i, 4); if (memcmp(&x, (uint8_t *)&v + (i & 4), 4)) return 0; }
    return 1;
}
enum { SWA = 0, COMP = 64, TAIL = 80 };   /* first value of `what` per kind */
static const U ratio[4] = {2, 2, 2, 1}, owner[4] = {2, 8, 14, 20};

/* ---- kfd callbacks */
static void *al_dev(void *c, int gpu, size_t n) { uint64_t va; (void)c; void *p = D.a.mem->alloc_vram(D.a.mem->ctx, gpu, n, &va); return p; }
static void *al_host(void *c, size_t n) { uint64_t va; (void)c; return D.a.mem->alloc_host(D.a.mem->ctx, n, &va); }
static int enq(int sys, int gpu, void *desc, void *karg, uint32_t grid, uint32_t block, uint32_t lds) {
    if (gpu < 0 || gpu > 3 || D.nq[gpu] >= 12) return -1;
    Pkt *p = &D.q[gpu][D.nq[gpu]++];
    memset(p, 0, sizeof *p);
    p->sys = sys; p->desc = desc; p->grid = grid; p->block = block; p->lds = lds;
#if STEP1_TP == 8
    p->karg = karg;
#endif
    if (sys) memcpy(&p->wt, karg, 8); else memcpy(&p->args, karg, sizeof p->args);
    return 0;
}
static int enq_cl(void *c, int gpu, void *d, void *k, uint32_t g, uint32_t b, uint32_t l) { (void)c; return enq(0, gpu, d, k, g, b, l); }
static int enq_sy(void *c, int gpu, void *d, void *k, uint32_t g, uint32_t b, uint32_t l) { (void)c; return enq(1, gpu, d, k, g, b, l); }
static int run_all(void);
#if STEP1_TP == 8
#include "step1_tp8.h"
#define MORE (1u + (D.b->early_tokens != NULL) + step1_tp8_more_wt())                                                       /* the status copy behind the draft */
static void kick8(void);
static int sync8(void);
#else
#define MORE 0u
#endif
static void kick(void *c) {
#if STEP1_TP == 8
    (void)c; D.kicks++; kick8(); return;
#endif
    (void)c; D.kicks++; if (D.g && D.g->after_kick) { D.ran = 1; D.ran_rc = run_all(); } }
static int yes(void *c) { (void)c; return 1; }
static int no(void *c) { (void)c; return 0; }

/* ---- the same rows as the engine sees them: pages */
static int comp_row(int r, U slot, U pos, int o, uint8_t *p[4]) {
    const U page = D.a.sv->bt_full[(uint64_t)slot * D.a.max_pages_req + pos / 16], rpp = 16 / ratio[o];
    if (page >= D.a.pages) return bad("slot %u position %u: page %u", slot, pos, page);
    const uint64_t row = (uint64_t)page * rpp + pos % 16 / ratio[o];
    p[0] = D.a.km->comp_kv[r][o] + row * 256; p[1] = D.a.km->comp_sc[r][o] + row * 32;
    p[2] = D.a.km->idx_k[r][o] + row * 64;    p[3] = D.a.km->idx_ks[r][o] + row * 4;
    return 0;
}
static const size_t comp_n[4] = {256, 32, 64, 4};
static int check_comp(const char *who, U slot, U end) {   /* the last 16 positions and 16 others */
    const U *tok = D.a.sv->tok[slot];
    for (U i = 0; i < 32 && i < end; ++i) {
        const U pos = i < 16 ? end - 1 - i : (U)(mix(end, i, 0, 0) % end);
        for (int r = 0; r < 4; ++r) for (int o = 0; o < 4; ++o) {
            uint8_t *p[4];
            if ((pos + 1) % ratio[o]) continue;
            if (comp_row(r, slot, pos, o, p)) return -1;
            for (int k = 0; k < 4; ++k) if (!same(p[k], comp_n[k], mix(tok[pos], pos, COMP + 4 * o + k, r)))
                return bad("%s at %u: rank %d owner %u plane %d position %u has a wrong row", who, end, r, owner[o], k, pos);
            D.checked_comp++;
        }
    }
    return 0;
}

/* wait of the engine's dry step: check what it would read, let it run, write what it would write */
static int engine_wait(void *ctx, Dsv41Engine *e, Dsv41EngineText *x) {
    (void)ctx;
    const Dsv41TextBatch *t = &x->t;
    const Dsv41Serve *s = D.a.sv;
    for (U j = 0; j < t->batch; ++j) {
        const U slot = (U)(t->live[j] - s->st), p0 = t->before[j].position;
        const U *bt = s->bt_swa + (uint64_t)slot * D.a.max_pages_req, *tok = s->tok[slot];
        for (U pos = p0 > 127 ? p0 - 127 : 0; pos < p0; ++pos) for (int r = 0; r < 4; ++r) for (int L = 0; L < 43; ++L) {
            const uint64_t row = (uint64_t)bt[pos / 16] * 16 + pos % 16, v = mix(tok[pos], pos, SWA + L, r);
            if (!same(D.a.km->swa_kv[r][L] + row * 512, 512, v) || !same(D.a.km->swa_sc[r][L] + row * 16, 16, v))
                return bad("engine step, slot %u at %u: rank %d layer %d window position %u has a wrong row", slot, p0, r, L, pos);
            D.checked_swa++;
        }
        if (check_comp("engine step", slot, p0)) return -1;
        if (p0 & 1) for (int r = 0; r < 4; ++r) for (int o = 0; o < 3; ++o) {
            const uint64_t v = mix(tok[p0 - 1], p0 - 1, TAIL + o, r);
            if (!same(D.a.km->prev_v[r][o] + t->before[j].prior * 2048ull, 2048, v) || !same(D.a.km->prev_g[r][o] + t->before[j].prior * 2048ull, 2048, ~v))
                return bad("engine step, slot %u at %u: rank %d owner %u has a wrong compressor input", slot, p0, r, owner[o]);
            D.checked_tail++;
        }
    }
    if (D.wait(D.wait_ctx, e, x)) return -1;
    const U *dk = dsv41_engine_buf(e, 0, B_DKEEP);
    for (U j = 0; j < t->batch; ++j) {
        const Dsv41DraftRun *u = &t->wire.runs[j];
        const U slot = (U)(t->live[j] - s->st), p0 = t->before[j].position, keep = j < t->verifies ? dk[j] : u->width;
        const U *bt = s->bt_swa + (uint64_t)slot * D.a.max_pages_req;
        for (U k = 0; k < keep; ++k) for (int r = 0; r < 4; ++r) {
            const U pos = p0 + k, tk = t->tokens[u->first + k];
            const uint64_t row = (uint64_t)bt[pos / 16] * 16 + pos % 16;
            for (int L = 0; L < 43; ++L) { const uint64_t v = mix(tk, pos, SWA + L, r); put(D.a.km->swa_kv[r][L] + row * 512, 512, v); put(D.a.km->swa_sc[r][L] + row * 16, 16, v); }
            for (int o = 0; o < 4; ++o) {
                uint8_t *p[4];
                if ((pos + 1) % ratio[o]) continue;
                if (comp_row(r, slot, pos, o, p)) return -1;
                for (int q = 0; q < 4; ++q) put(p[q], comp_n[q], mix(tk, pos, COMP + 4 * o + q, r));
            }
        }
        D.rows_engine += keep;
        const U end = p0 + keep;
        if (end & 1) {
            U dst = t->live[j]->slot_base;
            if (dsv41_compression_accept(&x->out[0]->compression[0], j, keep, &dst)) return bad("no compressor slot");
            for (int r = 0; r < 4; ++r) for (int o = 0; o < 3; ++o) {
                const uint64_t v = mix(t->tokens[u->first + keep - 1], end - 1, TAIL + o, r);
                put(D.a.km->prev_v[r][o] + dst * 2048ull, 2048, v); put(D.a.km->prev_g[r][o] + dst * 2048ull, 2048, ~v);
            }
        }
    }
    return 0;
}

/* ---- one launch per rank */
#define DEV(T, va) ((T *)(uintptr_t)(va))
static int run_rank(int r, int fault) {
    const Step1BridgeRank *k = &D.b->rank[r];
    const Step1Gpu4Rank *g = &D.g->rk[r];
    const Pkt *p = D.q[r];
    int pi = 0;
    if (D.nq[r] == 4 + MORE) {
        if (!D.g->hi_kfd.initialized || !p[0].sys || p[0].desc != D.g->hi_kfd.rk[r].desc_va ||
            p[0].grid != STEP1_HI_WGS * STEP1_HI_THREADS || p[0].block != STEP1_HI_THREADS || p[0].lds ||
            p[0].wt != k->hi_desc_va)
            return bad("rank %d: handoff-in copy packet", r);
        Step1HiDesc hd = *DEV(Step1HiDesc, p[0].wt);
        if (step1_hi_copy_cpu_exec(&hd)) return bad("rank %d: handoff-in copy kernel", r);
        pi = 1;
    } else if (D.nq[r] != 3 + MORE) {
        return bad("rank %d: %u packets, want [hi_copy,] target, copy, draft", r, D.nq[r]);
    }
    const Pkt *tp = p + pi;
#if STEP1_TP == 8
    Pkt trio[3];
    unsigned extra = step1_tp8_more_wt();
    for (unsigned j = 0; j < extra; ++j)
        if (memcmp(&tp[1], &tp[2+j], sizeof *tp)) return bad("rank %d: repeated WT packet differs", r);
    if (D.b->early_tokens || extra) {
        trio[0] = tp[0]; trio[1] = tp[1]; trio[2] = tp[2 + extra + (D.b->early_tokens != NULL)];
        tp = trio;
    }
#endif
    const int32_t want_rot = (D.b->rot_mode == STEP1_ROT_PROBE && !D.b->rot_locked[r])
                             ? (int32_t)(D.b->rot_probe_step & 3)
                             : D.b->rot[r];
    const uint32_t bk_idx = (k->has_bank1 && tp[0].args.fp == k->bank[1].fp_va) ? 1u : 0u;
    const Step1BankVAs *bk = &k->bank[bk_idx];
    for (int i = 0; i < 3; i += 2) {
        const C1Args *a = &tp[i].args;
        if (tp[i].sys || tp[i].desc != g->obj[i / 2].desc_va || tp[i].grid != C1_GROUPS * C1_THREADS || tp[i].block != (C1_THREADS | C1_CLUSTER << 16) || tp[i].lds != C1_LDS)
            return bad("rank %d packet %d: wrong object or shape", r, i);
#if STEP1_TP == 8
        for (int q = 0; q < 4; ++q) if (a->recv[q] != k->recv_low[q]) return bad("rank %d: receive buffer %d", r, q);
#else
        for (int q = 0; q < 4; ++q) if (a->recv[q] != D.b->rank[q].recv_va) return bad("rank %d: receive buffer %d", r, q);
#endif
        if (a->lo || a->hi != 40 || a->rot != want_rot || a->fp != bk->fp_va || a->tp != bk->tp_va || a->cnt != bk->cnt_va || !(a->scale > .0441f && a->scale < .0442f)) return bad("rank %d: arguments (rot=%d want=%d)", r, a->rot, want_rot);
    }
    if (!tp[1].sys || tp[1].desc != D.g->wt_kfd.rk[r].desc_va || tp[1].grid != 46 * 64 || tp[1].block != 64 || tp[1].lds || tp[1].wt != bk->wt_desc_va) return bad("rank %d: copy packet", r);

    /* everything below comes from device memory; the server's own token list is only the truth to compare with */
    const Step1RingOwner *ow = &D.b->owner[0];
    const Dsv41Serve *s = D.a.sv;
    const U slot = ow->sched_slot, *tok = s->tok[slot], *tids = DEV(U, bk->tids_va), *dids = DEV(U, bk->dids_va), *btab = DEV(U, k->btab_va);
    const int64_t *rpos = DEV(int64_t, bk->rpos_va);
    const int32_t *kvw = DEV(int32_t, bk->kvw_va), *kmeta = DEV(int32_t, bk->kmeta_va);
    const U pos0 = (U)rpos[0], out = DEV(U, bk->sparam_va)[C1_OUT_SLOT_ROW * 8 + STEP1_BR_OUT_SLOT_WORD];
    const C1Fp *fp = DEV(C1Fp, bk->fp_va);
    if (!ow->valid || pos0 != s->st[slot].position || tids[0] != tok[pos0] || out > 1) return bad("rank %d: request inputs (position %u, token %u)", r, pos0, tids[0]);
    for (int i = 0; i < 6; ++i) {
        if (rpos[i] != pos0 + i || kvw[i] != (int32_t)((pos0 + i) % 133) || (i && dids[i - 1] != tids[i])) return bad("rank %d: row %d", r, i);
        const U first = pos0 + i > 127 ? pos0 + i - 127 : 0;
        if ((U)kmeta[4 * i] != first || (U)kmeta[4 * i + 1] != pos0 + i + 1 - first) return bad("rank %d: window of row %d", r, i);
        for (int f = 0; f < 32; ++f) if (DEV(float, bk->ctx_rcos_va)[32 * i + f] != D.a.rot_plain[64ull * (pos0 + i) + 2 * f] || DEV(float, bk->ctx_rsin_va)[32 * i + f] != D.a.rot_plain[64ull * (pos0 + i) + 2 * f + 1])
            return bad("rank %d: draft rotation of row %d", r, i);
    }
    for (U i = 0; i < (pos0 + 6 + 15) / 16; ++i) if (btab[i] != s->bt_full[(uint64_t)slot * D.a.max_pages_req + i]) return bad("rank %d: page table entry %u", r, i);
    for (U pos = pos0 > 127 ? pos0 - 127 : 0; pos < pos0; ++pos) for (int L = 0; L < 43; ++L) {
        const uint64_t v = mix(tok[pos], pos, SWA + L, r);
        if (!same(DEV(uint8_t, fp->layer[L][k_kwd]) + pos % 133 * 512, 512, v) || !same(DEV(uint8_t, fp->layer[L][k_kws]) + pos % 133 * 16, 16, v))
            return bad("rank %d at %u: ring of layer %d position %u has a wrong row", r, pos0, L, pos);
        D.checked_swa++;
    }
    if (pos0 & 1) for (int o = 0; o < 3; ++o) {
        const uint64_t v = mix(tok[pos0 - 1], pos0 - 1, TAIL + o, r);
        if (!same(DEV(uint8_t, fp->layer[owner[o]][k_ckv]) + (pos0 - 1) % 7 * 2048, 2048, v) || !same(DEV(uint8_t, fp->layer[owner[o]][k_csc]) + (pos0 - 1) % 7 * 2048, 2048, ~v))
            return bad("rank %d at %u: owner %u has a wrong compressor input", r, pos0, owner[o]);
        D.checked_tail++;
    }
    if (r == 0) {   /* page numbers: pages below and above 65,536 in one request */
        U lo = 0, hi = 0;
        for (U i = 0; i < pos0 / 16; ++i) { if (btab[i] < 65536) lo++; else hi++; if (btab[i] > D.top_page) D.top_page = btab[i]; }
        D.both_sides += lo && hi;
    }
    if (r == 0) { D.odd_in += pos0 & 1; D.wrap += pos0 % 133 > 127; if (check_comp("one-launch step", slot, pos0)) return -1; }

    /* target */
#define TOK(P) ((U)((7ull * (P) + 1009ull * tok[0] + 3) % SV_VOCAB))
    int acc = sim_dry_count(DEV(U, bk->sparam_va), s->synthetic_al);
    if (acc == -2) return bad("rank %d: wrong synthetic metadata", r);
    if (acc == -1) {
        acc = 0;
        while (acc < 5 && tids[acc + 1] == TOK(pos0 + acc + 1)) ++acc;
    } else if ((U)acc + 1 != dsv41_synthetic_len(s->synthetic_al, s->synthetic_seed, ow->req_id, pos0, 6))
        return bad("rank %d: synthetic length differs from engine", r);
    for (U i = 0; i < 6; ++i) {   /* all six rows, also the ones that are not kept */
        const U pos = pos0 + i;
        for (int L = 0; L < 43; ++L) { const uint64_t v = mix(tids[i], pos, SWA + L, r); put(DEV(uint8_t, fp->layer[L][k_kwd]) + kvw[i] * 512ull, 512, v); put(DEV(uint8_t, fp->layer[L][k_kws]) + kvw[i] * 16ull, 16, v); }
        for (int o = 0; o < 3; ++o) { const uint64_t v = mix(tids[i], pos, TAIL + o, r); put(DEV(uint8_t, fp->layer[owner[o]][k_ckv]) + pos % 7 * 2048, 2048, v); put(DEV(uint8_t, fp->layer[owner[o]][k_csc]) + pos % 7 * 2048, 2048, ~v); }
    }
    for (int o = 0; o < 4; ++o) {   /* compressed rows by the step's plan, through the tables of the owner's layer */
        const int32_t *plan = DEV(int32_t, fp->layer[owner[o]][k_cplan]);
        const int pl[4] = {k_kmd, k_kms, k_ip, k_is};
        const U rpp = 16 / ratio[o];
        for (int i = 0; i < 6 && plan[4 * i] >= 0; ++i) {
            const U pos = (U)plan[4 * i + 2], row = DEV(U, fp->layer[owner[o]][k_btab])[pos / 16] * rpp + pos % 16 / ratio[o];
            if (pos != pos0 + plan[4 * i] || (pos + 1) % ratio[o]) return bad("rank %d owner %u: plan row %d", r, owner[o], i);
            for (int q = 0; q < 4; ++q) put(DEV(uint8_t, fp->layer[owner[o]][pl[q]]) + (uint64_t)row * comp_n[q], comp_n[q], mix(tids[plan[4 * i]], pos, COMP + 4 * o + q, r));
        }
    }
    C1Outputs *dev = DEV(C1Outputs, k->outsl_va);
    for (int i = 0; i < 6; ++i) dev->out[out][0][i] = i < acc ? (int32_t)tids[i + 1] : i == acc ? (int32_t)TOK(pos0 + acc + 1) : -1;
    dev->verdict[out][0][0] = acc; dev->verdict[out][1][0] = 5 - acc; dev->verdict[out][2][0] = acc;
    *k->outh = *dev;
    /* copy kernel */
    if (fault != 5) {
        Step1WtDesc d = *DEV(Step1WtDesc, tp[1].wt);
#if STEP1_TP == 8
        for (unsigned j = 0; j < extra; ++j)
            if (step1_wt_copy_cpu_exec(&d)) return bad("rank %d: extra copy kernel", r);
#endif
        if (step1_wt_copy_cpu_exec(&d)) return bad("rank %d: copy kernel", r);
        if ((fault == 6 || (fault == 7 && pos0 + acc + 12 > D.b->max_pos)) && ((pos0 + acc + 1) & 1)) for (int o = 0; o < 3; ++o) {   /* page and ring: a hand-off repairs the page from the ring */
            memset(D.a.km->prev_v[r][o] + d.dst_prior_slot * 2048ull, 0, 4);
            memset(DEV(uint8_t, fp->layer[owner[o]][k_ckv]) + (pos0 + acc) % 7 * 2048, 0, 4);
        }
    }
    /* draft: about one prediction in four is wrong */
    for (U i = 0; i < 5; ++i) { const U pos = pos0 + acc + 2 + i; DEV(int32_t, k->mids_va)[i] = (int32_t)((TOK(pos) + (mix(pos, tok[0], 1, 0) % 4 == 0)) % SV_VOCAB); }
#undef TOK
    DEV(int32_t, k->tpep_va)[0] += 2;
    const int32_t run_rot = tp[0].args.rot;
    const uint32_t span_ticks = D.has_dry_best
                                ? (run_rot == D.dry_best[r] ? 150000u : 200000u + 5000u * (uint32_t)(run_rot & 3))
                                : 199000u;
    for (U i = 0; i < C1_GROUPS; ++i) {
        U lt = 1000u + i;
        if (D.has_dry_cls) {
            const int g8 = (int)((i / 16u) & 7u);
            lt = 1000u + ((((g8 - D.dry_cls[r]) & 7) < 4) ? 200u : 0u);
        }
        DEV(U, k->recv_va + C1_STOP_OFF + STEP1_BR_LITE_PAD)[i] = lt;
        DEV(int64_t, bk->tcom_va + STEP1_BR_TCOM_EXIT_OFF)[i] = (1ll << 32) + 1000ll + (int64_t)span_ticks + (int64_t)i;
    }
    if (r == 0) D.hist[acc + 1]++;
    if (fault == 8 && r == 3) DEV(int64_t, bk->tcom_va + STEP1_BR_TCOM_EXIT_OFF)[77] = 0;
    if (fault == 2 && r == 1) *DEV(int32_t, k->recv_va + C1_STOP_OFF) = 1;
    if (fault == 3 && r == 2) k->outh->out[out][0][0] ^= 1;
    if (fault == 4 && r == 3) DEV(uint8_t, k->mids_va)[4096] = 0;   /* behind a buffer of one page */
    if (fault == 9 && r == 1) *DEV(uint8_t, D.weight + 20575) = 0;                       /* 15 KB behind the 5,120 bytes of a weight */
    if (fault == 10 && r == 2) *DEV(uint8_t, D.pool) = 0;                                  /* the first byte behind a pool */
    if (fault == 11 && r == 0) *DEV(uint8_t, k->mids_va + 4096 + 4096 + 60000) = 0;        /* behind the guard of a step buffer */
    return 0;
}
static int run_all(void) {
    static const char *const kind[] = {"", "timeout", "stop", "diverge", "guard", "dropcopy", "tail", "lasttail", "nostamp", "weighttail", "pooltail", "bufside"};
    int f = 0;
    D.steps++;
    if (D.fault_at && D.steps >= D.fault_at) for (int i = 1; i < 12; ++i) if (!strcmp(D.fault, kind[i])) f = i;
    if (f == 1) { const struct timespec w = {0, 100000000}; nanosleep(&w, NULL); return -1; }
    int rc = 0;
    for (int r = 0; r < 4 && !rc; ++r) rc = run_rank(r, f);
    memset(D.nq, 0, sizeof D.nq);
    return rc;
}
#if STEP1_TP == 8
/* ---- 8 ranks: a thread plays this tray's four GPUs, from the doorbells to the last packet. Start gate, exchanges with all
 * eight receive buffers and STOP words as the kernels do them; the poll limit is short.
 *   DSV41_DRY_TP8_POLL_MS=N          limit of a poll, default 3000
 *   DSV41_DRY_TP8_DIE=T:WHERE:N      the process of tray T is killed in step N: before (its doorbells), during, after
 *   DSV41_DRY_TP8_HANG=T:N:S         tray T's main thread is stuck for S seconds behind the wait of step N */
#include <pthread.h>
#include <signal.h>
#include <unistd.h>
#include "dsv41_seg_copy.h"
void dsv41_seg_copy_cpu(const Dsv41SegCopyArgs *a);
static pthread_t gpu_th;
static int gpu_on, gpu_rc;
static int at_step(const char *env, const char *where) {
    const char *v = getenv(env);
    int t = -1, n = -1;
    char w[16] = "";
    return v && sscanf(v, "%d:%15[a-z]:%d", &t, w, &n) == 3 && t == step1_tp8_tray() && !strcmp(w, where) && (unsigned long long)n == D.steps;
}
static uint64_t ms_now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (uint64_t)t.tv_sec * 1000 + (uint64_t)t.tv_nsec / 1000000; }
static U *word(uint64_t va) { return (U *)(uintptr_t)va; }
static uint64_t recv_of(int r, int p) { return DEV(C1Fp, D.b->rank[r].fp_va)->attn[34 + p]; }   /* as the kernels find them */
static void stop_all(int r) { for (int p = 0; p < 8; ++p) { U z = 0; __atomic_compare_exchange_n(word(recv_of(r, p) + C1_STOP_OFF), &z, 0x40000000u + (U)r, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); } }
/* waits until n words at `va`, 64 bytes apart, are `want`. 0 = there, 1 = stopped */
static int wait_words(int r, uint64_t va, int n, U want, int gate) {
    const char *l = getenv("DSV41_DRY_TP8_POLL_MS");
    const uint64_t own = recv_of(r, step1_tp8_tray() * 4 + r), end = ms_now() + (l ? strtoull(l, NULL, 10) : 3000);
    for (;;) {
        int k = 0;
        while (k < n && __atomic_load_n(word(va + 64ull * (U)k), __ATOMIC_ACQUIRE) == want) ++k;
        if (k == n) return 0;
        const U host = gate ? __atomic_load_n((U *)(void *)((uint8_t *)D.b->rank[r].outh + C1_OUTH_HOST_STOP_OFF), __ATOMIC_ACQUIRE) : 0;
        if (host) __atomic_store_n(word(own + C1_STOP_OFF), host, __ATOMIC_RELEASE);
        if (__atomic_load_n(word(own + C1_STOP_OFF), __ATOMIC_ACQUIRE)) return 1;
        if (ms_now() > end) { stop_all(r); return 1; }
        usleep(20);
    }
}
static int gate8(int r) {
    const int me = step1_tp8_tray() * 4 + r;
    const U e = (U)DEV(int32_t, D.b->rank[r].tpep_va)[0];
    if (me) return wait_words(r, recv_of(r, me) + C1_GATE_GO_OFF, 1, c1_gate_tag(e), 1);
    /* the arm word: the tag in its upper half, the step in its lower */
    uint8_t *a = (uint8_t *)D.b->rank[0].outh + C1_OUTH_GATE_ARM_OFF;
    if (wait_words(0, (uint64_t)(uintptr_t)a + 4, 1, c1_gate_tag(e), 1)) return 1;
    if (__atomic_load_n((uint64_t *)(void *)a, __ATOMIC_ACQUIRE) != c1_gate_word(e)) { bad("the arm word is of another step"); return 1; }
    for (int p = 0; p < 8; ++p) __atomic_store_n(word(recv_of(0, p) + C1_GATE_GO_OFF), c1_gate_tag(e), __ATOMIC_RELEASE);
    return 0;
}
static void say(int r, U e, U part) { for (int p = 0; p < 8; ++p) __atomic_store_n(word(recv_of(r, p) + (e / 2 & 1) * (uint64_t)C1_HALF_BYTES + part * 4096 + 64u * (U)(step1_tp8_tray() * 4 + r)), e, __ATOMIC_RELEASE); }
static int hear(int r, U e, U part) { return wait_words(r, recv_of(r, step1_tp8_tray() * 4 + r) + (e / 2 & 1) * (uint64_t)C1_HALF_BYTES + part * 4096, 8, e, 0); }
static void *gpu8(void *arg) {
    static const char *const kind[] = {"", "timeout", "stop", "diverge", "guard", "dropcopy", "tail", "lasttail", "nostamp", "weighttail", "pooltail", "bufside"};
    int f = 0, stopped[4] = {0};
    (void)arg;
    gpu_rc = 0;
    if (D.nq[0] == 1) {   /* links test: copies only */
        for (int r = 0; r < 4; ++r) { if (D.q[r][0].desc != D.a.e->rb_code[r]) gpu_rc = bad("rank %d: copy packet", r); else dsv41_seg_copy_cpu(D.q[r][0].karg); }
        memset(D.nq, 0, sizeof D.nq);
        return NULL;
    }
    if (D.fault_at && D.steps >= D.fault_at) for (int i = 1; i < 12; ++i) if (!strcmp(D.fault, kind[i])) f = i;
    if (f == 1) { gpu_rc = -1; return NULL; }
    U e[4];
    for (int r = 0; r < 4; ++r) { e[r] = (U)DEV(int32_t, D.b->rank[r].tpep_va)[0]; stopped[r] = gate8(r); }
    if (at_step("DSV41_DRY_TP8_DIE", "during")) kill(getpid(), SIGKILL);
    for (int r = 0; r < 4; ++r) if (!stopped[r]) say(r, e[r], 0);
    for (int r = 0; r < 4; ++r) if (!stopped[r]) stopped[r] = hear(r, e[r], 0);
    for (int r = 0; r < 4 && !gpu_rc; ++r) if (!stopped[r]) {
        const Step1BridgeRank *k = &D.b->rank[r];
        gpu_rc = run_rank(r, f);
        for (U i = 0; i < C1_GROUPS; ++i) DEV(U, k->recv_va + C1_EX1_STAMP_OFF)[i] = i < C1_EX1_STAMPS ? e[r] * 1000u + i + 1u : 0u;
        int32_t *c = DEV(int32_t, k->bank[D.b->cur_bank].cnt_va + 43 * 512);
        c[104] = 1;
        for (int m = 0; m < 5; ++m) c[48 + 4 * m] = C1_GROUPS;
    }
    if (D.b->early_tokens && !gpu_rc) {
        for (int r = 0; r < 4; ++r) {
            const Pkt *p = &D.q[r][D.nq[r] - 3];
            if (!p->sys || p->desc != D.a.e->rb_code[r] || p->grid != 512 || p->block != 256 || p->lds ||
                ((const Dsv41SegCopyArgs *)p->karg)->n_segs != 2) { gpu_rc = bad("rank %d: early copy packet", r); break; }
            U *ep = DEV(U, D.b->rank[r].tpep_va);
            if (!stopped[r]) *ep = e[r] + 1;
            dsv41_seg_copy_cpu(p->karg);
            if (!stopped[r]) *ep = e[r] + 2;
        }
        const char *us = getenv("DSV41_DRY_STEP1_DRAFT_US");
        if (us && (unsigned)atoi(us) < 1000000u) usleep((unsigned)atoi(us));
    }
    /* the draft: the local STOP word at its start, then its own exchange */
    for (int r = 0; r < 4; ++r) if (!stopped[r] && !*word(D.b->rank[r].recv_va + C1_STOP_OFF)) say(r, e[r], 1); else stopped[r] = 1;
    for (int r = 0; r < 4; ++r) if (!stopped[r]) stopped[r] = hear(r, e[r], 1);
    for (int r = 0; r < 4; ++r) {
        const Pkt *p = &D.q[r][D.nq[r] - 1];
        if (!p->sys || p->desc != D.a.e->rb_code[r] || p->block != 256 || p->lds || p->grid != 256 * ((const Dsv41SegCopyArgs *)p->karg)->n_segs) gpu_rc = bad("rank %d: status copy packet", r);
        else dsv41_seg_copy_cpu(p->karg);
    }
    memset(D.nq, 0, sizeof D.nq);
    return NULL;
}
static void kick8(void) {
    if (D.nq[0] > 1) D.steps++;
    if (D.nq[0] > 1 && at_step("DSV41_DRY_TP8_DIE", "before")) kill(getpid(), SIGKILL);
    gpu_on = !pthread_create(&gpu_th, NULL, gpu8, NULL);
}
static int sync8(void) {
    int t, n, s;
    if (!gpu_on) return -1;
    pthread_join(gpu_th, NULL); gpu_on = 0;
    if (at_step("DSV41_DRY_TP8_DIE", "after")) kill(getpid(), SIGKILL);
    const char *h = getenv("DSV41_DRY_TP8_HANG");
    if (h && sscanf(h, "%d:%d:%d", &t, &n, &s) == 3 && t == step1_tp8_tray() && (unsigned long long)n == D.steps) sleep((unsigned)s);
    return gpu_rc;
}
#endif
static int sync_all(void *c) {
    (void)c;
#if STEP1_TP == 8
    return sync8();
#endif
    const char *us = getenv("DSV41_DRY_STEP1_DRAFT_US");   /* the time the copy and the draft take behind the target */
    const int rc = D.ran ? D.ran_rc : run_all();
    D.ran = 0;
    if (us && *us) { const struct timespec w = {0, atol(us) * 1000l}; nanosleep(&w, NULL); }
    return rc;
}

Step1Gpu4KfdOps step1_main_kfd_ops(void) {
    Step1Gpu4KfdOps o;
    memset(&o, 0, sizeof o);
    o.alloc_vram_coarse = o.alloc_vram_fine_p2p = o.alloc_vram_exec = al_dev;
    o.alloc_host_coherent = al_host;
    o.enqueue_cluster = enq_cl; o.enqueue_sys = enq_sy; o.kick_all = kick; o.sync_all = sync_all;
    o.has_cluster_packets = yes; o.has_p2p_fine = yes; o.is_fatal = no;
    return o;
}

static void *al_tail(const Step1MainArgs *a, int r, size_t n, const char *name, uint64_t *va) {
    return step1_mem_add(a->mem->alloc_vram(a->mem->ctx, r, step1_mem_room(n), va), r, n, STEP1_MEM_ONCE, "%s", name);
}
/* addresses with the full sizes; only the tails are touched */
int step1_standin_weights(const Step1MainArgs *a, Step1Gpu4ExtRank ext[4], char *err, size_t cap) {
    D.a = *a;
    int mr = -1, ml = -1;
    char mk[16] = "";
    const char *m = getenv("DSV41_DRY_STEP1_MISS"), *f = getenv("DSV41_DRY_STEP1_FAULT");
    const char *dc = getenv("DSV41_DRY_ROT_CLASSES"), *db = getenv("DSV41_DRY_PROBE_BEST");
    if (m && sscanf(m, "%d:%d:%15s", &mr, &ml, mk) != 3) return -1;
    if (f && sscanf(f, "%15[a-z]:%lu", D.fault, &D.fault_at) != 2) return -1;
    if (dc && *dc) {
        if (sscanf(dc, "%d,%d,%d,%d", &D.dry_cls[0], &D.dry_cls[1], &D.dry_cls[2], &D.dry_cls[3]) != 4) return -1;
        for (int r = 0; r < 4; ++r) if (D.dry_cls[r] < 0 || D.dry_cls[r] > 7) return -1;
        D.has_dry_cls = 1;
    }
    if (db && *db) {
        if (sscanf(db, "%d,%d,%d,%d", &D.dry_best[0], &D.dry_best[1], &D.dry_best[2], &D.dry_best[3]) != 4) return -1;
        for (int r = 0; r < 4; ++r) if (D.dry_best[r] < 0 || D.dry_best[r] > 3) return -1;
        D.has_dry_best = 1;
    }
    for (int r = 0; r < 4; ++r) {
        Step1Gpu4ExtRank *x = &ext[r];
        for (int l = 0; l < 43; ++l) for (int k = 0; k < C1_L_COUNT; ++k) {
            const uint64_t n = step1_gpu4_min_layer_weight_bytes(l, k);
            if (!n || (r == mr && l == ml && k == step1_pack_key(mk))) continue;
            char nm[32]; snprintf(nm, sizeof nm, "L%d.key%d", l, k);
            if (!al_tail(a, r, n, nm, &x->layer_w[l][k])) { snprintf(err, cap, "dry weights"); return -1; }
            x->layer_w_bytes[l][k] = n;
        }
#define G(f, n) do { x->f##_bytes = (n); if (!al_tail(a, r, (n), #f, &x->f)) { snprintf(err, cap, "dry weights"); return -1; } } while (0)
        const uint64_t rope = x->rope_rows * 64ull;
        G(rope_window_cos, rope); G(rope_window_sin, rope); G(rope_global_cos, rope); G(rope_global_sin, rope);
        G(emb, 1323827200ull); G(noise, 10240); G(hw, C1_HEAD_TILES * 40ull * 2112ull); G(mw1, 66191360); G(mw2, C1_HEAD_ROWS * 512ull); G(norm, 10240); G(dnorm, 10240);
        G(mpw, 78643200); G(mps, 76800); G(mnw, 10240);
#undef G
        for (int j = 0; j < 3; ++j) {
            al_tail(a, r, x->wkv_bytes[j] = 2621440, "wkv", &x->wkv[j]);
            al_tail(a, r, x->wks_bytes[j] = 2560, "wks", &x->wks[j]);
            al_tail(a, r, x->knw_bytes[j] = 1024, "knw", &x->knw[j]);
        }
        for (int i = 0; i < 2; ++i) {
            const Dsv41EngramSpec *s = &a->spec[i];
            x->eng_table_w[i] = a->model->engram_base[r].table_w[i]; x->eng_table_w_bytes[i] = (uint64_t)s->total_rows * 256;
            x->eng_table_s[i] = a->model->engram_base[r].table_s[i]; x->eng_table_s_bytes[i] = (uint64_t)s->total_rows * 8;
            memcpy(x->eng_primes[i], s->primes, sizeof s->primes); memcpy(x->eng_offsets[i], s->offsets, sizeof s->offsets); memcpy(x->eng_mult[i], s->mult, sizeof s->mult);
            x->eng_pad_id[i] = s->pad_id;
        }
    }
    D.weight = ext[1].layer_w[2][step1_pack_key("iqws")]; D.pool = ext[2].iscale[0] + ext[2].iscale_bytes[0];
    return 0;
}
void step1_standin_attach(const Step1MainArgs *a, Step1Gpu4Ctx *g, Step1ServeBridge *b) {
    k_kmd = step1_pack_key("kmd"); k_kms = step1_pack_key("kms"); k_ip = step1_pack_key("cplane"); k_is = step1_pack_key("iscale");
    k_kwd = step1_pack_key("kwd"); k_kws = step1_pack_key("kws"); k_ckv = step1_pack_key("ckv"); k_csc = step1_pack_key("cscore");
    k_btab = step1_pack_key("btab"); k_cplan = step1_pack_key("cplan");
    D.g = g; D.b = b;
    D.wait = a->sv->wait; D.wait_ctx = a->sv->wait_ctx;
    a->sv->wait = engine_wait;
}
void step1_standin_report(void) {
    fprintf(stderr, "server: dry one-launch step: accepted 1..6: %llu %llu %llu %llu %llu %llu; %llu odd starts, %llu starts at the ring's end; rows checked: %llu window, %llu compressed, %llu compressor inputs; %llu rows by the engine; highest page %u, %llu steps with pages on both sides of 65,536\n",
            D.hist[1], D.hist[2], D.hist[3], D.hist[4], D.hist[5], D.hist[6], D.odd_in, D.wrap, D.checked_swa, D.checked_comp, D.checked_tail, D.rows_engine, D.top_page, D.both_sides);
}
#else
typedef int step1_standin_not_built;
#endif
