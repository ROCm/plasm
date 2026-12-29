/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU checks for K_GEMM_TDM5 (DSV41_GEMM_TDM5): default byte-identity, M=17..96 dispatch,
 * compact ws kernarg binding (ws_n32k4 == NULL), conflict refusal with DSV41_GEMM_TDM,
 * and negative validation/kernarg guards. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "dsv41_kargs.h"
#include "dsv41_kargs_abi.h"
#include "dsv41_step_plan.h"
#include "dsv41_ws_n32k4.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 30) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static Dsv41Plan P0, P1;
static Dsv41Arena A;
static uint8_t KBUF[2 * 1024 * 1024];
static uint32_t KOFF[PL_MAX_LAUNCH], KGRID[PL_MAX_LAUNCH];

static uint32_t cdiv(uint32_t a, uint32_t b) { return (a + b - 1u) / b; }

static void setup_bind(Dsv41Bind *b, Dsv41WRef W[PL_LAYERS + 4][W_COUNT], uint8_t *dummy) {
    memset(b, 0, sizeof *b);
    const uint64_t d = (uint64_t)(uintptr_t)dummy;
    for (int L = 0; L < PL_LAYERS + 4; ++L) {
        for (int w = 0; w < W_COUNT; ++w) {
            const uint64_t base = d + (uint64_t)(L * W_COUNT + w) * 256ull;
            W[L][w] = (Dsv41WRef){base, base + 64, base + 128, base + 192};
        }
    }
    b->rank = 2;
    b->w = (const Dsv41WRef (*)[W_COUNT])W;
    b->ws_n32k4 = NULL; /* explicitly NULL: TDM5 must read native compact ws */
    for (int L = 0; L < PL_LAYERS; ++L) {
        b->pool[L].swa_kv = d + 1024;
        b->pool[L].swa_sc = d + 2048;
        b->pool[L].comp_kv = d + 3072;
        b->pool[L].comp_sc = d + 4096;
        b->pool[L].prev_v = d + 5120;
        b->pool[L].prev_g = d + 6144;
    }
    for (int i = 0; i < B_COUNT; ++i) b->ext[i] = d + 8192 + (uint64_t)i * 64ull;
    for (int r = 0; r < 4; ++r) b->arena_va[r] = d + 32768 + (uint64_t)r * 4096ull;
    b->rot[0] = d + 4096;
    b->rot[1] = d + 4608;
    b->zero_stream = d + 4096;
    b->first_coef = d + 4096;
}

