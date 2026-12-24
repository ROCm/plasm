/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * n32k4 weight scales and the K_GEMM_TDM build table (DSV41_GEMM_TDM): layout round trip, plan, kernargs, refusals.
 * CPU only. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "dsv41_kargs.h"
#include "dsv41_kargs_abi.h"
#include "dsv41_ws_n32k4.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 20) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static const struct { int wt; uint32_t G, N, Kp; uint8_t epi; } SH[4] = {
    {W_WQKV_A, 1, 1792, 5120, 0}, {W_WQ_B, 1, 8192, 1280, 3}, {W_WO_A, 2, 1024, 4096, 2}, {W_WO_B, 1, 5120, 2048, 1}};

/* ---- layout: every (g, n, k) reads its compact byte at the address the header documents */
static void layout(void) {
    for (int s = 0; s < 4; ++s) {
        const uint32_t G = SH[s].G, N = SH[s].N, Kp = SH[s].Kp;
        const size_t cb = (size_t)G * (N / 32) * (Kp / 32), eb = cb * 32;
        uint8_t *c = malloc(cb), *e = malloc(eb), *e2 = malloc(eb), *seen = calloc(eb, 1);
        for (size_t i = 0; i < cb; ++i) c[i] = (uint8_t)((i * 2654435761u) >> 24);
        ws_n32k4_expand(c, e, G * (N / 32), Kp);
        size_t bad = 0, cover = 0;
        for (uint32_t g = 0; g < G; ++g) for (uint32_t n = 0; n < N; ++n) for (uint32_t k = 0; k < Kp; k += 32) {
            const size_t a = (size_t)g * ws_n32k4_group_stride(N, Kp) + (size_t)(n / 32) * Kp + (k / 128) * 128 + (n % 32) * 4 + (k % 128) / 32;
            bad += a >= eb || e[a] != c[(size_t)g * (N / 32) * (Kp / 32) + (n / 32) * (Kp / 32) + k / 32];
            if (a < eb && !seen[a]) { seen[a] = 1; ++cover; }
        }
        CHECK(!bad && cover == eb, "layout wt %d: %zu bad, %zu of %zu bytes covered", SH[s].wt, bad, cover, eb);
        /* split tensors: a part at compact offset o lands at 32 * o (WQKV_A: 40 + 16 blocks; the groups of WO_A) */
        const uint32_t cut = SH[s].wt == W_WQKV_A ? 40 : N / 32 / (G == 1 ? 2 : 1), all = G * (N / 32);
        memset(e2, 0xEE, eb);
        ws_n32k4_expand(c + (size_t)cut * (Kp / 32), e2 + (size_t)cut * (Kp / 32) * 32, all - cut, Kp);
        ws_n32k4_expand(c, e2, cut, Kp);
        CHECK(!memcmp(e, e2, eb), "layout wt %d: expansion in two parts differs", SH[s].wt);
        CHECK(ws_n32k4_slot(SH[s].wt) == s, "slot of weight %d", SH[s].wt);
        printf("layout wt %d: G %u N %u K %u, %zu -> %zu bytes, group stride %llu PASS\n", SH[s].wt, G, N, Kp, cb, eb,
               (unsigned long long)ws_n32k4_group_stride(N, Kp));
        free(c); free(e); free(e2); free(seen);
    }
    for (int w = 0; w < W_COUNT; ++w)
        CHECK((ws_n32k4_slot(w) >= 0) == (w == W_WQKV_A || w == W_WQ_B || w == W_WO_A || w == W_WO_B), "slot of weight %d", w);
}

static Dsv41Plan P0, P1, Q;
static Dsv41Arena A;
static Dsv41Bind B;
static Dsv41WRef W[44][W_COUNT];
static uint64_t E[44][4];
static Dsv41DraftInputs X;
static uint8_t K0[1 << 20], K1[1 << 20];
static uint32_t O0[PL_MAX_LAUNCH], O1[PL_MAX_LAUNCH], G0[PL_MAX_LAUNCH], G1[PL_MAX_LAUNCH];

