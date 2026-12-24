// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* CPU checks for DSV41_C64: off = the usual plan, on = the listed kernel, grid and arguments per weight and M,
 * and dsv41_plan_check refuses a launch outside the range of its image. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "dsv41_kargs.h"
#include "dsv41_kargs_abi.h"
#include "dsv41_step_plan.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 30) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static Dsv41Plan P0, P1;
static Dsv41Arena A;
static uint8_t KBUF[4 * 1024 * 1024];
static uint32_t KOFF[PL_MAX_LAUNCH], KGRID[PL_MAX_LAUNCH];
static Dsv41DraftInputs D;
static uint32_t up(uint32_t a, uint32_t b) { return (a + b - 1u) / b; }

/* The dispatch, written down independently of the planner table: tile m x n, cluster, epilogue. */
typedef struct { int wt; uint32_t lo, hi; const char *stem; uint32_t g, n, mt, nt, cm, cn, epi; } Want;
static const Want want[] = {
    {W_WQKV_A,  97,  256, "v3_k1_m32n64_c1x1",       1, 1792,  32,  64, 1, 1, 0},
    {W_WQKV_A, 257,  384, "v5_m32n64_k512_c1x1_nb3_nt", 1, 1792, 32, 64, 1, 1, 0},
    {W_COMP,    97,  256, "v3_k1_m32n64_c1x1",       0,  512,  32,  64, 1, 1, 0},
    {W_COMP,   257,  384, "v3_k1_m32n64_c3x2_nb3",   0,  512,  32,  64, 3, 2, 0},
    {W_WQ_B,    97,  256, "v5_m64n64_c1x1_nb3_nt",   1,    0,  64,  64, 1, 1, 3},
    {W_WQ_B,   257,  384, "v5_m64n128_c1x1_nb3_nt",  1,    0,  64, 128, 1, 1, 3},
    {W_WO_A,    97,  256, "v3_k1_m32n64_c3x2_nb5",   0,    0,  32,  64, 3, 2, 2},
    {W_WO_A,   257,  384, "v3_k1_m32n64_c3x2_nb3",   0,    0,  32,  64, 3, 2, 2},
    {W_WO_B,    97,  256, "v3_k1_m32n64_c3x2_nb3",   1, 5120,  32,  64, 3, 2, 1},
    {W_WO_B,   257,  384, "v5_m64n64_c1x1_nb3_nt",   1, 5120,  64,  64, 1, 1, 1},
    {W_SH_GU,   97,  384, "v3_sh_gu_swiglu",         1, 1152,  32,  64, 1, 1, 0},
    {W_SH_DN,   97,  384, "v3_m64n64_k128",          1, 5120,  64,  64, 1, 1, 0},
    {W_DPROJ,   97,  512, "v3_k16_m32n128",          1, 5120,  32, 128, 1, 1, 0},
    {W_DPROJ,  513, 1024, "wk_m64n128_c4x2",         1, 5120,  64, 128, 4, 2, 0},
    {W_DKV,     97,  256, "v3_k1_m32n64_c1x1",       1, 1536,  32,  64, 1, 1, 0},
    {W_DKV,    257,  384, "v5_m32n64_k512_c1x1_nb3_nt", 1, 1536, 32, 64, 1, 1, 0},
    {W_ENG_WKV, 97,  512, "bigm_m128n224_b6",        1,    0, 128, 224, 0, 2, 0},
};
static const Want *want_of(int wt, uint32_t M) {
    for (size_t i = 0; i < sizeof want / sizeof *want; ++i) if (want[i].wt == wt && M >= want[i].lo && M <= want[i].hi) return want + i;
    return NULL;
}

