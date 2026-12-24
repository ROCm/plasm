/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Plans with DSV41_HEAD_WIDE (CPU only; phase-2 limits, linked with serve/p2/host_objs.o): for every batch, verify width
 * and prefill rows the plan of modes 1 and 2 is the plan of mode 0 with the head launches replaced, and nothing else;
 * changed head launches are refused. */
#include <stdio.h>
#include <string.h>
#include "dsv41_step_plan.h"
#include "dsv41_rows.h"
#include "../../dsv41_head_wide.h"
_Static_assert(PL_HEAD_WIDE_MAX_M == DSV41_HEADW_MAX, "row limit of the kernel");

static Dsv41Plan P[3], Q;
static Dsv41Arena A;
static int bad;
static void fail(const char *w, unsigned m, unsigned b, unsigned v, const char *why) { if (bad++ < 10) printf("FAIL %s: M %u B %u V %u (%s)\n", w, m, b, v, why); }

static int refuse(const char *name, int kernel, void (*edit)(Dsv41Launch *), int mode) {
    const char *why = "";
    memcpy(&Q, &P[1], sizeof Q);
    uint32_t i = 0;
    while (i < Q.n && Q.l[i].kernel != kernel) ++i;
    if (i == Q.n) { fail(name, 0, 0, 0, "launch not in the plan"); return 0; }
    if (edit) edit(&Q.l[i]);
    dsv41_kernels_use_head_wide(mode);
    const int r = dsv41_plan_check(&Q, NULL, &why);
    if (r != (int)i + 1) { fail(name, 0, 0, 0, why); return 0; }
    printf("refused: %s: PASS (%s)\n", name, why);
    return 1;
}
static void grid(Dsv41Launch *l) { l->grid_wgs += PL_HEAD_WIDE_COLS; }
static void lds(Dsv41Launch *l) { l->lds = 24576; }
static void many(Dsv41Launch *l) { l->M = PL_HEAD_WIDE_MAX_M + 1; l->grid_wgs = dsv41_head_wide_groups(l->M); }
static void few(Dsv41Launch *l) { l->M = 80; l->grid_wgs = dsv41_head_wide_groups(80); }

