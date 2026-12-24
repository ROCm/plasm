/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU checks for K_GEMM_C512_0..3 (DSV41_GEMM_C512) and K_GEMM_ENG_128/256 (DSV41_ENGRAM_BIGM):
 * default byte-identity, mid-M gap bits (32/64), M=128..1024 dispatch (WQ_B capped <=512),
 * Engram LDS M=384..512/513..1024 dispatch, compact ws kernarg binding (ws_n32k4 == NULL),
 * cluster packet shapes, and negative guards. */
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
    b->ws_n32k4 = NULL; /* native compact ws only */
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
}

static int expect_c512_slot(int wt, uint32_t M, int mask, uint32_t flags) {
    if (wt == W_SH_GU && (mask & 32) && M >= 33u && M <= 128u) return 0;
    if (wt == W_WO_B  && (mask & 64) && (flags & PL_FUSE_EPI) && M >= 65u && M <= 128u) return 0;
    if (M < 128u || M > 1024u) return -1;
    if (wt == W_WO_A)   return ((mask & 1)  && (flags & PL_FUSE_EPI)) ? (M <= 512u ? 0 : 1) : -1;
    if (wt == W_WQKV_A) return  (mask & 2)                             ? (M <= 512u ? 0 : 2) : -1;
    if (wt == W_SH_GU)  return  (mask & 4)                             ? (M <= 512u ? 0 : 2) : -1;
    if (wt == W_WQ_B)   return ((mask & 8)  && (flags & PL_FUSE_EPI) && M <= 512u) ? (M <= 128u ? 0 : M <= 256u ? 1 : 3) : -1;
    if (wt == W_WO_B)   return ((mask & 16) && (flags & PL_FUSE_EPI)) ? (M <= 128u ? 0 : M <= 256u ? 1 : 3) : -1;
    return -1;
}