static void setup_bind(Dsv41Bind *b, Dsv41WRef W[PL_LAYERS + 4][W_COUNT]) {
    const uint64_t d = UINT64_C(0x100000000);
    memset(b, 0, sizeof *b);
    for (int L = 0; L < PL_LAYERS + 4; ++L)
        for (int w = 0; w < W_COUNT; ++w) {
            const uint64_t v = d + (uint64_t)(L * W_COUNT + w) * 0x1000000u;
            W[L][w] = (Dsv41WRef){v, v + 64, v + 128, v + 192};
        }
    b->rank = 2;
    b->w = (const Dsv41WRef (*)[W_COUNT])W;
    for (int L = 0; L < PL_LAYERS; ++L) b->pool[L] = (Dsv41Pool){d, d + 64, d + 128, d + 192, d + 256, d + 320};
    for (int i = 0; i < B_COUNT; ++i) b->ext[i] = UINT64_C(0x900000000000) + (uint64_t)i * 0x1000000u;
    for (int r = 0; r < 4; ++r) b->arena_va[r] = UINT64_C(0x600000000000) + (uint64_t)r * UINT64_C(0x1000000000);
    b->rot[0] = b->rot[1] = d + 4096;
    b->draft = &D;
    D.capacity = 16384;
    for (int i = 0; i < 3; ++i) { D.kv[i] = d + 0x2000000u * (uint64_t)i; D.ks[i] = D.kv[i] + 0x1000000u; }
    D.weights = (Dsv41DraftWeights){(void *)0x10000, (void *)0x20000, (void *)0x30000, (void *)0x40000, (void *)0x50000, (void *)0x60000, (void *)0x70000};
}

static int plan(Dsv41Plan *p, uint32_t M, uint32_t flags) {
    if (dsv41_plan_step(p, M, flags)) return -1;
    D.batch = M < 24u * DSV41_DRAFT_MAX ? up(M, 24) : DSV41_DRAFT_MAX;
    return dsv41_append_draft(p, M, D.batch, 1);
}

static void check_on(uint32_t M, uint32_t flags, const Dsv41Bind *B) {
    const char *why = "";
    uint32_t unbuilt = 0, seen[W_COUNT] = {0};
    CHECK(!plan(&P1, M, flags), "plan M=%u flags=%u", M, flags);
    CHECK(!dsv41_plan_check(&P1, &A, &why), "plan_check M=%u flags=%u: %s", M, flags, why);
    CHECK(!dsv41_kargs_build(&P1, &A, B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why), "kargs M=%u: %s", M, why);
    for (uint32_t i = 0; i < P1.n; ++i) {
        const Dsv41Launch *l = &P1.l[i];
        const int v = dsv41_launch_c64(l);
        if (v >= 0) CHECK(l->block == dsv41_c64_blobs[v].block && l->lds == dsv41_c64_blobs[v].lds, "M=%u image %d block or LDS", M, v);
        if (l->wt == W_NONE || !l->g_g) continue;
        const Want *w = l->kernel == K_ATTN || l->kernel == K_ATTN_INV ? NULL : want_of(l->wt, l->M);
        if (w && w->epi && !(flags & PL_FUSE_EPI)) w = NULL;
        CHECK(!!w == dsv41_kernel_is_c64_gemm(l->kernel), "M=%u weight %u runs kernel %u", l->M, l->wt, l->kernel);
        if (!w || !dsv41_kernel_is_c64_gemm(l->kernel)) continue;
        seen[l->wt]++;
        const uint32_t cm = w->cm ? w->cm : up(l->M, w->mt), cl = cm * w->cn, n = w->n ? w->n : l->g_n;
        CHECK(strstr(dsv41_kernels[l->kernel].blob, w->stem) != NULL, "M=%u weight %u: %s", l->M, l->wt, dsv41_kernels[l->kernel].blob);
        CHECK((!w->g || l->g_g == w->g) && l->g_n == n && l->epi == w->epi && l->g_ks == 1, "M=%u weight %u shape", l->M, l->wt);
        CHECK(l->cluster == (cl > 1 ? cl : 0) && l->grid_wgs == l->g_g * up(l->M, w->mt * cm) * up(n, w->nt * w->cn) * cl,
              "M=%u weight %u grid %u cluster %u", l->M, l->wt, l->grid_wgs, l->cluster);
        GemmKargs k;
        memcpy(&k, KBUF + KOFF[i], sizeof k);
        CHECK(k.M == (int)l->M && k.N == (int)l->g_n && k.Kp == (int)l->g_kp && k.epi.mode == (int)w->epi, "M=%u weight %u arguments", l->M, l->wt);
        if (l->wt == W_SH_GU) {
            CHECK(!k.y && (uintptr_t)k.epi.q == dsv41_buf_va(&A, B, B->rank, B_SH_ACT) && k.epi.q_ld == 640 && k.epi.qs_ld == 20, "SH_GU arguments");
            CHECK(i + 1 < P1.n && P1.l[i + 1].kernel != K_SWIGLU, "M=%u SwiGLU after its GEMM", M);
        }
        for (int t = 0; t < 9; ++t) {
            Dsv41Launch x = *l;
            if (t == 0) x.M = w->lo - 1;
            if (t == 1) x.M = w->hi + 1;
            if (t == 2) x.epi = (uint8_t)(l->epi == 1 ? 0 : 1);
            if (t == 3) x.lamport_slot = (uint16_t)(l->epi == 1 ? 0xFFFF : 0);
            if (t == 4) x.cluster = (uint16_t)(l->cluster + 1);
            if (t == 5) x.grid_wgs++;
            if (t == 6) x.lds += 512;
            if (t == 7) x.g_kp += 512;
            if (t == 8) x.wt = W_INDEX_Q;
            CHECK(!dsv41_c64_gemm_ok(&x), "M=%u weight %u change %d accepted", M, l->wt, t);
        }
    }
    if (M > PL_MAX_M && M <= PL_C64_MAX_M)
        for (size_t i = 0; i < sizeof want / sizeof *want; ++i)
            if (want[i].wt != W_DPROJ && want[i].wt != W_DKV && (!want[i].epi || (flags & PL_FUSE_EPI)))
                CHECK(seen[want[i].wt], "M=%u: no launch for weight %d", M, want[i].wt);
}

