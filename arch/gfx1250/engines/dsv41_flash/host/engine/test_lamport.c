/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU-only test of the private opt-in and adjacency checks on target + draft plans.
 * Link with fake_kfd, never the runtime. */
#include "dsv41_engine.c"
#include <assert.h>
#include "fake_kfd.h"

static Dsv41Engine engine;
static unsigned ranges;
static Dsv41Plan plan;
static uint32_t grid[PL_MAX_LAUNCH];
static int mono;   /* mono: target layers run the single-launch MoE */
static int cluster_wo;   /* WO_B runs its cluster build: early only with bit 16 */

/* Feed two adjacent launches from the planner to the real range executor.
 * The fake runtime only records arguments. Its per-rank order is stable
 * even when the host workers interleave their writes to fake_log. */
static void check_range(const Dsv41Launch *pair, unsigned kind) {
    static Dsv41WRef weights[PL_LAYERS + 1][W_COUNT];
    for (int w = 0; w < W_COUNT; ++w) { Dsv41WRef *x = &weights[pair->wl][w]; x->a = x->b = x->c = x->d = 1ull << 40; }
    static _Alignas(64) uint8_t storage[4][3][1024];
    Dsv41Engine *e = &engine;
    const char *why = NULL;
    e->n_gpu = e->n_rank = EN_RANKS;
    e->tmpl_m = e->max_m = pair->M;
    e->tmpl.flags = e->flags = plan.flags;
    e->tmpl.n = 2;
    memcpy(e->tmpl.l, pair, 2 * sizeof *pair);
    assert(!dsv41_arena_init(&e->arena, pair->M, dsv41_moe_tasks_bound(pair->M)));
    e->kargs_cap = sizeof storage[0][0];
    for (int r = 0; r < EN_RANKS; ++r) {
        e->kargs[r] = storage[r][0];
        e->kshadow[r][0] = storage[r][1];
        e->kshadow[r][1] = storage[r][2];
        e->bind[r].rank = r;
        e->bind[r].w = weights;
        for (int q = 0; q < EN_RANKS; ++q)
            e->bind[r].arena_va[q] = (1ull + q) << 36;
        for (unsigned i = 0; i < 2; ++i) {
            Dsv41EngineKernel *k = (Dsv41EngineKernel *)ekern(e, pair + i);
            k->code[r] = k;
            k->lds = pair[i].lds;
        }
    }
    const unsigned masks[] = {0, 1, 2, 3, 9, 10, 11, 25, 27, 4, 15, 64, 75, 79, 95};
    for (int par = 0; par <= 1; ++par) {
        fake_mt = e->par_enqueue = par;
        assert(!dsv41_engine_threads(e, par));
        for (unsigned j = 0; j < sizeof masks / sizeof *masks; ++j) {
            e->lamport_mask = masks[j];
            const int match = (masks[j] & kind) && (pair->M <= 64 || (masks[j] & LP_WIDE)) &&
                              (kind != LP_WO || !cluster_wo || (masks[j] & 16));
            for (unsigned first = 0; first <= 1; ++first) {
                unsigned seen[EN_RANKS] = {0};
                fake_n = 0;
                if (dsv41_engine_step_range(e, pair->M, first, 2, &why)) {
                    fprintf(stderr, "step_range failed for kernel %d followed by %d (%s)\n",
                            pair->kernel, pair[1].kernel, why);
                    abort();
                }
                ++ranges;
                assert(fake_n == EN_RANKS * (2 - first));
                for (unsigned n = 0; n < fake_n; ++n) {
                    const FakeEnq *q = &fake_log[n];
                    const int r = q->gpu;
                    assert(r >= 0 && r < EN_RANKS);
                    unsigned i = first + seen[r]++;
                    assert(i < 2);
                    const Dsv41Launch *l = pair + i;
                    assert(q->sys == (i == first ? 1 : match ? 3 : 0));
                    assert(q->desc == ekern(e, l)->code[r] && q->lds == l->lds);
                    assert(q->grid_x == l->block * l->grid_wgs);
                    assert(q->block_x == (l->block | (l->cluster > 1 ? (uint32_t)l->cluster << 16 : 0)));
                    assert(q->karg == e->kargs[r] + e->off[r][i]);
                }
                for (int r = 0; r < EN_RANKS; ++r) assert(seen[r] == 2 - first);
            }
        }
        assert(!dsv41_engine_threads(e, 0));
    }
}