int main(void) {
    const char *why = "";
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static uint8_t dummy[1 << 16];
    Dsv41Bind B;
    setup_bind(&B, W, dummy);

    /* 1. Default off */
    CHECK(dsv41_gemm_c512_mask() == 0, "default c512 mask not 0");
    CHECK(dsv41_engram_bigm_enabled() == 0, "default engram_bigm not 0");

    /* 2. Invalid masks rejected and leave mask 0 */
    CHECK(dsv41_kernels_use_gemm_c512_mask(-1) == -1 && dsv41_gemm_c512_mask() == 0, "mask -1 accepted");
    CHECK(dsv41_kernels_use_gemm_c512_mask(128) == -1 && dsv41_gemm_c512_mask() == 0, "mask 128 accepted");
    CHECK(dsv41_kernels_use_gemm_c512_mask(1024) == -1 && dsv41_gemm_c512_mask() == 0, "mask 1024 accepted");

    const uint32_t f_fused  = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_MID_PREFILL;
    const uint32_t f_c16    = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED;
    const uint32_t f_nofuse = PL_FUSE_ZERO | PL_FUSE_MOE | PL_MID_PREFILL;
    CHECK(dsv41_arena_init(&A, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena_init");
    dsv41_kernels_use_gemm_big2d(1);
    dsv41_kernels_use_gemm_k4_mask(31);
    dsv41_kernels_set_gemm_k4_wide(1024u);

    /* 3. Off state produces byte-identical plans and zero K_GEMM_C512_* / K_GEMM_ENG_* launches */
    const uint32_t off_ms[] = {42u, 96u, 128u, 384u, 512u, 1024u};
    for (size_t mi = 0; mi < sizeof off_ms / sizeof *off_ms; ++mi) {
        const uint32_t M = off_ms[mi];
        CHECK(dsv41_plan_step(&P0, M, f_fused) == 0, "plan off M=%u", M);
        CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "plan_check off M=%u (%s)", M, why);
        CHECK(dsv41_kernels_use_gemm_c512_mask(0) == 0, "mask 0");
        dsv41_kernels_use_engram_bigm(0);
        CHECK(dsv41_plan_step(&P1, M, f_fused) == 0, "plan off2 M=%u", M);
        CHECK(memcmp(&P0, &P1, sizeof P0) == 0, "off plan not byte-identical M=%u", M);
        for (uint32_t i = 0; i < P0.n; ++i) {
            CHECK(!dsv41_kernel_is_c512(P0.l[i].kernel), "off emitted c512 M=%u", M);
            CHECK(!dsv41_kernel_is_engram_bigm(P0.l[i].kernel), "off emitted engram_bigm M=%u", M);
        }
    }

    /* 4. Independent mid-M gap bits (32 = SH_GU M 33..128, 64 = WO_B M 65..128) without c512 bits */
    CHECK(dsv41_kernels_use_gemm_c512_mask(32 | 64) == 0, "mask 96");
    const uint32_t mid_ms[] = {32u, 33u, 42u, 64u, 65u, 96u, 112u, 128u, 129u, 384u};
    for (size_t mi = 0; mi < sizeof mid_ms / sizeof *mid_ms; ++mi) {
        const uint32_t M = mid_ms[mi];
        const uint32_t fl = M <= 96u ? (PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE) : f_fused;
        CHECK(dsv41_plan_step(&P0, M, fl) == 0, "plan mid M=%u", M);
        CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "plan_check mid M=%u (%s)", M, why);
        uint32_t sh_c = 0, wob_c = 0, other_c = 0;
        for (uint32_t i = 0; i < P0.n; ++i) {
            const Dsv41Launch *l = &P0.l[i];
            if (!dsv41_kernel_is_c512(l->kernel)) continue;
            CHECK(l->kernel == K_GEMM_C512_0, "mid emitted slot %d at M=%u", l->kernel - K_GEMM_C512_0, M);
            if (l->wt == W_SH_GU) ++sh_c;
            else if (l->wt == W_WO_B) ++wob_c;
            else ++other_c;
        }
        CHECK(other_c == 0, "mid emitted non-gap wt at M=%u", M);
        CHECK(sh_c  == ((M >= 33u && M <= 128u) ? PL_LAYERS : 0u), "mid M=%u sh_c=%u", M, sh_c);
        CHECK(wob_c == ((M >= 65u && M <= 128u) ? PL_LAYERS : 0u), "mid M=%u wob_c=%u", M, wob_c);
        uint32_t unbuilt = 0;
        CHECK(dsv41_kargs_build(&P0, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) == 0,
              "kargs mid M=%u (%s)", M, why);
    }
    /* c16 with PL_FUSE_SHARED on: WO_B M=96 uses c512_0 while W_SH_GU is fused inside K_MOE_GU_SH */
    CHECK(dsv41_kernels_use_gemm_c512_mask(64) == 0, "mask 64");
    CHECK(dsv41_plan_step(&P0, 96u, f_c16) == 0, "plan c16 M=96");
    CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "plan_check c16 M=96 (%s)", why);
    uint32_t c16_wob = 0;
    for (uint32_t i = 0; i < P0.n; ++i)
        if (dsv41_kernel_is_c512(P0.l[i].kernel)) { CHECK(P0.l[i].wt == W_WO_B && P0.l[i].kernel == K_GEMM_C512_0, "c16 M=96 bad"); ++c16_wob; }
    CHECK(c16_wob == PL_LAYERS, "c16 M=96 wob=%u", c16_wob);

    /* 5. Full mask 127 across M=127, 128, 192, 256, 384, 512, 513, 768, 1024 (WQ_B capped <= 512!) */
    static const uint32_t C_MT[4]  = {32u, 64u, 64u, 128u};
    static const uint32_t C_NT[4]  = {64u, 128u, 128u, 128u};
    static const uint32_t C_CM[4]  = {4u, 4u, 4u, 4u};
    static const uint32_t C_CN[4]  = {2u, 2u, 1u, 2u};
    static const uint32_t C_LDS[4] = {PL_GEMM_C512_LDS_32, PL_GEMM_C512_LDS_64, PL_GEMM_C512_LDS_64, PL_GEMM_C512_LDS_128};

    CHECK(dsv41_kernels_use_gemm_c512_mask(127) == 0, "mask 127");
    const uint32_t sweep_ms[] = {127u, 128u, 192u, 256u, 384u, 512u, 513u, 768u, 1024u};
    for (size_t mi = 0; mi < sizeof sweep_ms / sizeof *sweep_ms; ++mi) {
        const uint32_t M = sweep_ms[mi];
        CHECK(dsv41_plan_step(&P0, M, f_fused) == 0, "plan M=%u", M);
        CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "plan_check M=%u (%s)", M, why);
        uint32_t wqb_c512 = 0, wqb_big2d = 0;
        for (uint32_t i = 0; i < P0.n; ++i) {
            const Dsv41Launch *l = &P0.l[i];
            const int want = expect_c512_slot(l->wt, M, 127, f_fused);
            if (l->wt == W_WO_A || l->wt == W_WQKV_A || l->wt == W_SH_GU || l->wt == W_WQ_B || l->wt == W_WO_B) {
                if (want >= 0) {
                    CHECK(l->kernel == K_GEMM_C512_0 + want, "M=%u wt=%d got k=%d want c512_%d", M, l->wt, l->kernel, want);
                    CHECK(l->block == PL_GEMM_C512_BLOCK && l->lds == C_LDS[want] && l->cluster == C_CM[want] * C_CN[want],
                          "M=%u wt=%d pkt mismatch", M, l->wt);
                    const uint32_t wg = l->g_g * cdiv(M, C_MT[want] * C_CM[want]) * (l->g_n / (C_NT[want] * C_CN[want])) * (C_CM[want] * C_CN[want]);
                    CHECK(l->grid_wgs == wg, "M=%u wt=%d grid=%u want=%u", M, l->wt, l->grid_wgs, wg);
                } else {
                    CHECK(!dsv41_kernel_is_c512(l->kernel), "M=%u wt=%d unexpected c512", M, l->wt);
                }
            }
            if (l->wt == W_WQ_B) {
                if (dsv41_kernel_is_c512(l->kernel)) ++wqb_c512;
                else if (l->kernel == K_GEMM_M6) ++wqb_big2d;
            }
        }
        if (M >= 128u && M <= 512u) CHECK(wqb_c512 == PL_LAYERS && wqb_big2d == 0, "WQ_B M=%u c512=%u", M, wqb_c512);
        if (M > 512u) CHECK(wqb_c512 == 0 && wqb_big2d == PL_LAYERS, "WQ_B M=%u big2d=%u c512=%u", M, wqb_big2d, wqb_c512);
        uint32_t unbuilt = 0;
        CHECK(dsv41_kargs_build(&P0, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) == 0,
              "kargs_build M=%u (%s)", M, why);
    }

    /* 6. Independent DSV41_ENGRAM_BIGM=1 (with c512=0 and with c512=127) across M=383, 384, 512, 513, 768, 1024 */
    CHECK(dsv41_kernels_use_gemm_c512_mask(0) == 0, "c512 off");
    dsv41_kernels_use_engram_bigm(1);
    CHECK(dsv41_engram_bigm_enabled() == 1, "engram_bigm on");
    const uint32_t eng_ms[] = {383u, 384u, 385u, 512u, 513u, 768u, 1024u};
    for (size_t mi = 0; mi < sizeof eng_ms / sizeof *eng_ms; ++mi) {
        const uint32_t M = eng_ms[mi];
        CHECK(dsv41_plan_step(&P0, M, f_fused) == 0, "plan eng M=%u", M);
        CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "plan_check eng M=%u (%s)", M, why);
        uint32_t e128 = 0, e256 = 0, eold = 0;
        for (uint32_t i = 0; i < P0.n; ++i) {
            const Dsv41Launch *l = &P0.l[i];
            if (l->wt != W_ENG_WKV) continue;
            if (l->kernel == K_GEMM_ENG_128) {
                ++e128;
                const uint32_t cl = 2u * cdiv(M, 128u);
                CHECK(l->cluster == cl && l->grid_wgs == 31u * cl && l->lds == PL_ENG_BIGM_LDS_128 && l->block == 128u,
                      "eng128 M=%u pkt", M);
            } else if (l->kernel == K_GEMM_ENG_256) {
                ++e256;
                const uint32_t cl = 2u * cdiv(M, 256u);
                CHECK(l->cluster == cl && l->grid_wgs == 31u * cl && l->lds == PL_ENG_BIGM_LDS_256 && l->block == 128u,
                      "eng256 M=%u pkt", M);
            } else {
                ++eold;
            }
        }
        if (M < 384u)       CHECK(e128 == 0 && e256 == 0 && eold == 2u, "eng M=%u %u/%u/%u", M, e128, e256, eold);
        else if (M <= 512u) CHECK(e128 == 2u && e256 == 0 && eold == 0, "eng M=%u %u/%u/%u", M, e128, e256, eold);
        else                CHECK(e128 == 0 && e256 == 2u && eold == 0, "eng M=%u %u/%u/%u", M, e128, e256, eold);
        uint32_t unbuilt = 0;
        CHECK(dsv41_kargs_build(&P0, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) == 0,
              "kargs_build eng M=%u (%s)", M, why);
    }

    /* 7. Without PL_FUSE_EPI: only plain bits (2, 4, 32) emit c512 */
    dsv41_kernels_use_engram_bigm(0);
    CHECK(dsv41_kernels_use_gemm_c512_mask(2 | 4 | 32) == 0, "mask plain");
    CHECK(dsv41_plan_step(&P0, 384u, f_nofuse) == 0, "plan M=384 nofuse");
    CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "plan_check M=384 nofuse (%s)", why);
    uint32_t c_nf = 0;
    for (uint32_t i = 0; i < P0.n; ++i)
        if (dsv41_kernel_is_c512(P0.l[i].kernel)) {
            CHECK(P0.l[i].wt == W_WQKV_A || P0.l[i].wt == W_SH_GU, "nofuse fused wt=%d", P0.l[i].wt);
            ++c_nf;
        }
    CHECK(c_nf == 2u * PL_LAYERS, "nofuse count=%u", c_nf);

    /* 8. Negative plan_check & kargs_build mutations for both c512 and engram_bigm */
    CHECK(dsv41_kernels_use_gemm_c512_mask(127) == 0, "mask 127");
    dsv41_kernels_use_engram_bigm(1);
    CHECK(dsv41_plan_step(&P0, 512u, f_fused) == 0, "plan M=512 mut");
    int idx_c = -1, idx_e = -1;
    for (uint32_t i = 0; i < P0.n; ++i) {
        if (idx_c < 0 && P0.l[i].kernel == K_GEMM_C512_0) idx_c = (int)i;
        if (idx_e < 0 && P0.l[i].kernel == K_GEMM_ENG_128) idx_e = (int)i;
    }
    CHECK(idx_c >= 0 && idx_e >= 0, "found c512=%d eng=%d", idx_c, idx_e);
    if (idx_c >= 0) {
        Dsv41Plan Pm = P0; Pm.l[idx_c].cluster = 4;
        CHECK(dsv41_plan_check(&Pm, &A, &why) != 0, "bad c512 cluster accepted");
        uint32_t unbuilt = 0;
        CHECK(dsv41_kargs_build(&Pm, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) != 0, "bad c512 kargs cluster accepted");
        Pm = P0; Pm.l[idx_c].g_ks = 2;
        CHECK(dsv41_plan_check(&Pm, &A, &why) != 0, "bad c512 ks accepted");
    }
    if (idx_e >= 0) {
        Dsv41Plan Pm = P0; Pm.l[idx_e].cluster = 6;
        CHECK(dsv41_plan_check(&Pm, &A, &why) != 0, "bad eng cluster accepted");
        uint32_t unbuilt = 0;
        CHECK(dsv41_kargs_build(&Pm, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) != 0, "bad eng kargs cluster accepted");
        Pm = P0; Pm.l[idx_e].epi = 1;
        CHECK(dsv41_plan_check(&Pm, &A, &why) != 0, "bad eng epi accepted");
    }

    /* 9. Independent DSV41_GEMM_WOB_128X160=1 (M 513..1024, c4x2 only, both standalone and with c512=127) */
    CHECK(dsv41_wob_128x160_enabled() == 0, "wob160 default off");
    dsv41_kernels_use_engram_bigm(0);
    dsv41_kernels_use_wob_128x160(1);
    CHECK(dsv41_wob_128x160_enabled() == 1, "wob160 on");
    for (int cm = 0; cm <= 127; cm += 127) {
        CHECK(dsv41_kernels_use_gemm_c512_mask(cm) == 0, "wob160 cm=%d", cm);
        const uint32_t wms[] = {512u, 513u, 640u, 768u, 900u, 1024u};
        for (size_t mi = 0; mi < sizeof wms / sizeof *wms; ++mi) {
            const uint32_t M = wms[mi];
            CHECK(dsv41_plan_step(&P0, M, f_fused) == 0, "wob160 plan M=%u cm=%d", M, cm);
            CHECK(dsv41_plan_check(&P0, &A, &why) == 0, "wob160 plan_check M=%u cm=%d (%s)", M, cm, why);
            uint32_t nw = 0;
            for (uint32_t i = 0; i < P0.n; ++i) {
                const Dsv41Launch *l = &P0.l[i];
                if (l->kernel == K_GEMM_WOB_128X160) {
                    ++nw;
                    CHECK(l->wt == W_WO_B && l->epi == 1u && l->block == 128u && l->cluster == 8u &&
                          l->grid_wgs == 256u && l->lds == PL_WOB_128X160_LDS && l->lamport_slot < PL_LAMPORT_SLOTS,
                          "wob160 pkt M=%u", M);
                }
            }
            CHECK(nw == (M >= 513u ? PL_LAYERS : 0u), "wob160 M=%u cm=%d count=%u", M, cm, nw);
            uint32_t unbuilt = 0;
            CHECK(dsv41_kargs_build(&P0, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) == 0,
                  "wob160 kargs M=%u cm=%d (%s)", M, cm, why);
        }
        /* Without PL_FUSE_EPI: wob160 never emits */
        CHECK(dsv41_plan_step(&P0, 1024u, f_nofuse) == 0, "wob160 nofuse plan");
        for (uint32_t i = 0; i < P0.n; ++i) CHECK(P0.l[i].kernel != K_GEMM_WOB_128X160, "wob160 emitted without epi");
    }
    /* Negative mutations for K_GEMM_WOB_128X160 */
    CHECK(dsv41_plan_step(&P0, 1024u, f_fused) == 0, "wob160 mut plan");
    int idx_w = -1;
    for (uint32_t i = 0; i < P0.n; ++i) if (P0.l[i].kernel == K_GEMM_WOB_128X160) { idx_w = (int)i; break; }
    CHECK(idx_w >= 0, "found wob160");
    if (idx_w >= 0) {
        Dsv41Plan Pm = P0; Pm.l[idx_w].cluster = 4;
        CHECK(dsv41_plan_check(&Pm, &A, &why) != 0, "bad wob160 cluster accepted");
        uint32_t unbuilt = 0;
        CHECK(dsv41_kargs_build(&Pm, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) != 0, "bad wob160 kargs cluster accepted");
        Pm = P0; Pm.l[idx_w].M = 512u;
        CHECK(dsv41_plan_check(&Pm, &A, &why) != 0, "bad wob160 M=512 accepted");
        CHECK(dsv41_kargs_build(&Pm, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) != 0, "bad wob160 kargs M=512 accepted");
        Pm = P0; Pm.l[idx_w].grid_wgs = 320u;
        CHECK(dsv41_plan_check(&Pm, &A, &why) != 0, "bad wob160 grid accepted");
        CHECK(dsv41_kargs_build(&Pm, &A, &B, KBUF, sizeof KBUF, KOFF, KGRID, &unbuilt, &why) != 0, "bad wob160 kargs grid accepted");
    }
    dsv41_kernels_use_wob_128x160(0);

    printf("TEST_GEMM_C512_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
}