int main(void) {
    unsigned plans = 0, top[3] = {0}, base[3] = {0};
    const uint32_t F = PL_FUSE_ZERO | PL_FUSE_EPI;
    if (dsv41_arena_init(&A, PL_MAX_M_BIG, dsv41_moe_tasks_bound(PL_MAX_M_BIG)) || !dsv41_kernels_use_head_wide(3)) return 1;
    for (uint32_t b = 1; b <= DSV41_DRAFT_MAX; ++b)
        for (uint32_t w = 1; w <= 6; ++w)
            for (uint32_t extra = 0; extra < 4; ++extra) {   /* prefill rows: 0, 1, 300, up to the big step */
                const uint32_t v = b * w, m = extra == 3 ? PL_MAX_M_BIG : v + (extra == 2 ? 300 : extra);
                if (v > DSV41_DRAFT_VERIFY_M || m > PL_MAX_M_BIG || (m > v && b == DSV41_DRAFT_MAX) || (extra && m == v)) continue;
                int ok = 1;
                for (int mode = 0; mode < 3; ++mode) {
                    const char *why = "";
                    memset(&P[mode], 0, sizeof P[mode]);
                    if (dsv41_kernels_use_head_wide(mode) || dsv41_plan_step(&P[mode], m, F) || dsv41_append_draft_rows(&P[mode], m, b, v) ||
                        dsv41_plan_check(&P[mode], &A, &why)) { fail("plan", m, b, v, why); ok = 0; }
                    ++plans;
                }
                for (int mode = 1; ok && mode < 3; ++mode) {
                    const uint32_t tmin = mode == 1 ? 97 : 17, bmin = mode == 1 ? 81 : 17;
                    unsigned nt = 0, nb = 0;
                    if (P[mode].n != P[0].n) { fail("launch count", m, b, v, ""); continue; }
                    for (uint32_t i = 0; i < P[0].n; ++i) {
                        Dsv41Launch x = P[0].l[i], y = P[mode].l[i];
                        if (x.kernel == K_HEAD || x.kernel == K_HEAD16 || x.kernel == K_BASE || x.kernel == K_BASE16) {
                            const int bs = x.kernel == K_BASE || x.kernel == K_BASE16;
                            const uint32_t rows = bs ? 5 * b : m;
                            if (rows >= (bs ? bmin : tmin) && rows <= DSV41_HEADW_MAX) {
                                if (y.kernel != (bs ? K_BASE_WIDE : K_HEAD_WIDE) || y.grid_wgs != 505 * ((rows + 127) / 128) || y.lds != 131072 || y.block != 256) fail("wide head", m, b, v, "");
                                bs ? ++nb : ++nt;
                                y.kernel = x.kernel; y.grid_wgs = x.grid_wgs; y.lds = x.lds; y.block = x.block;
                            }
                        }
                        if (memcmp(&x, &y, sizeof x)) fail("another launch changed", m, b, v, "");
                    }
                    if (nt != (m >= tmin && m <= DSV41_HEADW_MAX) || nb != (5 * b >= bmin)) fail("head launches", m, b, v, "");
                    top[mode] += nt; base[mode] += nb;
                }
            }
    for (int mode = 0; mode < 3; ++mode) { dsv41_kernels_use_head_wide(mode); dsv41_plan_step(&P[mode], 384, F); dsv41_append_draft_rows(&P[mode], 384, 64, 384); }
    refuse("top grid", K_HEAD_WIDE, grid, 1); refuse("base grid", K_BASE_WIDE, grid, 1); refuse("top LDS", K_HEAD_WIDE, lds, 1);
    refuse("switch off", K_HEAD_WIDE, NULL, 0); refuse("base below its rows", K_BASE_WIDE, few, 1);
    refuse("top above the rows of the kernel", K_HEAD_WIDE, many, 1);
    for (int mode = 1; mode < 3; ++mode) for (int b = 0; b < 2; ++b) { dsv41_kernels_use_head_wide(mode);
        if (!dsv41_head_wide_runs(1024, b) || dsv41_head_wide_runs(1025, b) || dsv41_head_wide_runs(2048, b)) fail("row limit", 1025, (unsigned)b, 0, ""); }
    /* with the one-pass heads: mode 2 is refused in both orders, mode 1 takes only the rows above them */
    dsv41_kernels_use_head_wide(2); if (!dsv41_kernels_use_head96(1) || dsv41_head96_mode()) fail("head96 after mode 2 accepted", 0, 0, 0, "");
    dsv41_kernels_use_head_wide(0); if (dsv41_kernels_use_head96(2) || !dsv41_kernels_use_head_wide(2) || dsv41_head_wide_mode()) fail("mode 2 after head96 accepted", 0, 0, 0, "");
    if (dsv41_kernels_use_head_wide(1)) fail("mode 1 with head96 refused", 0, 0, 0, "");
    for (uint32_t b = 1; b <= 40 && b <= DSV41_DRAFT_MAX; ++b) {
        const char *why = ""; const uint32_t m = 6 * b, r = 5 * b; int kt = -1, kb = -1;
        if (dsv41_plan_step(&P[0], m, F) || dsv41_append_draft_rows(&P[0], m, b, m) || dsv41_plan_check(&P[0], &A, &why)) { fail("plan with head96", m, b, m, why); continue; }
        for (uint32_t i = 0; i < P[0].n; ++i) { const int k = P[0].l[i].kernel;
            if (k == K_HEAD || k == K_HEAD16 || k == K_HEAD96M || k == K_HEAD96 || k == K_HEAD_WIDE) kt = k;
            if (k == K_BASE || k == K_BASE16 || k == K_BASE96M || k == K_BASE96 || k == K_BASE_WIDE) kb = k; }
        if (kt != (m <= 16 ? K_HEAD16 : m <= 48 ? K_HEAD96M : m <= 96 ? K_HEAD96 : K_HEAD_WIDE) ||
            kb != (r <= 16 ? K_BASE16 : r <= 48 ? K_BASE96M : r <= 80 ? K_BASE96 : K_BASE_WIDE)) fail("heads with head96", m, b, m, "");
    }
    dsv41_kernels_use_head96(0);
    if (!top[1] || !base[1] || top[2] <= top[1] || base[2] <= base[1]) fail("no wide heads", 0, 0, 0, "");
    printf("%s %u plans, wide top %u / %u, wide base %u / %u (modes 1 / 2)\n", bad ? "HEAD_WIDE_PLAN_FAIL" : "HEAD_WIDE_PLAN_OK", plans, top[1], top[2], base[1], base[2]);
    return bad != 0;
}