static void setup(void) {
    B.w = (const Dsv41WRef (*)[W_COUNT])W;
    B.rank = 1; X.capacity = 16384;
    B.rot[0] = 0xa00000000; B.rot[1] = 0xb00000000;
    B.first_coef = 0xd00000000; B.zero_stream = 0xd10000000;
    for (int j = 0; j < 4; ++j) B.arena_va[j] = 0x100000000ull * (uint64_t)(1 + j);
    for (int j = 1; j < B_COUNT; ++j) B.ext[j] = 0x1000000000ull * (uint64_t)(1 + j);
    for (int l = 0; l < 44; ++l) {
        for (int j = 0; j < W_COUNT; ++j) {
            const uint64_t v = 0x30000000000ull + (uint64_t)(l * W_COUNT + j) * 0x10000000;
            W[l][j] = (Dsv41WRef){v, v + 64, v + 128, v + 192};
        }
        for (int s = 0; s < 4; ++s) E[l][s] = 0x70000000000ull + (uint64_t)(l * 4 + s) * 0x100000;
    }
    for (int i = 0; i < 3; ++i) { X.kv[i] = 0xc00000000ull + 0x2000000ull * (uint64_t)i; X.ks[i] = X.kv[i] + 0x1000000; }
    for (int c = 0; c < 3; ++c) { B.csr[c].indptr_extend = 0x900000000; B.csr[c].indices_extend = 0x900010000; B.csr[c].total_tokens = 8192; }
    X.weights = (Dsv41DraftWeights){(void *)0x10000, (void *)0x20000, (void *)0x30000, (void *)0x40000, (void *)0x50000, (void *)0x60000, (void *)0x70000, 0};
}

static int slot_on(int mask, int wt) { const int s = ws_n32k4_slot(wt); return s >= 0 && ((mask >> s) & 1); }
static int is_gemm(int k) {
    return (k >= K_GEMM_M1 && k <= K_GEMM_M6) || k == K_GEMM_M32 || k == K_GEMM_K4 || k == K_GEMM_K8 || k == K_GEMM_K16 || dsv41_kernel_is_tdm(k);
}

/* The plan with the mask against the plan without it: the same launches (zero launches aside) and kernargs, except
 * the selected GEMMs. Those change packet, ks, ws and ws_g and nothing else. Returns the selected launches. */
