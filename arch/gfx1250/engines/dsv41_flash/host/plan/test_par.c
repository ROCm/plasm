/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * DSV41_PAR: the reordered decode plan has the same launches, and any two launches that share a written buffer keep
 * their order. The buffer sets of a launch are its declared ones (rd, wr; counters, inboxes and cleared inputs count
 * as written). test_split checks the packets and the kernarg pointers. */
#include "dsv41_step_plan.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static void sets(const Dsv41Launch *l, uint8_t r[B_COUNT], uint8_t w[B_COUNT]) {
    memset(r, 0, B_COUNT); memset(w, 0, B_COUNT);
    for (int j = 0; j < l->n_wr; ++j) w[l->wr[j]] = 1;
    for (int j = 0; j < l->n_rd; ++j)
        if (l->rd[j] == B_COUNTERS || (l->rd[j] >= B_INBOX0 && l->rd[j] <= B_INBOX2) || (l->zrd >> j & 1)) w[l->rd[j]] = 1;
        else r[l->rd[j]] = 1;
}
static int clash(const Dsv41Launch *a, const Dsv41Launch *b) {
    uint8_t ra[B_COUNT], wa[B_COUNT], rb[B_COUNT], wb[B_COUNT];
    sets(a, ra, wa); sets(b, rb, wb);
    for (int i = 0; i < B_COUNT; ++i) if ((wa[i] && (rb[i] || wb[i])) || (ra[i] && wb[i])) return 1;
    return 0;
}
static Dsv41Plan p, q;
static unsigned plans, moved;
static void build(Dsv41Plan *o, uint32_t M, uint32_t b, uint32_t flags, int mask) {
    assert(!dsv41_kernels_use_par(mask) && !dsv41_plan_step(o, M, flags) && !dsv41_append_draft(o, M, b, 0));
}
static void one(uint32_t M, uint32_t b, uint32_t flags, int mask) {
    static uint16_t to[PL_MAX_LAUNCH];
    static uint8_t used[PL_MAX_LAUNCH];
    const char *why = "";
    build(&p, M, b, flags, 0); build(&q, M, b, flags, mask);
    assert(p.n == q.n && p.n_allreduce == q.n_allreduce && !memcmp(p.zero_at_init, q.zero_at_init, sizeof p.zero_at_init));
    const int rc = dsv41_plan_check(&q, 0, &why);
    if (rc) { printf("mask %d M %u: launch %d: %s\n", mask, M, rc, why); assert(0); }
    if (M > 16 || !(flags & PL_FUSE_EPI)) { assert(!memcmp(p.l, q.l, p.n * sizeof p.l[0])); return; }
    memset(used, 0, sizeof used);
    unsigned mv = 0;
    for (unsigned i = 0; i < p.n; ++i) {   /* moves are short: search near i */
        unsigned j = i > 40 ? i - 40 : 0;
        while (j < q.n && (used[j] || memcmp(&p.l[i], &q.l[j], sizeof p.l[0]))) ++j;
        assert(j < q.n); used[j] = 1; to[i] = (uint16_t)j; mv += i != j;
    }
    assert(mv);
    for (unsigned i = 0; i < p.n; ++i) for (unsigned k = i + 1; k < p.n && k < i + 80; ++k)
        if (to[k] < to[i]) assert(!clash(&p.l[i], &p.l[k]));
    ++plans; moved += mv;
}
int main(void) {
    for (int cfg = 0; cfg < 4; ++cfg) {   /* 1: one-slice GEMMs + wqb_in, 2: + the cluster build of wqkv_a, 3: + the single launches */
        assert(!dsv41_kernels_use_head64(cfg == 3 ? 2 : 0) && !dsv41_kernels_use_draft_loop(cfg == 3));
        if (cfg) { dsv41_kernels_use_gemm_k8_mask(31); dsv41_kernels_use_wqb_in(1); dsv41_kernels_use_attn_inv(1); }
        if (cfg == 2) dsv41_kernels_use_gemm_c8_mask(3);
        if (cfg == 3) dsv41_kernels_use_gemm_c8_mask(0);
        for (int mask = 1; mask < 8; ++mask)
            for (uint32_t M = 1; M <= 24; ++M) for (uint32_t b = 1; b <= M && b <= 16; ++b)
                for (uint32_t f = 1; f < 16; f = 2 * f + 1) if (M <= 6 * b) one(M, b, f, mask);
    }
    assert(dsv41_kernels_use_par(8) && dsv41_kernels_use_par(-1) && plans && moved);
    printf("PAR_PLAN_OK %u plans, %u launches moved\n", plans, moved);
    return 0;
}