static void reject(uint32_t i, const Dsv41Launch *x, const char *msg) {
    const char *why = "accepted";
    const Dsv41Launch keep = P1.l[i];
    P1.l[i] = *x;
    CHECK(dsv41_plan_check(&P1, &A, &why) && strstr(why, msg), "want \"%s\", got \"%s\"", msg, why);
    P1.l[i] = keep;
}

int main(void) {
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static const uint32_t ms[] = {1, 6, 42, 64, 65, 96, 97, 98, 128, 129, 160, 192, 193, 256, 257, 320, 321, 383, 384, 385, 512, 513, 1000, 1024};
    static const uint32_t fl[] = {PL_MID_PREFILL, PL_FUSE_ZERO | PL_FUSE_EPI | PL_MID_PREFILL,
                                  PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED | PL_MID_PREFILL};
    Dsv41Bind B;
    setup_bind(&B, W);
    for (int big = 0; big < 2; ++big) {
        dsv41_kernels_use_gu_big(big); dsv41_kernels_use_dn_big(big); dsv41_kernels_use_router_v3(big);
        dsv41_kernels_use_seam_tg4c(big); dsv41_kernels_use_gemm_big2d(big);
        for (size_t f = 0; f < sizeof fl / sizeof *fl; ++f)
            for (size_t i = 0; i < sizeof ms / sizeof *ms; ++i) {
                if ((fl[f] & PL_FUSE_SHARED) && ms[i] > PL_MAX_M) continue;   /* the engine plans big steps without it */
                dsv41_kernels_use_c64(0);
                CHECK(!dsv41_arena_init(&A, 1024u, dsv41_moe_tasks_bound(1024u)) && !A.size[B_SEL_SYNC] && !A.size[B_SEL_PAIRS], "arena, off");
                CHECK(!plan(&P0, ms[i], fl[f]), "plan M=%u, off", ms[i]);
                for (uint32_t j = 0; j < P0.n; ++j)
                    CHECK(!dsv41_kernel_is_c64_gemm(P0.l[j].kernel) && P0.l[j].kernel != K_SELECT2 && dsv41_launch_c64(&P0.l[j]) < 0, "M=%u launch %u, off", ms[i], j);
                dsv41_kernels_use_c64(1);
                CHECK(!dsv41_arena_init(&A, 1024u, dsv41_moe_tasks_bound(1024u)) && A.size[B_SEL_SYNC] == 768ull * 576 && A.size[B_SEL_PAIRS] == 768ull * 49152, "arena, on");
                check_on(ms[i], fl[f], &B);
                dsv41_kernels_use_c64(0);
                CHECK(!plan(&P1, ms[i], fl[f]) && P0.n == P1.n && !memcmp(P0.l, P1.l, P0.n * sizeof P0.l[0]), "M=%u: plan after on and off", ms[i]);
            }
    }
    /* other images: which launch, and the block, LDS and grid checks */
    static const struct { int k, layer; uint32_t M; int image; } v[] = {
        {K_ROUTER, 5, 97, C64_ROUTER_TARGET}, {K_ROUTER, 5, 384, C64_ROUTER_TARGET}, {K_ROUTER, 5, 385, -1}, {K_ROUTER, 5, 96, -1},
        {K_ROUTER, 41, 79, -1}, {K_ROUTER, 41, 80, C64_ROUTER_DRAFT}, {K_ROUTER, 41, 320, C64_ROUTER_DRAFT}, {K_ROUTER, 41, 321, -1},
        {K_HC_SEAM, 5, 64, -1}, {K_HC_SEAM, 5, 65, C64_SEAM}, {K_HC_SEAM, 5, 384, C64_SEAM}, {K_HC_SEAM, 5, 385, -1},
        {K_HEAD, 40, 96, -1}, {K_HEAD, 40, 384, C64_HEAD}, {K_HEAD, 40, 385, -1}, {K_BASE, 43, 320, C64_BASE}, {K_BASE, 43, 321, -1},
        {K_MOE_GU, 5, 96, -1}, {K_MOE_GU, 5, 256, C64_GU_256}, {K_MOE_GU, 5, 257, C64_GU_384}, {K_MOE_GU, 5, 385, C64_GU_BIG},
        {K_MOE_DN, 5, 96, -1}, {K_MOE_DN, 5, 97, C64_DN}, {K_ATTN_INV, 5, 42, C64_ATTN_INV}, {K_CSA2, 2, 42, C64_CSA2},
        {K_INDEX_IQW, 2, 96, -1}, {K_INDEX_IQW, 2, 97, C64_IQW}, {K_INDEX_KEY, 2, 6, C64_INDEX_KEY}, {K_DUAL_QKV, 2, 6, C64_DUAL_QKV},
    };
    dsv41_kernels_use_c64(1);
    for (size_t i = 0; i < sizeof v / sizeof *v; ++i) {
        const Dsv41Launch l = {.kernel = (uint16_t)v[i].k, .layer = (uint16_t)v[i].layer, .M = v[i].M};
        CHECK(dsv41_launch_c64(&l) == v[i].image, "kernel %d layer %d M=%u: image %d", v[i].k, v[i].layer, v[i].M, dsv41_launch_c64(&l));
    }
    dsv41_kernels_use_kv4(1);
    CHECK(dsv41_launch_c64(&(Dsv41Launch){.kernel = K_CSA2, .layer = 2, .M = 42}) < 0, "KV4 CSA2");
    CHECK(dsv41_launch_c64(&(Dsv41Launch){.kernel = K_ATTN_INV, .layer = 5, .M = 42}) < 0, "KV4 attention");
    dsv41_kernels_use_kv4(0);
    CHECK(!dsv41_plan_step(&P1, 192, fl[1]), "plan M=192");
    for (uint32_t i = 0; i < P1.n; ++i) {
        const Dsv41Launch *l = &P1.l[i];
        Dsv41Launch x = *l;
        if (l->layer > 2 && l->kernel != K_HEAD) continue;
        if (dsv41_launch_c64(l) >= 0) { x.lds ^= 4; reject(i, &x, "c64 block or LDS"); x = *l; }
        if (l->kernel == K_ROUTER) { x.grid_wgs--; reject(i, &x, "router grid"); }
        if (l->kernel == K_HEAD) { x.grid_wgs--; reject(i, &x, "head grid"); }
        if (dsv41_kernel_is_c64_gemm(l->kernel)) { x.grid_wgs++; reject(i, &x, "gemm_c64"); }
    }
    dsv41_kernels_use_c64(0);
    const char *why = "";
    CHECK(dsv41_plan_check(&P1, &A, &why), "plan of the switch accepted with the switch off");
    printf("C64_PLAN_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
}