static int compare(int mask, uint32_t M, uint32_t flags, uint32_t batch) {
    const char *why = "";
    uint32_t ub;
    int n = 0;
    dsv41_kernels_use_gemm_tdm_mask(0);
    if (dsv41_plan_step(&P0, M, flags) || (batch && dsv41_append_draft(&P0, M, batch, 0))) { CHECK(0, "plan off M=%u", M); return 0; }
    CHECK(!dsv41_plan_check(&P0, &A, &why), "check off M=%u: %s", M, why);
    B.ws_n32k4 = 0;
    CHECK(!dsv41_kargs_build(&P0, &A, &B, K0, sizeof K0, O0, G0, &ub, &why), "kargs off M=%u: %s", M, why);
    CHECK(!dsv41_kernels_use_gemm_tdm_mask(mask), "mask %d refused", mask);
    if (dsv41_plan_step(&P1, M, flags) || (batch && dsv41_append_draft(&P1, M, batch, 0))) { CHECK(0, "plan on M=%u", M); return 0; }
    CHECK(!dsv41_plan_check(&P1, &A, &why), "check mask %d M=%u flags %u: %s", mask, M, flags, why);
    B.ws_n32k4 = (const uint64_t (*)[4])E;
    if (dsv41_kargs_build(&P1, &A, &B, K1, sizeof K1, O1, G1, &ub, &why)) { CHECK(0, "kargs mask %d M=%u: %s", mask, M, why); return 0; }
    uint32_t i = 0, j = 0;
    for (;; ++i, ++j) {
        while (i < P0.n && P0.l[i].kernel == K_ZERO) ++i;
        while (j < P1.n && P1.l[j].kernel == K_ZERO) ++j;
        if (i >= P0.n || j >= P1.n) break;
        const Dsv41Launch *a = &P0.l[i], *b = &P1.l[j];
        const int want = is_gemm(a->kernel) && slot_on(mask, a->wt) && b->M >= 17 && b->M <= (a->wt == W_WO_B ? 64u : 96u) && (a->wt == W_WQKV_A || (flags & PL_FUSE_EPI));
        CHECK(dsv41_kernel_is_tdm(b->kernel) == want, "mask %d M=%u launch %u wt %d: selected %d, want %d", mask, M, j, a->wt, !want, want);
        if (!want) {
            const uint32_t ks = dsv41_kernels[b->kernel].karg_size;
            CHECK(!memcmp(a, b, sizeof *a) && !memcmp(K0 + O0[i], K1 + O1[j], ks) && G0[i] == G1[j], "mask %d M=%u: unselected launch %u changed", mask, M, j);
            continue;
        }
        ++n;
        const Dsv41GemmTdm *t = &dsv41_gemm_tdm[b->kernel - K_GEMM_TDM0];
        const int s = ws_n32k4_slot(b->wt);
        const uint32_t cl = t->cluster > 1 ? t->cluster : 1, gr = SH[s].G * (SH[s].N / t->n_tile) * ((b->M + t->m_tile - 1) / t->m_tile) * cl;
        CHECK(b->grid_wgs == gr && G1[j] == gr && gr % cl == 0 && b->block == t->block && b->lds == t->lds && b->cluster == (cl > 1 ? cl : 0) &&
              b->g_ks == 1 && !b->acc && b->epi == SH[s].epi, "mask %d M=%u wt %d packet", mask, M, b->wt);
        Dsv41Launch c = *b;   /* buffers, slot, zero flags and shape as in the other build */
        c.kernel = a->kernel; c.grid_wgs = a->grid_wgs; c.block = a->block; c.lds = a->lds; c.cluster = a->cluster; c.g_ks = a->g_ks; c.acc = a->acc;
        CHECK(!memcmp(&c, a, sizeof c), "mask %d M=%u wt %d: plan row differs beyond the packet", mask, M, b->wt);
        GemmKargs x, y;
        memcpy(&x, K0 + O0[i], sizeof x); memcpy(&y, K1 + O1[j], sizeof y);
        CHECK((uint64_t)(uintptr_t)y.ws == E[b->wl][s] && y.ws_g == (long long)(SH[s].N / 32) * SH[s].Kp && y.kslices == 1, "mask %d M=%u wt %d ws / ws_g / ks", mask, M, b->wt);
        CHECK((uint64_t)(uintptr_t)x.ws == W[b->wl][b->wt].b && x.ws_g == (long long)(SH[s].N / 32) * (SH[s].Kp / 32), "compact ws wt %d", b->wt);
        y.ws = x.ws; y.ws_g = x.ws_g; y.kslices = x.kslices;
        CHECK(!memcmp(&x, &y, sizeof x), "mask %d M=%u wt %d: kernargs differ beyond ws, ws_g, ks", mask, M, b->wt);
    }
    while (i < P0.n && P0.l[i].kernel == K_ZERO) ++i;
    while (j < P1.n && P1.l[j].kernel == K_ZERO) ++j;
    CHECK(i == P0.n && j == P1.n, "mask %d M=%u: launch lists differ in length", mask, M);
    return n;
}

static int first_tdm(int wt) {
    for (uint32_t i = 0; i < Q.n; ++i) if (dsv41_kernel_is_tdm(Q.l[i].kernel) && Q.l[i].wt == wt) return (int)i;
    return -1;
}
static void reject(const char *what, const char *want) {
    const char *why = "accepted";
    const int r = dsv41_plan_check(&Q, &A, &why);
    CHECK(r && !strcmp(why, want), "%s: %s", what, why);
    printf("refused: %-34s (%s)\n", what, why);
    Q = P1;
}
static void bad_table(const char *what, const Dsv41GemmTdm *t) {
    const char *why = "accepted";
    CHECK(dsv41_gemm_tdm_check(t, &why) == -1, "%s: %s", what, why);
    printf("refused: %-34s (%s)\n", what, why);
}

