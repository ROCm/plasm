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

/* Feed two adjacent launches from the planner to the real range executor.
 * The fake runtime only records arguments. Its per-rank order is stable
 * even when the host workers interleave their writes to fake_log. */
static void check_range(const Dsv41Launch *pair, unsigned kind) {
    static const Dsv41WRef weights[PL_LAYERS + 1][W_COUNT];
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
    const unsigned masks[] = {0, 1, 2, 3, 9, 10, 11};
    for (int par = 0; par <= 1; ++par) {
        fake_mt = e->par_enqueue = par;
        assert(!dsv41_engine_threads(e, par));
        for (unsigned j = 0; j < sizeof masks / sizeof *masks; ++j) {
            e->lamport_mask = masks[j];
            const int match = (masks[j] & kind) && (pair->M <= 64 || (masks[j] & LP_WIDE));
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
    unsigned wo = 0, ar = 0, dn = 0;
    for (unsigned i = 0; i < plan.n; ++i) {
        Dsv41Launch *s = &plan.l[i], *p = i ? s-1 : NULL;
        grid[i] = s->grid_wgs;
        unsigned kind = 0;
        if (p && (s->kernel == K_HC_SEAM || s->kernel == K_HC_POST)) {
            if (p->wt == W_WO_B) { ++wo; kind = LP_WO; }
            else if (p->kernel == K_AR_PUSH) { ++ar; kind = LP_AR; }
            else if (p->kernel == K_MOE_DN_SH) { ++dn; }
        }
        for (unsigned mask = 0; mask < 16; ++mask) {
            const int expected = batch == 16 && !(mask & LP_WIDE) ? 0 : (int)(kind & mask);
            assert(en_lp_at(&plan, grid, i, 0, mask) == expected);
        }
        if (!kind) continue;
        if ((kind == LP_WO && wo == 1) || (kind == LP_AR && ar == 1))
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
        s->wr[0] = p->rd[0];
        assert(!en_lp_at(&plan, grid, i, 0, 15));
        *s = save;
    }
    assert(wo == 43 && ar == (batch == 1 ? 2u : 45u) && dn == (batch == 1 ? 43u : 0u));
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
    const char *bad[] = {"4", "5", "6", "7", "8", "12", "13", "14", "15", "16", "-1", " 1", "1x", "4294967297"};
    for (unsigned i = 0; i < sizeof bad / sizeof *bad; ++i)
        assert(en_lp_config(&engine, bad[i], 4, 0, &why) && !engine.lamport_mask);
    assert(!en_lp_config(&engine, "11", 4, 0, &why) && engine.lamport_mask == 11);
    assert(!en_lp_config(&engine, "0", 4, 0, &why) && !engine.lamport_mask);
    dsv41_kernels_use_seam_tg1(1);
    dsv41_kernels_use_seam_tg2(1);
    dsv41_kernels_use_seam_tg8(1, 64, 256);
    dsv41_kernels_use_seam_cluster(1);
    check_pairs(1);
    check_pairs(16);
    assert(ranges == 4 * 2 * 7 * 2);
    puts("LAMPORT_OK");
}