static void check_pairs(unsigned batch) {
    const uint32_t m = 6 * batch;
    const unsigned flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED;
    assert(!dsv41_plan_step(&plan, m, flags));
    assert(!dsv41_append_draft(&plan, m, batch, 0));
    unsigned wo = 0, ar = 0, dn = 0, mm = 0;
    for (unsigned i = 0; i < plan.n; ++i) {
        Dsv41Launch *s = &plan.l[i], *p = i ? s-1 : NULL;
        grid[i] = s->grid_wgs;
        unsigned kind = 0;
        if (p && (s->kernel == K_HC_SEAM || s->kernel == K_HC_POST)) {
            if (p->wt == W_WO_B) { ++wo; kind = LP_WO; }
            else if (p->kernel == K_AR_PUSH) { ++ar; kind = LP_AR; }
            else if (p->kernel == K_MOE_DN_SH) { ++dn; kind = LP_DN; }
            else if (p->kernel == K_MOE_MONO) { ++mm; kind = LP_MONO; }
        }
        for (unsigned mask = 0; mask < 128; ++mask) {
            const int expected = (batch == 16 && !(mask & LP_WIDE)) || (kind == LP_WO && cluster_wo && !(mask & 16)) ? 0 : (int)(kind & mask);
            assert(en_lp_at(&plan, grid, i, 0, mask) == expected);
        }
        if (!kind) continue;
        if ((kind == LP_WO && wo == 1) || (kind == LP_AR && ar == 1) || (kind == LP_DN && dn == 1 && !mono) || (kind == LP_MONO && mm == 1))
            check_range(p, kind);
        assert(!en_lp_at(&plan, grid, i, i, 15));  /* consumer starts the range */
        grid[i-1] = 0;
        assert(!en_lp_at(&plan, grid, i, 0, 15));
        grid[i-1] = p->grid_wgs;
        ++grid[i];
        assert(!en_lp_at(&plan, grid, i, 0, 15));
        --grid[i];
        const Dsv41Launch save = *s;
        s->lamport_slot = (p->lamport_slot + 1) % PL_LAMPORT_SLOTS;
        assert(!en_lp_at(&plan, grid, i, 0, 15));
        *s = save;
        if (kind == LP_WO && cluster_wo) {   /* only the reviewed packet: any other shape keeps its barrier */
            assert(p->kernel == K_GEMM_C512_0 && p->cluster == 8 && p->grid_wgs == 320 && s->cluster == 10);
            const Dsv41Launch sp = *p;
#define KEEP(edit) do { edit; grid[i-1] = p->grid_wgs; assert(!en_lp_at(&plan, grid, i, 0, 27)); *p = sp; grid[i-1] = sp.grid_wgs; } while (0)
            KEEP(p->cluster = 4); KEEP(p->cluster = 16); KEEP(p->kernel = K_GEMM_C512_1); KEEP(p->block = 256); KEEP(p->lds = PL_GEMM_C512_LDS_64);
            KEEP(p->grid_wgs = 640); KEEP(p->g_ks = 2); KEEP(p->M = s->M = 64); *s = save; KEEP(p->wt = W_WO_A); KEEP(p->epi = 0); KEEP(p->wr[1] = B_INBOX0 + (p->lamport_slot + 1) % 3);
            KEEP(p->kernel = K_GEMM_K4);   /* a cluster on a kernel that has none */
#undef KEEP
            assert(en_lp_at(&plan, grid, i, 0, 27) == LP_WO);
            for (unsigned r = 0; r <= PL_MAX_M + 1; ++r) { p->M = r; assert(en_lp_cluster(p, 27) == (r >= 65 && r <= PL_MAX_M)); } *p = sp;
            for (unsigned k = 0; k < 32; ++k) assert(en_lp_cluster(p, k) == ((k & 24) == 24));
        }
        if (kind == LP_DN || kind == LP_MONO) {   /* only the reviewed packet */
            const Dsv41Launch sp = *p;
            const unsigned all = 95;
#define KEEP(edit) do { edit; grid[i-1] = p->grid_wgs; grid[i] = s->grid_wgs; assert(!en_lp_at(&plan, grid, i, 0, all)); *p = sp; *s = save; grid[i-1] = sp.grid_wgs; grid[i] = save.grid_wgs; } while (0)
            assert(en_lp_at(&plan, grid, i, 0, all) == (int)kind && !en_lp_at(&plan, grid, i, i, all));
            KEEP(p->epi = kind == LP_DN ? 2 : 1); KEEP(p->wt = W_WO_A); KEEP(p->wt2 = W_WO_A); KEEP(p->M ^= 1); KEEP(p->n_rd--); KEEP(p->n_wr--);
            KEEP(p->rd[0] = B_XB); KEEP(p->rd[1] = B_S0); KEEP(p->wr[0] = B_S0); KEEP(p->cluster = 8); KEEP(p->kernel = K_ROUTER_M16);
            KEEP(s->lamport_slot = (p->lamport_slot + 1) % PL_LAMPORT_SLOTS);
            for (int k = 0; k < sp.n_wr; ++k) KEEP(p->wr[k] = B_XB);
            for (int k = 0; k < save.n_wr - 1; ++k) KEEP(s->wr[k] = sp.wr[0]);
            if (kind == LP_DN) { KEEP(s->wr[0] = B_MOE_ACT); KEEP(p->rd[1] = B_TOPK_IDS);
                KEEP(p->M = s->M = 17; s->cluster = 0; s->grid_wgs = 10u * dsv41_seam_groups(17)); }
            else {
                KEEP(p->layer = PL_LAYERS); KEEP(p->grid_wgs = 255); KEEP(p->block = 128); KEEP(p->lds = 0); KEEP(p->zrd = 1); KEEP(s->rd[1] = B_XN); KEEP(s->rd[2] = B_XQ);
                KEEP(p->wr[5] = B_INBOX0 + (p->lamport_slot + 1) % 3);
                assert(!en_lp_at(&plan, grid, i, 0, 31));   /* bit 64 only */
            }
#undef KEEP
        }
        s->wr[0] = p->rd[0];
        assert(!en_lp_at(&plan, grid, i, 0, 95) || (kind == LP_MONO && s->wr[0] == B_XN));
        *s = save;
    }
    assert(wo == 43 && ar == (batch == 1 ? 2u : 45u) && dn == (batch == 1 ? (mono ? 3u : 43u) : 0u) && mm == (batch == 1 && mono ? 40u : 0u));
}

