/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * The 2,048-row build (DSV41_ROWS=2048), CPU only. Plans of M rows with the kernels of big steps: every launch is within its
 * kernel's rows, and the groups cover all rows and columns: worked out here from the tile sizes, not with the planner's
 * macros. Steps up to 1,024 rows must be planned as in the 1,024-row build: both print the same ROWS_HASH. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "dsv41_step_plan.h"
static Dsv41Plan P;
static Dsv41Arena A, B;
static int bad;
#define CHECK(c, ...) do { if (!(c) && bad++ < 20) { printf("FAIL " __VA_ARGS__); printf("\n"); } } while (0)
static uint64_t h = 1469598103934665603ull;
static void mix(const void *p, size_t n) { const uint8_t *b = p; while (n--) { h ^= *b++; h *= 1099511628211ull; } }
static uint32_t up(uint32_t a, uint32_t b) { return (a + b - 1) / b; }
/* rows, columns and groups of one cluster of the wide GEMMs, from the kernels: 4 row tiles x 2 (or 1) column tiles */
static const struct { int k; uint32_t rows, cols, groups, min_m; } T[] = {
    {K_GEMM_C512_0, 4 * 32, 2 * 64, 8, 97}, {K_GEMM_C512_1, 4 * 64, 2 * 128, 8, 97}, {K_GEMM_C512_2, 4 * 64, 128, 4, 97}, {K_GEMM_C512_3, 4 * 128, 2 * 128, 8, 97},
    {K_GEMM_WOB_128X160, 4 * 128, 2 * 160, 8, 513}};
/* most rows a kernel takes, from its source: above that it returns without a word */
static const struct { int k; uint32_t rows; } G[] = {
    {K_GEMM_ENG_128, 4 * 128}, {K_GEMM_ENG_256, 4 * 256}, {K_GEMM_WOB_128X160, PL_MAX_M_BIG > 1024 ? 4096 : 1024}, {K_ROUTER, 2048}, {K_ADVANCE, 1024},
    {K_TOP_EXCHANGE, PL_MAX_M_BIG}, {K_HEAD, 4096}, {K_EMBED, 4096}, {K_TAP, 4096}, {K_DNORM, 4096}, {K_DKV, 4096}, {K_MARKOV, 192}, {K_CONFIDENCE, 192}, {K_BASE, 960}};
