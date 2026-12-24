/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Plans of wide DSpark steps (CPU only; phase-2 limits, linked with serve/p2/host_objs.o): every B up to the build
 * limit with several verify widths and prefill rows. The fused shared expert (<= PL_MAX_M rows) must be refused when
 * the draft layers run more rows, no launch may exceed its blob's rows, and each launch above them is refused. */
#include <stdio.h>
#include <string.h>
#include "dsv41_step_plan.h"
#include "dsv41_rows.h"

static Dsv41Plan P, Q;
static Dsv41Arena A;
static int bad;
static void fail(const char *w, unsigned m, unsigned b, unsigned v, const char *why) { if (bad++ < 10) printf("FAIL %s: M %u B %u V %u (%s)\n", w, m, b, v, why); }
static void refused(const char *name, int kernel, int round, unsigned M, unsigned grid) {
    const char *why = "";
    memcpy(&Q, &P, sizeof P);
    uint32_t i = Q.n;
    while (i && !(Q.l[i - 1].kernel == kernel && (round < 0 || Q.l[i - 1].round == round))) --i;
    if (!i) { fail(name, M, 0, 0, "launch not in the plan"); return; }
    Q.l[i - 1].M = (uint16_t)M;
    if (grid) Q.l[i - 1].grid_wgs = grid;
    const int r = dsv41_plan_check(&Q, NULL, &why);
    if (r != (int)i || strcmp(why, "M above the kernel limit")) fail(name, M, 0, 0, why);
    else printf("refused: %s: PASS\n", name);
}

int main(void) {
    unsigned plans = 0, fused_ok = 0, fused_no = 0;
    const uint32_t F = PL_FUSE_ZERO | PL_FUSE_EPI, S = F | PL_FUSE_MOE | PL_FUSE_SHARED;
    if (dsv41_arena_init(&A, PL_MAX_M_BIG, dsv41_moe_tasks_bound(PL_MAX_M_BIG))) return 1;
    for (uint32_t b = 1; b <= DSV41_DRAFT_MAX; ++b)
        for (uint32_t w = 1; w <= 6; ++w)
            for (uint32_t extra = 0; extra < 3; ++extra) {   /* prefill rows in the step: 0, 1, up to the big step */
                const uint32_t v = b * w, m = extra == 2 ? PL_MAX_M_BIG : v + extra;
                if (v > DSV41_DRAFT_VERIFY_M || m > PL_MAX_M_BIG || (m > v && b == DSV41_DRAFT_MAX) || (extra && m == v)) continue;
                const char *why = "";
                if (dsv41_plan_step(&P, m, F) || dsv41_append_draft_rows(&P, m, b, v) || dsv41_plan_check(&P, &A, &why)) fail("plain", m, b, v, why);
                ++plans;
                if (m > PL_MAX_M) continue;
                why = "";
                if (dsv41_plan_step(&P, m, S) || dsv41_append_draft_rows(&P, m, b, v)) { fail("fused plan", m, b, v, ""); continue; }
                const int r = dsv41_plan_check(&P, &A, &why), over = 5 * b > PL_MAX_M;
                if (!r != !over || (r && strcmp(why, "M above the kernel limit"))) fail("fused shared expert", m, b, v, why);
                over ? ++fused_no : ++fused_ok;
            }
    dsv41_plan_step(&P, 1020, F); dsv41_append_draft_rows(&P, 1020, 170, 1020);
    refused("markov above 192 runs", K_MARKOV, -1, 193, 0);
    refused("confidence above 192 runs", K_CONFIDENCE, -1, 193, 0);
    refused("draft head above 960 rows", K_BASE, -1, 965, 0);
    refused("draft embed above 960 rows", K_EMBED, -1, 965, 0);
    refused("draft exchange above 192 runs", K_TOP_EXCHANGE, 5, 193, 0);
    refused("advance above 192 runs", K_ADVANCE, -1, 1020, 193);
    refused("target exchange above the big step", K_TOP_EXCHANGE, 0, PL_MAX_M_BIG + 1, 0);
    if (!fused_no || !fused_ok) fail("no fused cases", 0, 0, 0, "");
    printf("%s %u plans, fused shared expert accepted %u, refused %u\n", bad ? "WIDE_PLAN_FAIL" : "WIDE_PLAN_OK", plans, fused_ok, fused_no);
    return bad != 0;
}