int main(void) {
    const char *why = "";
    uint32_t ub;
    layout();
    setup();
    CHECK(!dsv41_gemm_tdm_check(dsv41_gemm_tdm, &why), "table: %s", why);
    for (int i = 0; i < PL_TDM_ROWS; ++i) CHECK(!dsv41_kernels[K_GEMM_TDM0 + i].blob, "row %d named in the kernel table by default", i);
    CHECK(!dsv41_gemm_tdm_mask(), "mask not 0 by default");
    dsv41_arena_init(&A, PL_MAX_M, dsv41_moe_tasks_bound(PL_MAX_M));
    int sel = 0;
    for (int mask = 0; mask <= 15; ++mask)
        for (uint32_t fl = 0; fl <= 15; ++fl) {
            if ((fl & PL_FUSE_SHARED) && !(fl & PL_FUSE_MOE)) continue;
            for (uint32_t M = 1; M <= PL_MAX_M; ++M) sel += compare(mask, M, fl, 0);
        }
    printf("plan and kernargs, masks 0..15, M 1..96: %d selected launches\n", sel);
    CHECK(sel > 0, "nothing selected");
    /* the same on top of the M32X64 / K4 builds: the table wins, the other weights keep them */
    dsv41_kernels_use_gemm_m32_mask(7); dsv41_kernels_use_gemm_k4_mask(15); dsv41_kernels_set_gemm_mid_min(32);
    for (int mask = 1; mask <= 15; ++mask) for (uint32_t M = 16; M <= PL_MAX_M; M += 8) compare(mask, M, 7, 0);
    /* what the server can select, with every other dense GEMM switch on: each start of the M32X64 / K4 builds, every M */
    dsv41_kernels_use_gemm_k4_mask(31); dsv41_kernels_set_gemm_k4_wide(384); dsv41_kernels_use_gemm_k8_mask(31);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_kernels_use_woa_ks1(1);
    int won = 0;
    for (int mask = 2; mask <= PL_TDM_BUILT; mask += mask == 2 ? 6 : 2)
        for (uint32_t mm = 32; mm < PL_MAX_M; mm += 16) {
            dsv41_kernels_set_gemm_mid_min(mm);
            for (uint32_t M = 1; M <= PL_MAX_M; ++M) {
                const int c = compare(mask, M, 7, 0), want = (mask & 2 && M >= 17 ? 40 : 0) + (mask & 8 && M >= 17 && M <= 64 ? 40 : 0);
                CHECK(c == want, "mask %d mid_min %u M=%u: %d table launches, want %d", mask, mm, M, c, want);
                won += c;
            }
        }
    printf("masks 2, 8, 10 over M32X64 / K4 from M 33, 49, 65, 81: %d table launches\n", won);
    dsv41_kernels_set_gemm_k4_wide(0); dsv41_kernels_use_gemm_k8_mask(0); dsv41_kernels_use_gemm_m16_inreg(0); dsv41_kernels_use_woa_ks1(0);
    dsv41_kernels_use_gemm_k4_mask(15); dsv41_kernels_set_gemm_mid_min(32);
    /* WO_B switches back to K4 above 64, even when the other TDM bits stay active. */
    for (int mask = 8; mask <= 15; ++mask) {
        for (uint32_t m = 64; m <= 65; ++m) {
            compare(mask, m, 7, 0);
            unsigned hits = 0;
            for (uint32_t j = 0; j < P1.n; ++j) {
                const Dsv41Launch *l = &P1.l[j];
                if (l->wt != W_WO_B || !is_gemm(l->kernel)) continue;
                ++hits;
                CHECK(m == 64 ? dsv41_kernel_is_tdm(l->kernel) : l->kernel == K_GEMM_K4, "WO_B boundary M=%u", m);
            }
            CHECK(hits == 40, "WO_B count M=%u", m);
        }
    }
    dsv41_kernels_use_gemm_m32_mask(0); dsv41_kernels_use_gemm_k4_mask(0); dsv41_kernels_set_gemm_mid_min(PL_GEMM_MID_MIN_M);
    /* DSpark steps: the draft layers 40..42 have 5 x batch rows of their own */
    B.draft = &X;
    int dr = 0;
    for (uint32_t b = 1; b <= 16; ++b) { X.batch = b; dr += compare(15, 6 * b, 7, b); }
    for (uint32_t i = 0; i < P1.n; ++i) if (P1.l[i].layer >= 40 && dsv41_kernel_is_tdm(P1.l[i].kernel)) CHECK(P1.l[i].M == 80, "draft M");
    printf("DSpark steps, 1..16 runs: %d selected launches\n", dr);
    B.draft = 0;
    /* big steps never use the table */
    dsv41_arena_init(&A, PL_MAX_M_BIG, dsv41_moe_tasks_bound(PL_MAX_M_BIG));
    CHECK(compare(15, 97, 7 | PL_MID_PREFILL, 0) == 0 && compare(15, 1024, 7 | PL_MID_PREFILL, 0) == 0, "table used above 96 rows");
    dsv41_arena_init(&A, PL_MAX_M, dsv41_moe_tasks_bound(PL_MAX_M));

    /* ---- refusals */
    compare(15, 64, 7, 0);
    Q = P1;
    int i = first_tdm(W_WQ_B);
    Q.l[i].cluster = 0;             reject("cluster dropped", "gemm_tdm block, LDS or cluster differs from the table");
    Q.l[i].grid_wgs -= 1;           reject("grid", "gemm_tdm grid mismatch");
    Q.l[i].block = 128;             reject("block", "gemm_tdm block, LDS or cluster differs from the table");
    Q.l[i].lds -= 4;                reject("LDS", "gemm_tdm block, LDS or cluster differs from the table");
    Q.l[i].M = 16;                  reject("M below the range", "gemm_tdm unexpected M, weight or disabled");
    Q.l[i].wt = W_WO_B;             reject("another weight", "gemm_tdm unexpected M, weight or disabled");
    Q.l[i].g_kp = 2048;             reject("K", "gemm_tdm shape, ks or layout flags");
    Q.l[i].epi = 2;                 reject("epilogue", "gemm_tdm epilogue differs from its weight");
    /* the right packet on the wrong data */
    static const char io[] = "gemm_tdm buffers, weight layer, slot or zero flags";
    static const int wts[4] = {W_WQKV_A, W_WQ_B, W_WO_A, W_WO_B};
    Q.l[i].wl = 1;                  reject("weights of another layer", io);
    Q.l[i].rd[0] = B_XQ;            reject("WQ_B reads B_XQ", io);
    Q.l[i].epi_zero = 0;            reject("epilogue leaves its block dirty", io);
    for (int w = 0; w < 4; ++w) {
        i = first_tdm(wts[w]);
        int miss = 0, tried = 0;
#define BADIO(edit) do { const char *y = ""; edit; ++tried; miss += !dsv41_plan_check(&Q, &A, &y) || strcmp(y, io); Q = P1; } while (0)
        for (int j = 0; j < P1.l[i].n_rd; ++j) BADIO(Q.l[i].rd[j] = B_S0);
        for (int j = 0; j < P1.l[i].n_wr; ++j) BADIO(Q.l[i].wr[j] = B_S0);
        BADIO(--Q.l[i].n_rd); BADIO(--Q.l[i].n_wr);
        BADIO(Q.l[i].rd[Q.l[i].n_rd++] = B_XN); BADIO(Q.l[i].wr[Q.l[i].n_wr++] = B_S0);
        BADIO(Q.l[i].wl ^= 1); BADIO(Q.l[i].epi_zero ^= 1); BADIO(Q.l[i].zrd = 1); BADIO(Q.l[i].wt2 = W_SH8_GU);
        if (wts[w] == W_WO_B) BADIO(Q.l[i].lamport_slot = (uint16_t)((Q.l[i].lamport_slot + 1) % 3));
        else BADIO(Q.l[i].lamport_slot = 0);
        CHECK(!miss, "weight %d: %d of %d wrong bindings not refused", wts[w], miss, tried);
        printf("refused: weight %d, %d wrong buffers, layers, slots or flags\n", wts[w], tried);
    }
    i = first_tdm(W_WO_A);
    Q.l[i].g_g = 1;                 reject("one group of WO_A", "gemm_tdm shape, ks or layout flags");
    /* kernargs: no table, a hole in the table, a kernel that is off */
    B.ws_n32k4 = 0;
    CHECK(dsv41_kargs_build(&P1, &A, &B, K1, sizeof K1, O1, G1, &ub, &why) == -1 && !strcmp(why, "gemm_tdm launch without n32k4 weight scales"), "no scale table: %s", why);
    printf("refused: %-34s (%s)\n", "no n32k4 table", why);
    B.ws_n32k4 = (const uint64_t (*)[4])E;
    E[7][2] = 0; why = "";
    CHECK(dsv41_kargs_build(&P1, &A, &B, K1, sizeof K1, O1, G1, &ub, &why) == -1 && !strcmp(why, "gemm_tdm launch without n32k4 weight scales"), "hole at layer 7: %s", why);
    printf("refused: %-34s (%s)\n", "one weight not loaded", why);
    E[7][2] = 0x71000000000ull;
    CHECK(!dsv41_kargs_build(&P1, &A, &B, K1, sizeof K1, O1, G1, &ub, &why), "complete table refused: %s", why);
    CHECK(!dsv41_kernels_use_gemm_tdm_mask(0), "mask 0"); why = "";
    CHECK(dsv41_kargs_build(&P1, &A, &B, K1, sizeof K1, O1, G1, &ub, &why) == -1, "disabled kernel accepted");
    printf("refused: %-34s (%s)\n", "kernel off", why);
    CHECK(dsv41_plan_check(&P1, &A, &why), "plan of a disabled kernel accepted");
    /* masks: refused, and the table goes off */
    static const int badm[] = {16, 31, -1, 1 << 20};
    for (int k = 0; k < 4; ++k) {
        dsv41_kernels_use_gemm_tdm_mask(15);
        CHECK(dsv41_kernels_use_gemm_tdm_mask(badm[k]) == -1 && !dsv41_gemm_tdm_mask() && !dsv41_kernels[K_GEMM_TDM0].blob, "mask %d accepted", badm[k]);
    }
    printf("refused: masks 16, 31, -1, 1 << 20\n");
    /* table rows */
    Dsv41GemmTdm t[PL_TDM_ROWS];
#define T(what, edit) do { memcpy(t, dsv41_gemm_tdm, sizeof t); edit; bad_table(what, t); } while (0)
    T("row without a blob", t[0].blob = 0);
    T("weight without n32k4", t[0].wt = W_SH_GU);
    T("n_tile does not divide N", t[0].n_tile = 96);
    T("min_m 16", t[0].min_m = 16);
    T("max_m 97", t[1].max_m = 97);
    T("LDS above 320 KB", t[1].lds = 327684);
    T("block 0", t[2].block = 0);
    T("cluster 17", t[1].cluster = 17);
    T("overlap in M", (t[4] = t[0], t[4].min_m = 96));
    T("Lamport overlap on a cluster", (t[3].cluster = 4, t[3].lamport_overlap = 1));
    memcpy(t, dsv41_gemm_tdm, sizeof t);
    t[1].cluster = 16;
    CHECK(!dsv41_gemm_tdm_check(t, &why), "cluster 16 refused: %s", why);
    /* a bad table turns everything off before any shift by its slot (-1 here: test_gemm_tdm_san traps it) */
    for (int mask = 0; mask <= 15; mask += 15) {
        dsv41_kernels_use_gemm_tdm_mask(15);
        memcpy(t, dsv41_gemm_tdm, sizeof t); t[0].wt = W_SH_GU;
        int left = 0;
        const int rc = dsv41_gemm_tdm_apply(t, mask);
        for (int k = 0; k < PL_TDM_ROWS; ++k) left += dsv41_kernels[K_GEMM_TDM0 + k].blob != 0;
        CHECK(rc == -1 && !dsv41_gemm_tdm_mask() && !left, "bad table, mask %d: rc %d, mask %d, %d entries", mask, rc, dsv41_gemm_tdm_mask(), left);
    }
    printf("refused: bad table in the mask setter, all rows off\n");
    memcpy(t, dsv41_gemm_tdm, sizeof t);
    t[4] = t[0]; t[0].max_m = 48; t[4].min_m = 49;
    CHECK(!dsv41_gemm_tdm_check(t, &why), "two M ranges of one weight refused: %s", why);
    printf(fails ? "GEMM_TDM_FAIL (%d)\n" : "GEMM_TDM_OK\n", fails);
    return fails != 0;
}