static void switches(int on) {
    dsv41_kernels_use_gemm_big2d(on); dsv41_kernels_use_gemm_c512_mask(on ? 31 : 0); dsv41_kernels_use_engram_bigm(on); dsv41_kernels_use_wob_128x160(on);
    dsv41_kernels_use_router_v3(on); dsv41_kernels_use_router_bf16_tdm(on); dsv41_kernels_use_gu_big(on); dsv41_kernels_use_dn_big(on);
    dsv41_kernels_use_seam_tg16(on); dsv41_kernels_use_seam_wide(on);
}
/* a launch of kernel k with one row more than the kernel takes must be refused by the plan check, at that launch */
static Dsv41Plan Q;
static void refused(int k, int round, uint32_t rows, uint32_t M, const char *name) {
    const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI, b = M / 7 < 169 ? M / 7 : 169; const char *why = "";
    if (dsv41_plan_step(&Q, M, f) || dsv41_append_draft_rows(&Q, M, b, 6 * b) || dsv41_plan_check(&Q, &A, &why)) { CHECK(0, "%s: plan of %u rows: %s", name, M, why); return; }
    uint32_t i = 0; while (i < Q.n && !((int)Q.l[i].kernel == k && (round < 0 || Q.l[i].round == round))) ++i;
    if (i == Q.n) { CHECK(0, "%s is not in the plan of %u rows", name, M); return; }
    Q.l[i].M = (uint16_t)(rows + 1); if (k == K_ROUTER) Q.l[i].M = 2049;
    const int r = dsv41_plan_check(&Q, &A, &why);
    CHECK(r == (int)i + 1 && (strstr(why, "M above the kernel limit") || strstr(why, "unexpected M")), "%s with %u rows is not refused: rc %d %s", name, Q.l[i].M, r, why);
    if (r == (int)i + 1) printf("refused: %s with %u rows (%s)\n", name, Q.l[i].M, why);
}
int main(void) {
    unsigned plans = 0, wob = 0, wide = 0, top = 0; const char *why = "";
    CHECK(!dsv41_arena_init(&A, PL_MAX_M_BIG, dsv41_moe_tasks_bound(PL_MAX_M_BIG)), "arena");
    CHECK(dsv41_arena_init(&B, PL_MAX_M_BIG + 1, dsv41_moe_tasks_bound(PL_MAX_M_BIG + 1)) == -1, "an arena above the limit");
    CHECK(A.size[B_DTBOX] >= 8ull * (768 + 2 * 4 * PL_MAX_M_BIG + 5 * 2 * 4 * 192), "mailbox of the top exchange");
    CHECK(A.size[B_COUNTERS] >= KC_GEMM_BIG + 3072ull * up(PL_MAX_M_BIG, 96) && KC_SEAM_BIG + 4 * up(PL_MAX_M_BIG, 4) <= KC_GEMM_BIG, "counters");
    for (int on = 0; on < 2; ++on) { switches(on);
        for (uint32_t M = 97; M <= PL_MAX_M_BIG; M += M < 260 ? 1 : M % 128 == 127 || M % 128 == 0 ? 1 : 128 - M % 128 > 31 ? 31 : 127 - M % 128)
            for (int kind = 0; kind < 3; ++kind) {   /* prefill, prefill with a seed append, verifies with prefill rows behind them */
                const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | (kind < 2 ? PL_MID_PREFILL : 0), b = M / 7 < 169 ? M / 7 : 169, v = 6 * b < M ? 6 * b : M;
                int rc = dsv41_plan_step(&P, M, f);
                if (!rc && kind) rc = dsv41_append_draft_rows(&P, M, kind == 1 ? (M < 170 ? M : 170) : b, kind == 1 ? 0 : v);
                if (!rc) rc = dsv41_plan_check(&P, &A, &why);
                CHECK(!rc, "M %u kind %d switches %d: rc %d %s", M, kind, on, rc, why); if (rc) continue;
                ++plans;
                if (M <= 1024) { mix(&P.n, sizeof P.n); mix(P.l, sizeof P.l[0] * P.n); }
                for (uint32_t i = 0; i < P.n; ++i) { const Dsv41Launch *l = &P.l[i];
                    for (unsigned t = 0; t < sizeof T / sizeof *T; ++t) if (T[t].k == (int)l->kernel) {
                        const uint32_t want = l->g_g * up(l->g_n, T[t].cols) * up(l->M, T[t].rows) * T[t].groups;
                        l->kernel == K_GEMM_WOB_128X160 ? ++wob : ++wide;
                        CHECK(l->grid_wgs == want && l->cluster == T[t].groups && l->M >= T[t].min_m, "%s at %u rows: %u groups in clusters of %u, %u needed", dsv41_kernels[l->kernel].blob, l->M, l->grid_wgs, l->cluster, want); }
                    for (unsigned t = 0; t < sizeof G / sizeof *G; ++t) if (G[t].k == (int)l->kernel && l->M > G[t].rows) CHECK(0, "%s at %u rows, its limit is %u", dsv41_kernels[l->kernel].blob, l->M, G[t].rows);
                    if (l->kernel == K_TOP_EXCHANGE && !l->round && l->M > 1024) ++top; }
            } }
    refused(K_GEMM_ENG_256, -1, 1024, 1024, "wide Engram GEMM"); refused(K_GEMM_WOB_128X160, -1, PL_MAX_M_BIG, PL_MAX_M_BIG, "WO_B 128x160"); refused(K_ADVANCE, -1, 1024, PL_MAX_M_BIG, "advance");
    refused(K_TOP_EXCHANGE, 0, PL_MAX_M_BIG, PL_MAX_M_BIG, "top exchange, target"); refused(K_TOP_EXCHANGE, 5, 192, PL_MAX_M_BIG, "top exchange, draft"); refused(K_BASE, -1, 960, PL_MAX_M_BIG, "draft head"); refused(K_ROUTER, -1, 2048, PL_MAX_M_BIG, "router v3");
    CHECK(wob && wide, "the wide kernels were not planned"); CHECK((PL_MAX_M_BIG > 1024) == (top > 0), "target exchange above 1,024 rows: %u", top);
    printf("ROWS_HASH %016llx\n", (unsigned long long)h);
    printf("%s limit %u rows: %u plans, %u WO_B 128x160, %u other wide GEMMs, %u exchanges above 1,024 rows; arena %.0f MB\n", bad ? "ROWS2K_FAIL" : "ROWS2K_OK", PL_MAX_M_BIG, plans, wob, wide, top, (double)A.total / 1e6);
    return bad != 0;
}