int main(void) {
    const char *why = "";
    const uint32_t ms[] = {1, 6, 16, 17, 24, 32, 33, 42, 64, 65, 77, 96};
    const size_t nms = sizeof ms / sizeof *ms;
    const uint32_t fl_epi = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED;
    const uint32_t fl_noepi = PL_FUSE_ZERO | PL_FUSE_MOE;

    /* 1. Default off + invalid mask refusals */
    CHECK(dsv41_gemm_tdm5_mask() == 0, "default mask not 0");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(-1) == -1 && dsv41_gemm_tdm5_mask() == 0, "mask -1 accepted");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(4) == -1 && dsv41_gemm_tdm5_mask() == 0, "mask 4 accepted");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(15) == -1 && dsv41_gemm_tdm5_mask() == 0, "mask 15 accepted");

    /* 2. Conflict refusal with DSV41_GEMM_TDM in both orders + non-overlapping coexistence */
    CHECK(dsv41_kernels_use_gemm_tdm_mask(1) == 0, "tdm mask 1");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(2) == -2 && dsv41_gemm_tdm5_mask() == 0, "WQKV_A conflict not refused");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(3) == -2 && dsv41_gemm_tdm5_mask() == 0, "both conflict not refused");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(1) == 0, "disjoint WO_A + WQKV_A rejected");
    CHECK(dsv41_kernels_use_gemm_tdm_mask(4) == -1 && dsv41_gemm_tdm_mask() == 0, "reverse WO_A conflict not refused");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(0) == 0, "reset tdm5");
    CHECK(dsv41_kernels_use_gemm_tdm_mask(4) == 0, "tdm mask 4");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(1) == -2 && dsv41_gemm_tdm5_mask() == 0, "WO_A conflict not refused");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(2) == 0, "disjoint WQKV_A + WO_A rejected");
    CHECK(dsv41_kernels_use_gemm_tdm_mask(10) == 0, "disjoint WQ_B+WO_B with WQKV_A rejected");
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(3) == 0, "disjoint WQ_B+WO_B with WO_A+WQKV_A rejected");
    CHECK(dsv41_kernels_use_gemm_tdm_mask(0) == 0 && dsv41_kernels_use_gemm_tdm5_mask(0) == 0, "reset both");

    /* 3. Off state produces byte-identical plans and zero K_GEMM_TDM5 launches */
    CHECK(dsv41_arena_init(&A, PL_MAX_M, dsv41_moe_tasks_bound(PL_MAX_M)) == 0, "arena init");
    for (size_t mi = 0; mi < nms; ++mi) {
        const uint32_t M = ms[mi];
        CHECK(dsv41_plan_step(&P0, M, fl_epi) == 0, "plan off M=%u", M);
        CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "check off M=%u (%s)", M, why);
        for (uint32_t i = 0; i < P0.n; ++i) CHECK(P0.l[i].kernel != K_GEMM_TDM5, "off emitted TDM5 M=%u", M);
        CHECK(dsv41_kernels_use_gemm_tdm5_mask(3) == 0 && dsv41_kernels_use_gemm_tdm5_mask(0) == 0, "toggle");
        CHECK(dsv41_plan_step(&P1, M, fl_epi) == 0, "plan off2 M=%u", M);
        CHECK(memcmp(&P0, &P1, sizeof P0) == 0, "off plan changed after toggle M=%u", M);
    }

    /* 4. Dispatch & kernarg checks for masks 1 (WO_A), 2 (WQKV_A), 3 (both) across M=1..96 */
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static uint8_t dummy[1 << 16];
    Dsv41Bind B;
    setup_bind(&B, W, dummy);

    for (int mask = 1; mask <= 3; ++mask) {
        CHECK(dsv41_kernels_use_gemm_tdm5_mask(mask) == 0, "set mask %d", mask);
        for (size_t mi = 0; mi < nms; ++mi) {
            const uint32_t M = ms[mi];
            const int in_range = (M >= PL_GEMM_TDM5_MIN_M && M <= PL_GEMM_TDM5_MAX_M);
            CHECK(dsv41_plan_step(&P0, M, fl_epi) == 0, "plan mask=%d M=%u", mask, M);
            CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "check mask=%d M=%u (%s)", mask, M, why);
            uint32_t n_woa = 0, n_wqkva = 0;
            for (uint32_t i = 0; i < P0.n; ++i) {
                const Dsv41Launch *l = &P0.l[i];
                if (l->kernel != K_GEMM_TDM5) continue;
                CHECK(in_range, "TDM5 out of M range: M=%u", M);
                CHECK(l->block == PL_GEMM_TDM5_BLOCK && l->lds == PL_GEMM_TDM5_LDS && l->g_ks == 1 && l->cluster == 0,
                      "TDM5 packet fields M=%u", M);
                if (l->wt == W_WO_A) {
                    ++n_woa;
                    CHECK((mask & 1) && l->epi == 2 && l->g_g == 2 && l->g_n == 1024 && l->g_kp == 4096,
                          "TDM5 WO_A fields M=%u", M);
                    CHECK(l->grid_wgs == 2u * (1024u / 32u) * cdiv(M, 32u), "TDM5 WO_A grid M=%u", M);
                } else if (l->wt == W_WQKV_A) {
                    ++n_wqkva;
                    CHECK((mask & 2) && l->epi == 0 && l->g_g == 1 && l->g_n == 1792 && l->g_kp == 5120,
                          "TDM5 WQKV_A fields M=%u", M);
                    CHECK(l->grid_wgs == (1792u / 32u) * cdiv(M, 32u), "TDM5 WQKV_A grid M=%u", M);
                } else {
                    CHECK(0, "TDM5 unexpected weight %u", l->wt);
                }
            }
            CHECK(n_woa == (in_range && (mask & 1) ? PL_LAYERS : 0u), "mask=%d M=%u n_woa=%u", mask, M, n_woa);
            CHECK(n_wqkva == (in_range && (mask & 2) ? PL_LAYERS : 0u), "mask=%d M=%u n_wqkva=%u", mask, M, n_wqkva);

            uint32_t unbuilt = 0;
            CHECK(dsv41_kargs_build(&P0, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) == 0,
                  "kargs mask=%d M=%u (%s)", mask, M, why);
            for (uint32_t i = 0; i < P0.n; ++i) {
                const Dsv41Launch *l = &P0.l[i];
                if (l->kernel != K_GEMM_TDM5) continue;
                GemmKargs ka;
                memcpy(&ka, KBUF + KOFF[i], sizeof ka);
                CHECK((uint64_t)(uintptr_t)ka.wp == W[l->wl][l->wt].a, "wp mismatch L=%u wt=%u", l->wl, l->wt);
                CHECK((uint64_t)(uintptr_t)ka.ws == W[l->wl][l->wt].b, "ws must be compact W[L][wt].b L=%u wt=%u", l->wl, l->wt);
                CHECK(ka.ws_g == (int64_t)(l->g_n / 32u) * (int64_t)(l->g_kp / 32u), "compact ws_g mismatch");
                CHECK(ka.kslices == 1 && ka.M == (int)M && ka.groups == (int)l->g_g, "kargs shape mismatch");
                CHECK(KGRID[i] == l->grid_wgs, "kgrid mismatch");
            }
        }
    }

    /* 5. Without PL_FUSE_EPI, WO_A does not emit TDM5 while WQKV_A still does */
    CHECK(dsv41_kernels_use_gemm_tdm5_mask(3) == 0, "set mask 3");
    CHECK(dsv41_plan_step(&P0, 42, fl_noepi) == 0 && dsv41_plan_check(&P0, &A, &why) == 0, "noepi M=42 (%s)", why);
    uint32_t noepi_woa = 0, noepi_wqkva = 0;
    for (uint32_t i = 0; i < P0.n; ++i) {
        if (P0.l[i].kernel != K_GEMM_TDM5) continue;
        if (P0.l[i].wt == W_WO_A) ++noepi_woa;
        if (P0.l[i].wt == W_WQKV_A) ++noepi_wqkva;
    }
    CHECK(noepi_woa == 0 && noepi_wqkva == PL_LAYERS, "noepi counts woa=%u wqkva=%u", noepi_woa, noepi_wqkva);

    /* 6. Negative plan_check mutations on K_GEMM_TDM5 */
    CHECK(dsv41_plan_step(&P0, 42, fl_epi) == 0, "plan M=42");
    int idx = -1;
    for (uint32_t i = 0; i < P0.n; ++i) if (P0.l[i].kernel == K_GEMM_TDM5 && P0.l[i].wt == W_WO_A) { idx = (int)i; break; }
    CHECK(idx >= 0, "find WO_A TDM5");
    if (idx >= 0) {
        P1 = P0; P1.l[idx].lds += 16;
        CHECK(dsv41_plan_check(&P1, &A, &why) != 0, "bad lds accepted");
        P1 = P0; P1.l[idx].cluster = 2;
        CHECK(dsv41_plan_check(&P1, &A, &why) != 0, "cluster>0 accepted");
        P1 = P0; P1.l[idx].grid_wgs += 1;
        CHECK(dsv41_plan_check(&P1, &A, &why) != 0, "bad grid accepted");
        P1 = P0; P1.l[idx].epi = 0;
        CHECK(dsv41_plan_check(&P1, &A, &why) != 0, "WO_A epi=0 accepted");
        P1 = P0; P1.l[idx].M = 16;
        CHECK(dsv41_plan_check(&P1, &A, &why) != 0, "M=16 accepted");
    }

    CHECK(dsv41_kernels_use_gemm_tdm5_mask(0) == 0, "cleanup");
    printf("GEMM_TDM5_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
}