int main(void) {
    assert(!setenv("DSV41_NO_PIN", "1", 1));
    assert(!unsetenv("DSV41_EARLY_KICK"));
    assert(!unsetenv("DSV41_KTIME"));
    const char *why = NULL;
    assert(!en_lp_config(&engine, NULL, 1, 1, &why) && !engine.lamport_mask);
    assert(en_lp_config(&engine, "11", 4, 0, &why));  /* no push */
    dsv41_engine_use_seam_push(1);
    assert(en_lp_config(&engine, "11", 4, 1, &why));
    assert(en_lp_config(&engine, "11", 1, 0, &why));
    const char *bad[] = {"4", "7", "12", "15", "64", "75", "8", "16", "17", "18", "19", "20", "24", "26", "28", "32", "33", "80", "88", "96", "128", "-1", " 1", "1x", "4294967297"};
    for (unsigned i = 0; i < sizeof bad / sizeof *bad; ++i)
        assert(en_lp_config(&engine, bad[i], 4, 0, &why) && !engine.lamport_mask);
    assert(!en_lp_config(&engine, "11", 4, 0, &why) && engine.lamport_mask == 11);
    assert(!en_lp_config(&engine, "0", 4, 0, &why) && !engine.lamport_mask);
    dsv41_engine_use_dn_tile(1);
    assert(!en_lp_config(&engine, "4", 4, 0, &why) && engine.lamport_mask == 4);
    assert(!en_lp_config(&engine, "15", 4, 0, &why) && engine.lamport_mask == 15);
    assert(en_lp_config(&engine, "64", 4, 0, &why) && en_lp_config(&engine, "79", 4, 0, &why) && !engine.lamport_mask);   /* moe_mono off */
    dsv41_kernels_use_seam_tg1(1);
    dsv41_kernels_use_seam_tg2(1);
    dsv41_kernels_use_seam_tg8(1, 64, 256);
    dsv41_kernels_use_seam_cluster(1);
    check_pairs(1);
    check_pairs(16);
    dsv41_kernels_use_moe_mono(mono = 1);
    assert(!en_lp_config(&engine, "79", 4, 0, &why) && engine.lamport_mask == 79);
    check_pairs(1);
    check_pairs(16);
    dsv41_kernels_use_moe_mono(mono = 0);
    /* the kernels of the 96-row step: 4-token cluster seam, cluster WO_B */
    assert(!en_lp_config(&engine, "25", 4, 0, &why) && engine.lamport_mask == 25);
    assert(!en_lp_config(&engine, "27", 4, 0, &why) && engine.lamport_mask == 27);
    dsv41_kernels_use_seam_tg4c(1);
    check_pairs(16);
    assert(!dsv41_kernels_use_gemm_c512_mask(64));
    cluster_wo = 1;
    check_pairs(16);
    assert(ranges == 14 * 2 * 15 * 2);
    puts("LAMPORT_OK");
}
