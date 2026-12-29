/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU checks of the DSv4.1 step planner: plan every M in 1..96, replay checks, kernel table vs blob
 * headers, launch histogram; mutations of the plan must be rejected.
 *   test_plan [blob_dir ...]
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "dsv41_step_plan.h"
#include "dsv41_rows.h"   /* DSV41_DRAFT_MAX (launch_big test) */

static const char *knames[K_COUNT] = {
    [K_MOE_MONO] = "moe_mono", [K_SELECT1] = "select1",
    [K_EMBED] = "embed", [K_AR_PUSH] = "ar_push", [K_HC_SEAM] = "hc_seam", [K_HC_POST] = "hc_post",
    [K_HC_MIX] = "hc_mix", [K_ENGRAM_GATHER] = "engram_gather", [K_ENGRAM_PREP] = "engram_prep",
    [K_ENGRAM_GATE] = "engram_gate", [K_GEMM_M1] = "gemm_m1", [K_GEMM_M2] = "gemm_m2", [K_GEMM_M4] = "gemm_m4",
    [K_GEMM_M6] = "gemm_m6", [K_COMP_PROJ] = "comp_proj", [K_DUAL_QKV] = "dual_qkv", [K_Q_ROPE] = "q_rope",
    [K_CSA2] = "csa2", [K_INDEX_KEY] = "index_key", [K_INDEX_IQW] = "index_iqw", [K_INDEX_H32] = "index_h32",
    [K_SELECT] = "select", [K_ATTN] = "attn", [K_INV_ROPE] = "inv_rope", [K_TO_MXFP8] = "to_mxfp8",
    [K_ROUTER] = "router", [K_ROUTER_M16] = "router_m16", [K_SWIGLU] = "swiglu", [K_MOE_GU] = "moe_gu",
    [K_MOE_DN] = "moe_dn", [K_HEAD] = "head48", [K_HEAD16] = "head16", [K_TOP_EXCHANGE] = "top_exchange",
    [K_TAP] = "tap", [K_ZERO] = "zero", [K_GEMM_C8] = "gemm_c8", [K_WQB_IN] = "wqb_in",
    [K_GEMM_C512_0] = "gemm_c512_0", [K_GEMM_C512_1] = "gemm_c512_1",
    [K_GEMM_C512_2] = "gemm_c512_2", [K_GEMM_C512_3] = "gemm_c512_3",
    [K_GEMM_ENG_128] = "gemm_eng_128", [K_GEMM_ENG_256] = "gemm_eng_256",
    [K_GEMM_WOB_128X160] = "gemm_wob_128x160",
    [K_GEMM_DPROJ_WK] = "gemm_dproj_wk", [K_GEMM_ENG_N224] = "gemm_eng_n224",
    [K_GEMM_V3_K1_C1X1] = "v3_k1_c1x1", [K_GEMM_V3_K1_WOA] = "v3_k1_woa",
    [K_GEMM_V3_K1_WOB] = "v3_k1_wob", [K_GEMM_V3_K1_WQB] = "v3_k1_wqb",
    [K_GEMM_V3_SH_DN] = "v3_sh_dn", [K_GEMM_V3_DPROJ] = "v3_dproj",
    [K_GEMM_V3_ENG] = "v3_eng", [K_GEMM_V3_SH_GU] = "v3_sh_gu",
    [K_GEMM_V5_M64N64] = "v5_m64n64", [K_GEMM_V5_M64N128] = "v5_m64n128",
    [K_GEMM_V5_M32N64] = "v5_m32n64"};

static Dsv41Plan P, Q;

static int expect_reject(const char *name, const Dsv41Arena *a, const char *want) {
    const char *why = "";
    int r = dsv41_plan_check(&Q, a, &why);
    int good = r && (!want || !strcmp(why, want));   /* want NULL: any rejection */
    printf("mutation %-34s %s (%s)\n", name, good ? "rejected PASS" : "FAIL", r ? why : "accepted");
    memcpy(&Q, &P, sizeof(P));
    return good;
}

static int find(const Dsv41Plan *p, int kernel, int nth) {
    for (uint32_t i = 0; i < p->n; ++i)
        if (p->l[i].kernel == kernel && nth-- == 0) return (int)i;
    return -1;
}

static int check_blobs(int argc, char **argv) {
    int ok = 1, seen = 0;
    for (int k = 0; k < K_COUNT; ++k) {
        const Dsv41KernelInfo *ki = &dsv41_kernels[k];
        if (!ki->blob) continue;
        for (int d = 1; d < argc; ++d) {
            char path[1024];
            snprintf(path, sizeof path, "%s/%s", argv[d], ki->blob);
            FILE *f = fopen(path, "rb");
            if (!f) continue;
            unsigned hdr[4] = {0};
            size_t n = fread(hdr, 4, 4, f);
            fclose(f);
            int good = n == 4 && hdr[0] == ki->lds && hdr[2] == ki->karg_size;
            printf("blob %-34s lds %6u/%6u karg %3u/%3u %s\n", ki->blob, hdr[0], ki->lds, hdr[2], ki->karg_size,
                   good ? "PASS" : "FAIL");
            ok &= good;
            seen++;
            break;
        }
    }
    printf("blob headers checked: %d\n", seen);
    return ok;
}

int main(int argc, char **argv) {
    int ok = 1;
    Dsv41Arena A;
    for (uint32_t flags = 0; flags <= (PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED); ++flags)
    for (uint32_t M = 1; M <= PL_MAX_M; ++M) {
        if ((flags & PL_FUSE_SHARED) && !(flags & PL_FUSE_MOE)) {
            if (M == 1 && dsv41_plan_step(&P, M, flags) == 0) { printf("flags=%u (shared without mode 3) accepted FAIL\n", flags); ok = 0; }
            continue;
        }
        const uint32_t P6 = M * 6, U = P6 < 384 ? P6 : 384, T = U + (P6 - U) / 16;
        Dsv41Arena a;
        if (T != dsv41_moe_tasks_bound(M) || dsv41_arena_init(&a, M, T)) { printf("arena M=%u FAIL\n", M); return 1; }
        if (!dsv41_arena_init(&a, M, T - 1)) { printf("arena M=%u max_tasks %u accepted FAIL\n", M, T - 1); ok = 0; }
        dsv41_arena_init(&a, M, T);
        int r = dsv41_plan_step(&P, M, flags);
        const char *why = "";
        int c = r ? -1 : dsv41_plan_check(&P, &a, &why);
        if (r || c) { printf("flags=%u M=%u plan=%d check=%d (%s) FAIL\n", flags, M, r, c, why); ok = 0; }
        if (M == 6 || M == 96) {
            unsigned hist[K_COUNT] = {0}, hooks = 0, dyn = 0;
            for (uint32_t i = 0; i < P.n; ++i) {
                hist[P.l[i].kernel]++;
                hooks += !dsv41_kernels[P.l[i].kernel].blob;
                dyn += P.l[i].grid_wgs == 0;
            }
            printf("flags=%u M=%-2u launches=%u all-reduces=%u (hooks not built: %u, context-sized grids: %u) arena=%.2f MB\n", flags,
                   M, P.n, P.n_allreduce, hooks, dyn, a.total / 1e6);
            for (int k = 0; k < K_COUNT; ++k)
                if (hist[k]) printf("   %-11s x%u%s\n", knames[k], hist[k], dsv41_kernels[k].blob ? "" : "  (hook)");
        }
        if (M == 96) A = a;
    }
    /* every launch of the M=96 plan: grids within limits, M tile right for GEMMs */
    dsv41_plan_step(&P, 96, 0);
    memcpy(&Q, &P, sizeof(P));
    /* mutations */
    int i;
    i = find(&Q, K_ZERO, 0);
    Q.l[i].kernel = K_EMBED;                                   /* drop the zero before split-K accumulate */
    ok &= expect_reject("no zero before split-K GEMM", &A, "accumulate into a buffer that is not zero");
    i = find(&Q, K_AR_PUSH, 3);
    Q.l[i].lamport_slot = Q.l[find(&Q, K_AR_PUSH, 2)].lamport_slot;
    Q.l[i].wr[0] = (uint8_t)(B_INBOX0 + Q.l[i].lamport_slot);
    ok &= expect_reject("consecutive pushes share a slot", &A, "Lamport slot reused by consecutive all-reduces");
    i = find(&Q, K_HC_SEAM, 5);
    Q.l[i].rd[1] = Q.l[i].wr[0];                               /* stream read = stream write */
    ok &= expect_reject("seam in place (no ping-pong)", &A, "read and write of one buffer");
    i = find(&Q, K_DUAL_QKV, 4);
    { Dsv41Launch t = Q.l[i]; Q.l[i] = Q.l[i - 1]; Q.l[i - 1] = t; }   /* swap with its producer GEMM */
    ok &= expect_reject("dual_qkv before its GEMM", &A, "read before write");
    i = find(&Q, K_ROUTER_M16, 0) >= 0 ? find(&Q, K_ROUTER_M16, 0) : find(&Q, K_ROUTER, 0);
    Q.l[i].kernel = K_ROUTER_M16;                              /* small router at M=96 */
    ok &= expect_reject("router_m16 at M=96", &A, "M above the kernel limit");
    i = find(&Q, K_HC_SEAM, 7);
    Q.l[i].lamport_slot = (uint16_t)((Q.l[i].lamport_slot + 1) % PL_LAMPORT_SLOTS);
    ok &= expect_reject("seam reads the wrong inbox slot", &A, "seam does not read its inbox slot");
    while (Q.n && Q.l[Q.n - 1].kernel != K_HC_SEAM) Q.n--;     /* cut before the final seam */
    Q.n--;
    ok &= expect_reject("final all-reduce never consumed", &A, "inbox slot pushed but never consumed");
    /* PL_FUSE_SHARED: no shared GEMM / swiglu launches; GU/DN grids cover the routed bound + ceil(M/16) */
    {
        const uint32_t F = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE;
        dsv41_plan_step(&P, 96, F);
        const uint32_t n0 = P.n;
        dsv41_plan_step(&P, 96, F | PL_FUSE_SHARED);
        unsigned sw = 0, gu = 0, dn = 0;
        for (uint32_t j = 0; j < P.n; ++j) {
            sw += P.l[j].kernel == K_SWIGLU; gu += P.l[j].kernel == K_MOE_GU_SH; dn += P.l[j].kernel == K_MOE_DN_SH;
            if (P.l[j].kernel == K_MOE_GU || P.l[j].kernel == K_MOE_DN) { printf("fuse-shared: plain MoE launch left FAIL\n"); ok = 0; break; }
        }
        printf("fuse-shared M=96: %u -> %u launches (%d), swiglu %u, GU_SH %u, DN_SH %u\n", n0, P.n, (int)P.n - (int)n0, sw, gu, dn);
        if (sw || gu != PL_LAYERS || dn != PL_LAYERS || n0 - P.n != 3 * PL_LAYERS) { printf("fuse-shared launch counts FAIL\n"); ok = 0; }
        memcpy(&Q, &P, sizeof(P));
        i = find(&Q, K_MOE_GU_SH, 5);
        Q.l[i].grid_wgs -= 18;                                 /* forgets one shared chunk */
        ok &= expect_reject("fuse-shared: GU grid misses a shared task", &A, "MoE grid does not match the task bound");
        dsv41_plan_step(&Q, 16, F | PL_FUSE_SHARED);
        i = find(&Q, K_MOE_DN_SH, 9);
        Q.l[i].lamport_slot = 0xFFFF; Q.l[i].n_wr = 1;           /* DN_SH M<=16 does not push */
        ok &= expect_reject("fuse-shared: DN_SH without its push", &A, NULL);
    }
    /* PL_SEED_HEAD: K_SEED_HEAD (grid 2020) + compact exchange for M > 16; the dense head16 at M <= 16 */
    {
        const uint32_t F = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_SEED_HEAD;
        int good = 1;
        for (uint32_t M = 1; M <= PL_MAX_M; ++M) {
            const char *w = "";
            if (dsv41_plan_step(&P, M, F) || dsv41_plan_check(&P, &A, &w) || dsv41_append_draft(&P, M, M < 16 ? M : 16, 1)) { good = 0; break; }
            const int hs = find(&P, K_SEED_HEAD, 0), h16 = find(&P, K_HEAD16, 0), x = find(&P, K_TOP_EXCHANGE, 0);
            good &= M > 16 ? hs >= 0 && P.l[hs].grid_wgs == 2020 && find(&P, K_HEAD, 0) < 0 && x >= 0 && P.l[x].epi == 1
                           : hs < 0 && h16 >= 0 && x >= 0 && P.l[x].epi == 0;
        }
        for (uint32_t M = 17; M <= PL_MAX_M; ++M) {
            const char *w = "";
            if (dsv41_plan_step(&P, M, F) || !dsv41_append_draft(&P, M, (M+5)/6, 0)) { good = 0; break; }
            const int x = find(&P, K_TOP_EXCHANGE, 0);
            if (x < 0) { good = 0; break; }
            P.l[x].epi = 0;
            if (!dsv41_plan_check(&P, &A, &w)) { good = 0; break; }
            if (dsv41_plan_step(&P, M, F & ~PL_SEED_HEAD)) { good = 0; break; }
            const int y = find(&P, K_TOP_EXCHANGE, 0);
            if (y < 0) { good = 0; break; }
            P.l[y].epi = 1;
            if (!dsv41_plan_check(&P, &A, &w)) { good = 0; break; }
        }
        printf("seed head plans M=1..96 (+ DSpark seed append): %s\n", good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* PL_FUSE_ZERO mutations */
    dsv41_plan_step(&P, 96, PL_FUSE_ZERO);
    memcpy(&Q, &P, sizeof(P));
    i = find(&Q, K_TO_MXFP8, 9);
    Q.l[i].zrd = 0;                                            /* consumer forgets to zero */
    ok &= expect_reject("fuse-zero: consumer keeps its input", &A, "accumulate into a buffer that is not zero");
    for (i = (int)Q.n - 1; i >= 0 && Q.l[i].kernel != K_AR_PUSH; --i) {}
    Q.l[i].zrd = 0;                                            /* last MoE push keeps its inputs */
    ok &= expect_reject("fuse-zero: last push keeps inputs", &A, "accumulator not zero at step end");
    memcpy(&Q, &P, sizeof(P));
    /* PL_FUSE_EPI mutations */
    dsv41_plan_step(&P, 96, PL_FUSE_ZERO | PL_FUSE_EPI);
    memcpy(&Q, &P, sizeof(P));
    for (i = 0; i < (int)Q.n && !(Q.l[i].lamport_slot != 0xFFFF && Q.l[i].kernel == K_GEMM_M6); ++i) {}
    Q.l[i].epi_zero = 0;                                       /* wo_b epilogue forgets zero_after */
    ok &= expect_reject("fuse-epi: wo_b push keeps its block", &A, "accumulate into a buffer that is not zero");
    for (i = 0; i < (int)Q.n && !(Q.l[i].lamport_slot != 0xFFFF && Q.l[i].kernel == K_GEMM_M6); ++i) {}
    Q.l[i].lamport_slot = Q.l[i + 1].lamport_slot;             /* epilogue pushes into the slot the seam reads next? */
    Q.l[i].wr[Q.l[i].n_wr - 1] = (uint8_t)(B_INBOX0 + (Q.l[i].lamport_slot + 1) % PL_LAMPORT_SLOTS);
    ok &= expect_reject("fuse-epi: push slot != seam slot", &A, "read before write");
    /* capacity and index guards */
    memcpy(&Q, &P, sizeof(P));
    { Dsv41Arena a1; dsv41_arena_init(&a1, 1, dsv41_moe_tasks_bound(1));
      ok &= expect_reject("M=96 plan on an M=1 arena", &a1, "M above the arena capacity"); }
    { Dsv41Arena at = A; at.max_tasks = dsv41_moe_tasks_bound(96) - 1;   /* hand-built arena, too few tasks */
      ok &= expect_reject("arena with max_tasks one short", &at, "MoE tasks above the arena capacity"); }
    i = find(&Q, K_MOE_GU, 3);
    Q.l[i].grid_wgs = 1;
    ok &= expect_reject("MoE GU grid 1", &A, "MoE grid does not match the task bound");
    memcpy(&Q, &P, sizeof(P));
    i = find(&Q, K_MOE_DN, 0);
    Q.l[i].grid_wgs -= 80;
    ok &= expect_reject("MoE DN grid one task short", &A, "MoE grid does not match the task bound");
    memcpy(&Q, &P, sizeof(P));
    Q.l[find(&Q, K_EMBED, 0)].kernel = K_COUNT;
    ok &= expect_reject("kernel id out of range", &A, "bad kernel id");
    memcpy(&Q, &P, sizeof(P));
    Q.l[find(&Q, K_HC_SEAM, 2)].lamport_slot = 7;
    ok &= expect_reject("Lamport slot out of range", &A, "bad Lamport slot");
    memcpy(&Q, &P, sizeof(P));
    Q.l[find(&Q, K_AR_PUSH, 1)].lamport_slot = 0xFFFF;        /* sentinel slot on a pusher */
    ok &= expect_reject("ar_push with the no-slot sentinel", &A, "push without a slot");
    memcpy(&Q, &P, sizeof(P));
    Q.n = PL_MAX_LAUNCH + 1;
    ok &= expect_reject("launch count above the table", &A, "launch count above PL_MAX_LAUNCH");
    /* big steps: mid-prefill chunks of up to PL_MAX_M_BIG rows (row slabs, router_big) */
    {
        Dsv41Arena B;
        const char *why = "";
        int bad = 0;
        const uint32_t BM = 1024, SL = dsv41_slabs(BM), bigf = PL_FUSE_ZERO | PL_FUSE_EPI | PL_MID_PREFILL;
        bad |= SL != 11 || dsv41_slabs(96) != 1 || dsv41_slabs(97) != 2;
        bad |= dsv41_arena_init(&B, PL_MAX_M_BIG + 1, dsv41_moe_tasks_bound(PL_MAX_M_BIG + 1)) != -1;
        bad |= dsv41_arena_init(&B, BM, dsv41_moe_tasks_bound(BM)) != 0;
        bad |= B.size[B_COUNTERS] != KC_GEMM_BIG + 3072ull * SL;
        bad |= B.size[B_ROUTER_PART] != 4ull * (8 * BM * 384 + SL * 384 + BM * 6);
        bad |= dsv41_plan_step(&P, BM, PL_FUSE_ZERO | PL_FUSE_EPI | PL_SEED_HEAD) != -1;   /* seed head: <= 96 rows */
        bad |= dsv41_plan_step(&P, PL_MAX_M_BIG + 1, bigf) != -1;
        bad |= dsv41_plan_step(&P, BM, bigf) != 0;
        memcpy(&Q, &P, sizeof P);
        bad |= dsv41_append_draft_rows(&Q, BM, 4, BM) != -1;                       /* no verify rows in big steps */
        bad |= dsv41_append_draft_rows(&P, BM, 4, 0) != 0;                         /* seed-only DSpark keys */
        bad |= dsv41_plan_check(&P, &B, &why) != 0;
        uint32_t gemms = 0, routers = 0, heads = 0;
        for (uint32_t i = 0; i < P.n; ++i) {
            const Dsv41Launch *l = &P.l[i];
            bad |= l->M != BM;
            if (l->kernel >= K_GEMM_M1 && l->kernel <= K_GEMM_M6) {
                const uint32_t nb = l->g_g * l->g_n / 32;
                bad |= l->kernel != K_GEMM_M6 || l->grid_wgs != nb * l->g_ks * SL || nb * SL * l->g_ks > 512 * (l->g_ks > 1 ? 1 : 1000);
                gemms++;
            }
            if (l->kernel == K_ROUTER) { bad |= l->grid_wgs != 12u * 8 * SL; routers++; }
            heads += l->kernel == K_HEAD || l->kernel == K_HEAD16 || l->kernel == K_SEED_HEAD || l->kernel == K_TOP_EXCHANGE;
        }
        bad |= !gemms || routers != 39 || heads;   /* mid-prefill trims layer 39 FFN, head and exchange */
        printf("big step M=%u: %u launches, %u GEMMs x %u slabs, %u routers, plan_check %s -> %s\n", BM, P.n, gemms, SL,
               routers, why[0] ? why : "ok", bad ? "FAIL" : "PASS");
        ok &= !bad;
        memcpy(&Q, &P, sizeof P);
        Q.flags = (Q.flags & ~PL_MID_PREFILL) | PL_SEED_HEAD;
        ok &= expect_reject("big step with the seed head", &B, "big step with the seed head");
        Q.l[find(&Q, K_ROUTER, 0)].kernel = K_ROUTER_M16;
        ok &= expect_reject("router_m16 in a big step", &B, "M above the kernel limit");
        Q.l[find(&Q, K_ATTN, 0)].M = PL_MAX_M_BIG + 1;
        ok &= expect_reject("big launch above PL_MAX_M_BIG", &B, NULL);
        ok &= expect_reject("big step in an M=96 arena", &A, "M above the arena capacity");
        /* M <= 96 plans are unchanged by big steps: kernels/plan/tools/plan_hash (baseline in tools/) */
    }
    /* dsv41_launch_big (phase 2 big-blob choice) equals the old "M > PL_MAX_M && big kernel" rule at the default
     * DSV41_DRAFT_MAX 16 on every launch: DSpark decode / seed plans at M 1..96, big plain and mid-prefill steps */
#if DSV41_DRAFT_MAX == 16
    {
        static const int old_big[] = {K_GEMM_M6, K_ROUTER, K_EMBED, K_TAP, K_DNORM, K_DKV, K_HEAD, K_TOP_EXCHANGE};
        uint32_t plans = 0, launches = 0, diff = 0;
        for (uint32_t M = 1; M <= PL_MAX_M_BIG && !diff; M += M < PL_MAX_M ? 1 : 211) {
            for (int kind = 0; kind < 3; ++kind) {   /* 0 DSpark decode, 1 DSpark seed, 2 big plain / mid-prefill */
                const uint32_t f = kind == 2 ? (PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : 0))
                                             : (PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE);
                if ((kind < 2) != (M <= PL_MAX_M) || dsv41_plan_step(&P, M, f)) continue;
                if (kind == 0 && dsv41_append_draft(&P, M, (M + 5) / 6, 0)) continue;
                if (kind == 1 && dsv41_append_draft(&P, M, M < 16 ? M : 16, 1)) continue;
                ++plans;
                for (uint32_t i = 0; i < P.n; ++i, ++launches) {
                    int old = 0;
                    for (unsigned k = 0; k < sizeof old_big / sizeof old_big[0]; ++k) old |= P.l[i].kernel == old_big[k];
                    old &= P.l[i].M > PL_MAX_M;
                    if (old != dsv41_launch_big(&P.l[i])) {
                        printf("  launch_big differs: M %u kind %d launch %u kernel %u M %u grid %u\n", M, kind, i,
                               P.l[i].kernel, P.l[i].M, P.l[i].grid_wgs);
                        ++diff; break;
                    }
                }
            }
        }
        printf("launch_big = old big rule at DSV41_DRAFT_MAX 16: %u plans, %u launches: %s\n", plans, launches,
               !diff && plans > 150 ? "PASS" : "FAIL");
        ok &= !diff && plans > 150;
    }
#endif
    /* seam TG opt-ins: for each of the 4 (tg1, tg2) settings every seam / post / mix launch takes the
     * expected tokens per group (tg1 on: M <= 16 -> 1; tg2 on: the rest up to 64 -> 2; else 4) and the grid
     * ceil(M / tg) x 10; other kernels never take a TG variant; all off = the old plan */
    {
        uint32_t seams[4] = {0}, n1[4] = {0}, n2[4] = {0}, bad = 0;
        for (int cfg = 0; cfg < 4 && !bad; ++cfg) {
            const int on1 = cfg & 1, on2 = cfg >> 1;
            dsv41_kernels_use_seam_tg1(on1);
            dsv41_kernels_use_seam_tg2(on2);
            for (uint32_t M = 1; M <= PL_MAX_M_BIG && !bad; M += M < 100 ? 1 : 97) {
                const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : PL_FUSE_MOE);
                if (dsv41_plan_step(&P, M, f)) continue;
                for (uint32_t i = 0; i < P.n && !bad; ++i) {
                    const Dsv41Launch *l = &P.l[i];
                    const int seam = dsv41_kernel_has_tg1(l->kernel);
                    const uint32_t want = !seam ? 4 : on1 && l->M <= PL_SEAM_TG1_MAX_M ? 1
                                        : on2 && l->M <= PL_SEAM_TG2_MAX_M ? 2 : 4;
                    if (dsv41_launch_seam_tg(l) != want || dsv41_launch_tg1(l) != (want == 1)
                        || dsv41_launch_tg2(l) != (want == 2)) bad = 1;
                    if (seam) {
                        ++seams[cfg]; n1[cfg] += want == 1; n2[cfg] += want == 2;
                        if (l->grid_wgs != (l->M + want - 1) / want * 10) bad = 2;
                    }
                    if (bad) printf("  seam tg: tg1 %d tg2 %d M %u launch %u kernel %u grid %u (%s)\n", on1, on2, M, i,
                                    l->kernel, l->grid_wgs, bad == 1 ? "variant" : "grid");
                }
            }
        }
        dsv41_kernels_use_seam_tg1(0);
        dsv41_kernels_use_seam_tg2(0);
        const int good = !bad && seams[0] > 100 && seams[0] == seams[1] && seams[0] == seams[2] && seams[0] == seams[3]
                         && !n1[0] && !n2[0] && n1[1] > 50 && !n2[1] && !n1[2] && n2[2] > n1[1] && n1[3] == n1[1]
                         && n2[3] > 0 && n2[3] < n2[2] && n1[3] + n2[3] == n2[2];
        printf("seam tg opt-ins: %u seam launches; tg1 only %u on tg1; tg2 only %u on tg2; both %u tg1 + %u tg2: %s\n",
               seams[0], n1[1], n2[2], n1[3], n2[3], good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* seam tg8: with tg1, tg2, tg16 and tg8 on, a seam launch takes tg1 for M <= 16, tg8 for
     * lo < M <= hi, tg2 up to 64 below that, tg16 above 96 outside the tg8 range, else tg4; grid ceil(M / tg) x 10;
     * a custom range moves exactly those launches; off again = the old plan */
    {
        uint32_t n8 = 0, n16 = 0, nseam = 0, bad = 0;
        const uint32_t rng[2][2] = {{PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M}, {16, 1024}};
        for (int rr = 0; rr < 2 && !bad; ++rr) {
            const uint32_t lo = rng[rr][0], hi = rng[rr][1];
            dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_tg2(1); dsv41_kernels_use_seam_tg16(1);
            dsv41_kernels_use_seam_tg8(1, lo, hi);
            for (uint32_t M = 1; M <= PL_MAX_M_BIG && !bad; M += M < 130 ? 1 : 61) {
                const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : PL_FUSE_MOE);
                if (dsv41_plan_step(&P, M, f)) continue;
                for (uint32_t i = 0; i < P.n && !bad; ++i) {
                    const Dsv41Launch *l = &P.l[i];
                    const int seam = dsv41_kernel_has_tg1(l->kernel);
                    const uint32_t want = !seam ? 4 : l->M <= PL_SEAM_TG1_MAX_M ? 1 : l->M > lo && l->M <= hi ? 8
                                        : l->M > PL_SEAM_TG16_MIN_M ? 16 : l->M <= PL_SEAM_TG2_MAX_M ? 2 : 4;
                    if (dsv41_launch_seam_tg(l) != want || dsv41_launch_tg8(l) != (want == 8) || dsv41_launch_tg16(l) != (want == 16)
                        || dsv41_launch_tg1(l) != (want == 1) || dsv41_launch_tg2(l) != (want == 2)) bad = 1;
                    if (seam) {
                        ++nseam; n8 += want == 8; n16 += want == 16;
                        if (l->grid_wgs != (l->M + want - 1) / want * 10) bad = 2;
                    }
                    if (bad) printf("  seam tg8: range %u..%u M %u launch %u kernel %u grid %u (%s)\n", lo, hi, M, i,
                                    l->kernel, l->grid_wgs, bad == 1 ? "variant" : "grid");
                }
            }
        }
        /* the default upper limit: 768 rows run tg8 (96 groups), 769 run tg16 (49 groups) */
        dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M);
        if (dsv41_seam_groups(768) != 96 || dsv41_seam_groups(769) != 49) bad = 1;
        dsv41_kernels_use_seam_tg8(0, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M);
        dsv41_kernels_use_seam_tg1(0); dsv41_kernels_use_seam_tg2(0); dsv41_kernels_use_seam_tg16(0);
        const int good = !bad && n8 > 100 && n16 > 10 && nseam > n8 + n16;
        printf("seam tg8: %u seam launches, %u tg8, %u tg16 over 2 ranges: %s\n", nseam, n8, n16, good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* DSV41_SEAM_TG1_MAX: with the cluster build a raised limit moves exactly the seam launches up to it to tg1 as
     * 10-workgroup clusters, also where a tg8 range overlaps; without the cluster build it changes nothing. The v2
     * build (DSV41_SEAM_TG1_V2) raises the cap from 64 to 96 and only that; a limit above the cap is cut to it */
    {
        uint32_t moved = 0, nseam = 0, bad = 0, top = 0;
        for (int v2 = 0; v2 < 2; ++v2) for (int cl = 0; cl < 2 && !bad; ++cl) for (uint32_t mx = 16; mx <= PL_SEAM_TG1_V2_MAX_M && !bad; mx += 8) {
            const uint32_t cap = !cl ? 16u : v2 ? 96u : 64u, lim = cl ? (mx < cap ? mx : cap) : 16u;
            dsv41_kernels_use_seam_tg1_v2(v2);
            dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_tg2(1); dsv41_kernels_use_seam_tg8(1, 16, PL_SEAM_TG8_MAX_M);
            dsv41_kernels_use_seam_cluster(cl); dsv41_kernels_set_seam_tg1_max(mx);
            if (dsv41_seam_tg1_cap() != cap || dsv41_seam_tg1_max() != lim || dsv41_seam_tg1_v2() != (v2 && cl)) bad = 1;
            for (uint32_t M = 1; M <= 130 && !bad; ++M) {
                const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : PL_FUSE_MOE);
                if (dsv41_plan_step(&P, M, f)) continue;
                for (uint32_t i = 0; i < P.n && !bad; ++i) {
                    const Dsv41Launch *l = &P.l[i];
                    if (!dsv41_kernel_has_tg1(l->kernel)) { if (l->cluster) bad = 1; continue; }
                    const uint32_t want = l->M <= lim ? 1 : 8;
                    ++nseam; moved += want == 1 && l->M > 16; top += want == 1 && l->M > 64;
                    if (dsv41_launch_seam_tg(l) != want || l->grid_wgs != (l->M + want - 1) / want * 10 || l->cluster != (cl && want == 1 ? 10 : 0)) bad = 1;
                    if (bad) printf("  seam tg1 max %u cluster %d M %u launch %u: tg %u grid %u cluster %u\n", mx, cl, M, i,
                                    dsv41_launch_seam_tg(l), l->grid_wgs, l->cluster);
                }
            }
        }
        dsv41_kernels_use_seam_tg8(0, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M); dsv41_kernels_set_seam_tg1_max(PL_SEAM_TG1_MAX_M);
        dsv41_kernels_use_seam_tg1(0); dsv41_kernels_use_seam_tg2(0); dsv41_kernels_use_seam_cluster(0); dsv41_kernels_use_seam_tg1_v2(0);
        const int good = !bad && moved > 100 && nseam > moved && top > 100;
        printf("seam tg1 max: %u seam launches, %u moved to tg1 clusters, %u of them above M 64 (v2 only): %s\n", nseam, moved, top, good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* DSV41_GEMM_C8: only WO_A (bit 0, fused epilogue) and WQKV_A (bit 1) launches with M 2..16 change, drafts included; every
     * other launch and the arena layout of the other buffers stay as they were. Then each guard must reject its case. */
    {
        static Dsv41Plan O;
        Dsv41Arena A0, A1;
        const char *why = "";
        uint32_t moved[2] = {0, 0}, same = 0, dropped = 0, bad = 0;
        dsv41_kernels_use_gemm_c8_mask(0);
        bad |= dsv41_arena_init(&A0, PL_MAX_M, dsv41_moe_tasks_bound(PL_MAX_M)) != 0;
        dsv41_kernels_use_gemm_c8_mask(3);
        bad |= dsv41_arena_init(&A1, PL_MAX_M, dsv41_moe_tasks_bound(PL_MAX_M)) != 0;
        bad |= A0.size[B_GEMM_PART] != 0 || A1.size[B_GEMM_PART] != 1u << 20 || A1.total < A0.total + (1u << 20);
        for (int b = 0; b < B_GEMM_PART; ++b) bad |= A0.size[b] != A1.size[b] || (A0.size[b] && A0.off[b] != A1.off[b]);
        for (int k8 = 0; k8 < 3; ++k8) for (int mask = 0; mask <= 3; ++mask) for (uint32_t f = 0; f < 64; ++f) for (uint32_t M = 1; M <= PL_MAX_M && !bad; M += M < 20 ? 1 : 19) for (int d = 0; d < 2 && !bad; ++d) {
            dsv41_kernels_use_gemm_k8_mask(k8 == 2 ? 31 : 0); dsv41_kernels_use_gemm_m16_inreg(k8 == 1);
            int rc[2];
            for (int on = 0; on < 2; ++on) {
                dsv41_kernels_use_gemm_c8_mask(on ? mask : 0);
                memset(&P, 0, sizeof P);
                rc[on] = dsv41_plan_step(&P, M, f);
                if (!rc[on] && d) rc[on] = dsv41_append_draft_rows(&P, M, M < 3 ? M : 3, 0);
                if (!on) memcpy(&O, &P, sizeof P);
            }
            if (rc[0] != rc[1]) { bad = 1; break; }
            if (rc[0]) continue;
            if (dsv41_plan_check(&P, mask ? &A1 : &A0, &why)) { bad = 1; printf("  gemm_c8 mask %d flags %u M %u: %s\n", mask, f, M, why); break; }
            uint32_t j = 0;   /* launch of the old plan; without PL_FUSE_ZERO its split-K GEMM has a zero launch before it, ours needs none */
            for (uint32_t i = 0; i < P.n && !bad; ++i, ++j) {
                const Dsv41Launch *l = &P.l[i], *o = &O.l[j];
                if (l->kernel == K_GEMM_C8 && o->kernel == K_ZERO && !(f & PL_FUSE_ZERO) && o->wr[0] == l->wr[0]) { o = &O.l[++j]; ++dropped; }
                const int bit = l->wt == W_WO_A ? 1 : l->wt == W_WQKV_A ? 2 : 0;
                if ((mask & bit) && l->M >= 2 && l->M <= 16 && (bit == 2 || (f & PL_FUSE_EPI))) {
                    const uint32_t tiles = bit == 1 ? 64 : 56;
                    ++moved[bit - 1];
                    bad |= l->kernel != K_GEMM_C8 || l->cluster != 8 || l->block != 64 || l->grid_wgs != tiles * 8 || l->g_ks != 1 ||
                           l->rd[0] != o->rd[0] || l->n_rd != 1 || l->wr[0] != o->wr[0] || l->wr[l->n_wr - 1] != B_GEMM_PART ||
                           l->epi != o->epi || l->M != o->M || l->layer != o->layer || l->wl != o->wl || l->wt != o->wt || (l->epi && l->wr[1] != o->wr[1]);
                } else { ++same; bad |= memcmp(l, o, sizeof *l) != 0; }
                if (bad) printf("  gemm_c8 mask %d flags %u M %u launch %u: kernel %d\n", mask, f, M, i, l->kernel);
            }
            if (!bad && j != O.n) { bad = 1; printf("  gemm_c8 mask %d flags %u M %u: launch lost\n", mask, f, M); }
        }
        const int good = !bad && moved[0] > 1000 && moved[1] > 1000 && same > 100000;
        printf("gemm c8: %u WO_A and %u WQKV_A launches moved, %u zero launches not needed, %u launches unchanged: %s\n", moved[0], moved[1], dropped, same, good ? "PASS" : "FAIL");
        ok &= good;
        dsv41_kernels_use_gemm_c8_mask(3);
        dsv41_plan_step(&P, 6, PL_FUSE_ZERO | PL_FUSE_EPI);
        int q = -1, w = -1, other = -1;
        for (uint32_t i = 0; i < P.n; ++i) {
            if (P.l[i].kernel == K_GEMM_C8 && P.l[i].wt == W_WQKV_A && q < 0) q = (int)i;
            if (P.l[i].kernel == K_GEMM_C8 && P.l[i].wt == W_WO_A && w < 0) w = (int)i;
            if (P.l[i].wt == W_WQ_B && other < 0) other = (int)i;
        }
        if (q < 0 || w < 0 || other < 0) { printf("gemm c8 launches not found FAIL\n"); return 1; }
#define MUT(name, edit, arena, want) do { memcpy(&Q, &P, sizeof P); edit; ok &= expect_reject(name, arena, want); } while (0)
        MUT("c8 with a plain packet", Q.l[w].cluster = 0, &A1, "gemm_c8 needs 8-workgroup clusters");
        MUT("c8 in clusters of 4", Q.l[q].cluster = 4, &A1, "gemm_c8 needs 8-workgroup clusters");
        MUT("c8 at M 17", Q.l[q].M = 17, &A1, NULL);
        MUT("c8 at M 1", Q.l[q].M = 1, &A1, "gemm_c8 unexpected M, weight, shape, epilogue or disabled");
        MUT("c8 with another N", Q.l[q].g_n = 1760, &A1, "gemm_c8 unexpected M, weight, shape, epilogue or disabled");
        MUT("c8 with another K", Q.l[q].g_kp = 4096, &A1, "gemm_c8 unexpected M, weight, shape, epilogue or disabled");
        MUT("c8 for WQ_B", Q.l[q].wt = W_WQ_B, &A1, "gemm_c8 unexpected M, weight, shape, epilogue or disabled");
        MUT("c8 WQKV_A with an epilogue", Q.l[q].epi = 2, &A1, "gemm_c8 unexpected M, weight, shape, epilogue or disabled");
        MUT("c8 WO_A without its epilogue", Q.l[w].epi = 0, &A1, "gemm_c8 unexpected M, weight, shape, epilogue or disabled");
        MUT("c8 with 2 K slices", Q.l[w].g_ks = 2, &A1, "gemm_c8 allows no K slices, layout flags, accumulation or push");
        MUT("c8 with planar y", Q.l[w].g_flags = PL_G_PLANAR, &A1, "gemm_c8 allows no K slices, layout flags, accumulation or push");
        MUT("c8 with a short grid", Q.l[w].grid_wgs = 64, &A1, "gemm_c8 grid mismatch");
        MUT("c8 with block 128", Q.l[w].block = 128, &A1, "gemm_c8 block or LDS differs from blob");
        MUT("c8 with less LDS", Q.l[w].lds = 16384, &A1, "gemm_c8 block or LDS differs from blob");
        MUT("c8 hides its partial buffer", Q.l[q].n_wr = 1, &A1, "gemm_c8 must declare its partial buffer");
        MUT("another kernel uses the partials", Q.l[other].wr[Q.l[other].n_wr++] = B_GEMM_PART, &A1, "gemm_c8 partial buffer used by another kernel");
        MUT("cluster packet for a plain kernel", Q.l[other].cluster = 8, &A1, "cluster packet for a kernel without a cluster build");
        MUT("c8 plan on an arena without the buffer", (void)0, &A0, "gemm_c8 partial buffer too small");
        dsv41_kernels_use_gemm_c8_mask(1);
        MUT("c8 WQKV_A while its bit is off", (void)0, &A1, "gemm_c8 unexpected M, weight, shape, epilogue or disabled");
#undef MUT
        dsv41_kernels_use_gemm_c8_mask(0); dsv41_kernels_use_gemm_k8_mask(0); dsv41_kernels_use_gemm_m16_inreg(0);
    }
    /* seam wide: the switch changes no plan; it selects exactly the K_HC_SEAM launches with mixes in the tg8 / tg16 ranges */
    {
        uint32_t w8 = 0, w16 = 0, keep = 0, bad = 0;
        dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_cluster(1); dsv41_kernels_use_seam_tg2(1); dsv41_kernels_use_seam_tg16(1); dsv41_kernels_use_seam_tg4c(1);
        for (int rg = 0; rg < 2; ++rg) for (uint32_t M = 1; M <= PL_MAX_M_BIG && !bad; M += M < 130 ? 1 : M < 520 ? 7 : 61) {
            const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : PL_FUSE_MOE), mx = rg ? 512 : PL_SEAM_TG8_MAX_M;
            dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, mx);
            dsv41_kernels_use_seam_wide(0); const int r0 = dsv41_plan_step(&Q, M, f);
            for (uint32_t i = 0; !r0 && i < Q.n; ++i) if (dsv41_launch_seam_wide(&Q.l[i])) bad = 1;
            dsv41_kernels_use_seam_wide(1); const int r1 = dsv41_plan_step(&P, M, f);
            if (r0 != r1 || (!r0 && P.n != Q.n)) { bad = 2; break; }
            for (uint32_t i = 0; !r0 && i < P.n; ++i) {
                const Dsv41Launch *l = &P.l[i];
                const int want = l->kernel == K_HC_SEAM && l->n_wr == 7 && M > 96 ? (M <= mx ? 8 : 16) : 0, got = dsv41_launch_seam_wide(l);
                if (got != want) bad = 3;
                if (memcmp(l, &Q.l[i], sizeof *l)) bad = 4;
                w8 += got == 8; w16 += got == 16; keep += !got && dsv41_kernel_has_tg1(l->kernel);
                if (bad) { printf("  seam wide: M %u launch %u kernel %u: %d, want %d (%u)\n", M, i, l->kernel, got, want, bad); break; }
            }
        }
        dsv41_kernels_use_seam_wide(0); dsv41_kernels_use_seam_tg4c(0); dsv41_kernels_use_seam_tg8(0, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M);
        dsv41_kernels_use_seam_tg1(0); dsv41_kernels_use_seam_cluster(0); dsv41_kernels_use_seam_tg2(0); dsv41_kernels_use_seam_tg16(0);
        const int good = !bad && w8 > 1000 && w16 > 1000 && keep > 1000;
        printf("seam wide: %u tg8w, %u tg16w, %u other seam launches keep their blob: %s\n", w8, w16, keep, good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* seam tg4c: with tg1, cluster, tg2, tg8 and tg16 on, the switch moves exactly the seam launches with 64 < M <= 96 from
     * tg8 to 4-token clusters (cluster 10, grid ceil(M / 4) x 10) and changes nothing else in any plan */
    {
        uint32_t n4 = 0, nsame = 0, bad = 0;
        dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_cluster(1); dsv41_kernels_use_seam_tg2(1); dsv41_kernels_use_seam_tg16(1);
        dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M);
        for (uint32_t M = 1; M <= PL_MAX_M_BIG && !bad; M += M < 130 ? 1 : 61) {
            const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : PL_FUSE_MOE);
            dsv41_kernels_use_seam_tg4c(0); const int r0 = dsv41_plan_step(&Q, M, f);
            dsv41_kernels_use_seam_tg4c(1); const int r1 = dsv41_plan_step(&P, M, f);
            if (r0 != r1 || (!r0 && P.n != Q.n)) { bad = 1; break; }
            if (r0) continue;
            for (uint32_t i = 0; i < P.n && !bad; ++i) {
                Dsv41Launch a = P.l[i]; const Dsv41Launch *b = &Q.l[i];
                const int want = dsv41_kernel_has_tg1(a.kernel) && a.M > 64 && a.M <= 96;
                if (dsv41_launch_tg4c(&a) != want) bad = 2;
                if (want) {
                    if (a.cluster != 10 || a.grid_wgs != (a.M + 3) / 4 * 10 || a.grid_wgs % a.cluster || dsv41_launch_seam_tg(&a) != 4 || dsv41_launch_tg8(&a)) bad = 3;
                    if (b->cluster || b->grid_wgs != (a.M + 7) / 8 * 10) bad = 4;
                    a.cluster = b->cluster; a.grid_wgs = b->grid_wgs; ++n4;
                } else ++nsame;
                if (memcmp(&a, b, sizeof a)) bad = 5;
                if (bad) printf("  seam tg4c: M %u launch %u kernel %u grid %u cluster %u (%u)\n", M, i, P.l[i].kernel, P.l[i].grid_wgs, P.l[i].cluster, bad);
            }
        }
        dsv41_kernels_use_seam_tg4c(0); dsv41_kernels_use_seam_tg8(0, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M);
        dsv41_kernels_use_seam_tg1(0); dsv41_kernels_use_seam_cluster(0); dsv41_kernels_use_seam_tg2(0); dsv41_kernels_use_seam_tg16(0);
        const int good = !bad && n4 > 1000 && nsame > n4 && !dsv41_seam_tg4c_enabled();
        printf("seam tg4c: %u launches on 4-token clusters, %u others unchanged: %s\n", n4, nsame, good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* big plain decode steps (C512_PLAN.md): logits on every row, K_HEAD (48-row tiles) + exchange _big, no DSpark */
    {
        Dsv41Arena B;
        const char *why = "";
        int bad = 0;
        const uint32_t PM = 512, pf = PL_FUSE_ZERO | PL_FUSE_EPI;
        bad |= dsv41_arena_init(&B, PL_MAX_M_BIG, dsv41_moe_tasks_bound(PL_MAX_M_BIG)) != 0;
        bad |= B.size[B_DTBOX] != 2ull * 4 * 96 * 8 + 2ull * 4 * PL_MAX_M_BIG * 8;
        bad |= dsv41_plan_step(&P, PM, pf) != 0;
        bad |= dsv41_plan_check(&P, &B, &why) != 0;
        const int h = find(&P, K_HEAD, 0), x = find(&P, K_TOP_EXCHANGE, 0);
        bad |= h < 0 || x != h + 1 || x != (int)P.n - 1 || find(&P, K_SEED_HEAD, 0) >= 0 || find(&P, K_HEAD16, 0) >= 0;
        if (!bad) bad |= P.l[h].grid_wgs != 2020u * 11 || P.l[x].grid_wgs != 1 || P.l[x].epi || P.l[x].M != PM ||
                         !dsv41_kernel_needs_big(K_HEAD) || !dsv41_kernel_needs_big(K_TOP_EXCHANGE);
        for (uint32_t i = 0; i < P.n; ++i) bad |= P.l[i].M != PM;
        memcpy(&Q, &P, sizeof P);
        bad |= dsv41_append_draft_rows(&Q, PM, 16, 0) != -1;   /* DSpark stays <= 96 rows outside mid-prefill */
        memcpy(&Q, &P, sizeof P);
        printf("big plain step M=%u: %u launches, head grid %u, plan_check %s -> %s\n", PM, P.n, h >= 0 ? P.l[h].grid_wgs : 0,
               why[0] ? why : "ok", bad ? "FAIL" : "PASS");
        ok &= !bad;
        Q.l[find(&Q, K_HEAD, 0)].kernel = K_HEAD16;
        ok &= expect_reject("head16 in a big plain step", &B, "M above the kernel limit");
        Q.flags |= PL_SEED_HEAD;
        ok &= expect_reject("big plain step with the seed head", &B, "big step with the seed head");
    }
    /* router_fast opt-in (M <= 96): 16x16 per-WG grid ceil(M/16)*(E/16), LDS 11912 (m16) / 49592 (m96);
     * M > 96 falls through untouched to router_big / router_v3. */
    {
        Dsv41Arena B;
        const char *why = "";
        int bad = 0;
        uint32_t checked = 0;
        bad |= dsv41_arena_init(&B, PL_MAX_M_BIG, dsv41_moe_tasks_bound(PL_MAX_M_BIG)) != 0;
        dsv41_kernels_use_router_fast(1);
        static const uint32_t ms[] = {1, 5, 6, 12, 16, 17, 40, 77, 96, 256};
        for (unsigned k = 0; k < sizeof ms / sizeof ms[0] && !bad; ++k) {
            const uint32_t M = ms[k];
            const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | (M > PL_MAX_M ? PL_MID_PREFILL : PL_FUSE_MOE);
            bad |= dsv41_plan_step(&P, M, f) != 0;
            if (M <= PL_MAX_M && (M == 6 || M == 96)) bad |= dsv41_append_draft(&P, M, M / 6, 0) != 0;
            bad |= dsv41_plan_check(&P, M > PL_MAX_M ? &B : &A, &why) != 0;
            for (uint32_t i = 0; i < P.n && !bad; ++i) {
                const Dsv41Launch *l = &P.l[i];
                if (l->kernel != K_ROUTER && l->kernel != K_ROUTER_M16) continue;
                ++checked;
                const uint32_t E = l->layer >= 40 ? 128u : 384u;
                if (l->M <= PL_MAX_M) {
                    const uint32_t want_lds = l->M <= 16 ? PL_ROUTER_FAST_M16_LDS : PL_ROUTER_FAST_LDS;
                    const uint32_t want_grid = ((l->M + 15u) / 16u) * (E / 16u);
                    bad |= l->block != 256u || l->lds != want_lds || l->grid_wgs != want_grid;
                } else {
                    bad |= l->lds != dsv41_kernels[K_ROUTER].lds || l->grid_wgs != 12u * 8u * dsv41_slabs(l->M);
                }
            }
        }
        if (!bad) {
            dsv41_plan_step(&P, 96, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE);
            memcpy(&Q, &P, sizeof P);
            Q.l[find(&Q, K_ROUTER, 0)].grid_wgs = 96;
            ok &= expect_reject("router_fast wrong grid", &A, "router_fast block, LDS or grid differs from blob");
            memcpy(&Q, &P, sizeof P);
            Q.l[find(&Q, K_ROUTER, 0)].lds = dsv41_kernels[K_ROUTER].lds;
            ok &= expect_reject("router_fast wrong LDS", &A, "router_fast block, LDS or grid differs from blob");
        }
        dsv41_kernels_use_router_fast(0);
        printf("router_fast opt-in: %u router launches checked, plan_check %s -> %s\n",
               checked, why[0] ? why : "ok", !bad && checked > 200 ? "PASS" : "FAIL");
        ok &= !bad && checked > 200;
    }
    /* gu_bn96 opt-in (K_MOE_GU_SH with l->M <= 16 -> block 256, LDS 98304, grid sh*18 + T*6;
     * l->M > 16 keeps K4 fallback block 128, LDS 12288, grid (T+sh)*18; per-launch l->M in mixed plans). */
    {
        const char *why = "";
        int bad = 0;
        uint32_t n_bn96 = 0, n_k4 = 0;
        const Dsv41KernelInfo saved_gu_sh = dsv41_kernels[K_MOE_GU_SH];
        dsv41_kernels_use_gu_sh_k4();
        dsv41_kernels_use_gu_bn96(1);
        static const uint32_t ms[] = {1, 5, 6, 12, 16, 17, 42, 96};
        for (unsigned k = 0; k < sizeof ms / sizeof ms[0] && !bad; ++k) {
            const uint32_t M = ms[k];
            const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED;
            bad |= dsv41_plan_step(&P, M, f) != 0;
            /* Also test mixed target M > 16 + draft M <= 16 (target M=96, draft B=1 -> M=5) */
            if (M == 6)  bad |= dsv41_append_draft(&P, 6, 1, 0) != 0;
            if (M == 96) bad |= dsv41_append_draft_rows(&P, 96, 1, 6) != 0;
            bad |= dsv41_plan_check(&P, &A, &why) != 0;
            for (uint32_t i = 0; i < P.n && !bad; ++i) {
                const Dsv41Launch *l = &P.l[i];
                if (l->kernel != K_MOE_GU_SH) continue;
                const uint32_t sh_t = dsv41_shared_tasks(l->M);
                const uint32_t p3 = 3u * l->M, u3 = p3 < 128u ? p3 : 128u;
                const uint32_t t = l->layer >= 40 ? (u3 + (p3 - u3) / 16u) : dsv41_moe_tasks_bound(l->M);
                if (l->M <= PL_GU_BN96_MAX_M) {
                    ++n_bn96;
                    bad |= !dsv41_launch_gu_bn96(l) || l->block != PL_GU_BN96_BLOCK || l->lds != PL_GU_BN96_LDS ||
                           l->grid_wgs != sh_t * 18u + t * 6u;
                } else {
                    ++n_k4;
                    bad |= dsv41_launch_gu_bn96(l) || l->block != 128u || l->lds != 12288u ||
                           l->grid_wgs != (t + sh_t) * 18u;
                }
            }
        }
        if (!bad) {
            dsv41_plan_step(&P, 6, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED);
            memcpy(&Q, &P, sizeof P);
            Q.l[find(&Q, K_MOE_GU_SH, 0)].block = 128;
            ok &= expect_reject("gu_bn96 wrong SH block", &A, "MoE GU SH block or LDS differs from blob");
            memcpy(&Q, &P, sizeof P);
            Q.l[find(&Q, K_MOE_GU_SH, 0)].lds = 12288;
            ok &= expect_reject("gu_bn96 wrong SH LDS", &A, "MoE GU SH block or LDS differs from blob");
            memcpy(&Q, &P, sizeof P);
            Q.l[find(&Q, K_MOE_GU_SH, 0)].grid_wgs = 37 * 18;
            ok &= expect_reject("gu_bn96 wrong SH grid", &A, "MoE grid does not match the task bound");
            memcpy(&Q, &P, sizeof P);
            Q.l[find(&Q, K_MOE_DN_SH, 0)].lds = 1024;
            ok &= expect_reject("dn_sh wrong LDS", &A, "MoE DN SH block or LDS differs from blob");
        }
        dsv41_kernels_use_gu_bn96(0);
        dsv41_kernels[K_MOE_GU_SH] = saved_gu_sh;
        printf("gu_bn96 opt-in: %u bn96 + %u k4-fallback launches checked, plan_check %s -> %s\n",
               n_bn96, n_k4, why[0] ? why : "ok", !bad && n_bn96 > 200 && n_k4 > 100 ? "PASS" : "FAIL");
        ok &= !bad && n_bn96 > 200 && n_k4 > 100;
    }
    /* gu_mid opt-in: 17 <= l->M <= 96, target and draft layers -> block 256, LDS 49152, grid sh*18 + T*6; the rest unchanged */
    {
        const char *why = "";
        int bad = 0;
        uint32_t n_mid = 0, n_draft = 0, n_rest = 0;
        const Dsv41KernelInfo saved_gu_sh = dsv41_kernels[K_MOE_GU_SH];
        const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED;
        dsv41_kernels_use_gu_sh_k4();
        for (int bn = 0; bn < 2; ++bn) for (uint32_t M = 1; M <= 96 && !bad; ++M) {
            dsv41_kernels_use_gu_bn96(bn);
            const uint32_t B = M / 6 < 16 ? M / 6 : 16;        /* draft rows 5 B: up to 80 */
            for (int on = 0; on < 2; ++on) {
                dsv41_kernels_use_gu_mid(on);
                bad |= dsv41_plan_step(on ? &P : &Q, M, f) != 0;
                if (B) bad |= dsv41_append_draft_rows(on ? &P : &Q, M, B, B > 6 ? 0 : 6) != 0;
            }
            bad |= dsv41_plan_check(&P, &A, &why) != 0 || P.n != Q.n;
            for (uint32_t i = 0; i < P.n && !bad; ++i) {
                const Dsv41Launch *l = &P.l[i];
                Dsv41Launch want = Q.l[i];
                if (l->kernel == K_MOE_GU_SH && l->M >= 17 && l->M <= 96) {
                    const uint32_t p3 = 3u * l->M, u3 = p3 < 128u ? p3 : 128u;
                    const uint32_t t = l->layer >= 40 ? u3 + (p3 - u3) / 16u : dsv41_moe_tasks_bound(l->M);
                    want.block = 256; want.lds = 49152; want.grid_wgs = 18u * ((l->M + 15u) / 16u) + 6u * t;
                    ++n_mid; n_draft += l->layer >= 40;
                    bad |= !dsv41_launch_gu_mid(l);
                } else { ++n_rest; bad |= dsv41_launch_gu_mid(l); }
                bad |= memcmp(l, &want, sizeof want) != 0;
            }
            if (bad) printf("gu_mid: M=%u bn96=%d differs (%s)\n", M, bn, why);
        }
        if (!bad) {
            dsv41_plan_step(&P, 42, f);
            memcpy(&Q, &P, sizeof P); Q.l[find(&Q, K_MOE_GU_SH, 0)].block = 128;
            ok &= expect_reject("gu_mid wrong block", &A, "MoE GU SH block or LDS differs from blob");
            memcpy(&Q, &P, sizeof P); Q.l[find(&Q, K_MOE_GU_SH, 0)].lds = 12288;
            ok &= expect_reject("gu_mid wrong LDS", &A, "MoE GU SH block or LDS differs from blob");
            memcpy(&Q, &P, sizeof P); Q.l[find(&Q, K_MOE_GU_SH, 0)].grid_wgs -= 6;
            ok &= expect_reject("gu_mid grid one task short", &A, "MoE grid does not match the task bound");
        }
        dsv41_kernels_use_gu_mid(0); dsv41_kernels_use_gu_bn96(0);
        dsv41_kernels[K_MOE_GU_SH] = saved_gu_sh;
        const int good = !bad && n_mid > 6000 && n_draft > 100 && n_rest > 1000;
        printf("gu_mid opt-in: %u mid launches (%u draft), %u other launches unchanged, plan_check %s -> %s\n",
               n_mid, n_draft, n_rest, why[0] ? why : "ok", good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* DSV41_MONO_MOE: at the checked row counts each target layer's router + GU + DN become one launch (80 launches fewer per
     * step; also the zero launch of moe_out without PL_FUSE_ZERO). Every other launch, M, flag set and the draft layers stay. */
    {
        static const uint8_t set[33] = {[1] = 1, [2] = 1, [3] = 1, [4] = 1, [5] = 1, [6] = 1, [7] = 1, [12] = 1, [16] = 1};
        Dsv41Arena A0, A1;
        const char *why = "";
        uint32_t n_mono = 0, n_same = 0, n_draft = 0;
        int bad = 0;
        dsv41_kernels_use_moe_mono(0);
        bad |= dsv41_arena_init(&A0, PL_MAX_M, dsv41_moe_tasks_bound(PL_MAX_M)) != 0;
        dsv41_kernels_use_moe_mono(1);
        bad |= dsv41_arena_init(&A1, PL_MAX_M, dsv41_moe_tasks_bound(PL_MAX_M)) != 0;
        bad |= A0.size[B_MOE_SYNC] != 0 || A1.size[B_MOE_SYNC] != 8192 || A1.total != A0.total + 8192 || (A1.off[B_MOE_SYNC] & 255);
        bad |= A1.off[B_LAMPORT_ERR] != A1.off[B_MOE_SYNC] + 6400 || A1.size[B_LAMPORT_ERR] != 4;
        for (int b = 0; b < B_COUNT; ++b) if (b != B_MOE_SYNC && b != B_LAMPORT_ERR) bad |= A0.size[b] != A1.size[b] || A0.off[b] != A1.off[b];
        if (bad) printf("moe_mono: arena\n");
        for (uint32_t f = 0; f < 32 && !bad; ++f) for (uint32_t M = 1; M <= PL_MAX_M && !bad; M += M < 33 ? 1 : 9) for (int d = 0; d < 2 && !bad; ++d) {
            const int on = (f & 12) == 12 && M <= 32 && set[M];
            if ((f & 12) == 8) continue;                       /* PL_FUSE_SHARED needs PL_FUSE_MOE */
            int rc[2];
            for (int s = 0; s < 2; ++s) {
                dsv41_kernels_use_moe_mono(s);
                rc[s] = dsv41_plan_step(s ? &P : &Q, M, f);
                if (d) rc[s] |= dsv41_append_draft_rows(s ? &P : &Q, M, 1, (f & PL_SEED_HEAD) ? 0 : M < 6 ? M : 6);
            }
            if (rc[0] != rc[1]) bad = 1;
            if (rc[0] || rc[1]) continue;
            bad |= dsv41_plan_check(&P, &A1, &why) != 0 || P.n_allreduce != Q.n_allreduce;
            const uint32_t less = on ? 40u * ((f & PL_FUSE_ZERO) ? 2u : 3u) : 0u;
            if (Q.n - P.n != less) { printf("moe_mono: M=%u flags=%u: %u -> %u launches\n", M, f, Q.n, P.n); bad = 1; }
            uint32_t i = 0, j = 0, here = 0;
            while (i < P.n && j < Q.n && !bad) {
                const Dsv41Launch *l = &P.l[i], *o = &Q.l[j];
                if (l->kernel != K_MOE_MONO) { bad |= memcmp(l, o, sizeof *l) != 0; n_same++; n_draft += l->layer >= 40 && l->layer < 43 && l->kernel == K_ROUTER_M16; ++i; ++j; continue; }
                const uint32_t k = (f & PL_FUSE_ZERO) ? 3 : 4;
                bad |= !on || l->layer != here || j + k > Q.n || o->kernel != K_ROUTER_M16 || o[1].kernel != K_MOE_GU_SH || o[k - 1].kernel != K_MOE_DN_SH ||
                       (k == 4 && o[2].kernel != K_ZERO) || o->layer != here || o[k - 1].layer != here || o[k - 1].lamport_slot != l->lamport_slot || l->M != M ||
                       l->grid_wgs != 256 || l->block != 256 || l->lds != 32768 || l->cluster > 1;
                ++here; ++n_mono; ++i; j += k;
            }
            bad |= i != P.n || j != Q.n || here != (on ? 40u : 0u);
            if (bad) printf("moe_mono: M=%u flags=%u draft=%d launch %u differs (%s)\n", M, f, d, i, why);
        }
        const uint32_t F = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED;
        printf("moe_mono launches per step (off/on):");
        for (uint32_t M = 1; M <= 32; ++M) {
            dsv41_kernels_use_moe_mono(0); bad |= dsv41_plan_step(&Q, M, F) != 0;
            dsv41_kernels_use_moe_mono(1); bad |= dsv41_plan_step(&P, M, F) != 0;
            printf(" %u:%u/%u", M, Q.n, P.n);
            bad |= Q.n - P.n != (set[M] ? 80u : 0u);
        }
        printf("\n");
        if (!bad) {
#define MONO_MUT(name, edit, msg) do { dsv41_plan_step(&P, 6, F); memcpy(&Q, &P, sizeof P); i = find(&Q, K_MOE_MONO, 7); edit; ok &= expect_reject("moe_mono " name, &A1, msg); } while (0)
            MONO_MUT("row count not checked", Q.l[i].M = 8, "moe_mono disabled, or a row count, layer or flags it was not checked for");
            MONO_MUT("draft layer", Q.l[i].layer = 41, "moe_mono disabled, or a row count, layer or flags it was not checked for");
            MONO_MUT("without the shared flag", Q.flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE, "moe_mono disabled, or a row count, layer or flags it was not checked for");
            MONO_MUT("wrong grid", Q.l[i].grid_wgs = 255, "moe_mono block, LDS, grid or cluster differs from blob");
            MONO_MUT("wrong LDS", Q.l[i].lds = 0, "moe_mono block, LDS, grid or cluster differs from blob");
            MONO_MUT("cluster packet", Q.l[i].cluster = 8, "moe_mono block, LDS, grid or cluster differs from blob");
            MONO_MUT("without its slot", Q.l[i].lamport_slot = 0xFFFF, "moe_mono slot or zero flags");
            MONO_MUT("slot of another push", Q.l[i].lamport_slot = (uint16_t)((Q.l[i].lamport_slot + 1) % PL_LAMPORT_SLOTS), "moe_mono weights or buffers");
            MONO_MUT("counters not declared zero", Q.l[i].epi_zero = 0, "moe_mono slot or zero flags");
            MONO_MUT("error word not declared", Q.l[i].n_wr = 6, "moe_mono weights or buffers");
            MONO_MUT("weights of another layer", Q.l[i].wl = 3, "moe_mono weights or buffers");
            MONO_MUT("sync block shared", Q.l[i + 1].wr[Q.l[i + 1].n_wr - 1] = B_MOE_SYNC, "moe_mono sync block used by another kernel");
            dsv41_plan_step(&P, 6, F); memcpy(&Q, &P, sizeof P);
            ok &= expect_reject("moe_mono arena of the switch off", &A0, NULL);
            dsv41_kernels_use_moe_mono(0);
            ok &= expect_reject("moe_mono plan with the switch off", &A1, "moe_mono disabled, or a row count, layer or flags it was not checked for");
        }
        dsv41_kernels_use_moe_mono(0);
        const int good = !bad && n_mono > 1000 && n_same > 10000 && n_draft > 100;
        printf("moe_mono opt-in: %u single launches, %u other launches unchanged (%u draft routers), plan_check %s -> %s\n",
               n_mono, n_same, n_draft, why[0] ? why : "ok", good ? "PASS" : "FAIL");
        ok &= good;
    }
    /* c64 winners opt-ins: gu_run, dn_run, router_16x16, seam_tg4c_max, k4 W_SH_DN */
    {
        static const uint32_t lds[3] = {PL_GU_BIG_LDS, 43008u, 85504u}, wgs[3] = {3, 6, 6};
        const uint32_t f = PL_FUSE_ZERO | PL_FUSE_EPI | PL_MID_PREFILL;
        Dsv41Arena B; const char *why = ""; int bad = dsv41_arena_init(&B, PL_MAX_M_BIG, dsv41_moe_tasks_bound(PL_MAX_M_BIG)) != 0;
        uint32_t n_gu = 0, n_rt16 = 0, n_shdn = 0, n_tg4c = 0;
        dsv41_kernels_use_gu_big(1);
        for (uint32_t M = 97; M <= PL_MAX_M_BIG; M += M == 97 ? 31 : 128) {
            bad |= dsv41_kernels_use_gu_run(0) || dsv41_plan_step(&Q, M, f);
            for (int mode = 0; mode < 3; ++mode) {
                bad |= dsv41_kernels_use_gu_run(mode) || dsv41_plan_step(&P, M, f) || dsv41_plan_check(&P, &B, &why) || P.n != Q.n;
                for (uint32_t i = 0; i < P.n && !bad; ++i) {
                    Dsv41Launch x = P.l[i];
                    if (x.kernel == K_MOE_GU) {
                        bad |= x.grid_wgs != dsv41_moe_tasks_bound(M) * wgs[mode] || x.lds != lds[mode] || x.block != 192u;
                        x.grid_wgs = Q.l[i].grid_wgs; x.lds = Q.l[i].lds; ++n_gu;
                    }
                    bad |= memcmp(&x, &Q.l[i], sizeof x) != 0;
                }
            }
        }
        bad |= dsv41_kernels_use_gu_run(3) != -1 || dsv41_kernels_use_gu_run(-1) != -1;
        bad |= dsv41_kernels_use_dn_run(3) != -1 || dsv41_kernels_use_dn_run(-1) != -1;
        dsv41_kernels_use_gu_run(1); dsv41_plan_step(&P, 384, f); memcpy(&Q, &P, sizeof P);
        dsv41_kernels_use_gu_run(2); ok &= expect_reject("gu_run: single plan, pair blob", &B, "MoE GU block or LDS differs from blob");
        Q.l[find(&Q, K_MOE_GU, 0)].grid_wgs /= 2; dsv41_kernels_use_gu_run(1);
        ok &= expect_reject("gu_run: grid of the big tile", &B, "MoE grid does not match the task bound");
        dsv41_kernels_use_gu_run(0); dsv41_kernels_use_gu_big(0);

        /* router_16x16 + seam_tg4c_max + k4 W_SH_DN at M=160, 192 */
        dsv41_kernels_use_router_v3(1);
        dsv41_kernels_use_router_16x16(1, 256u);
        dsv41_kernels_use_seam_tg4c(1);
        dsv41_kernels_set_seam_tg4c_max(256u);
        dsv41_kernels_use_gemm_k4_mask(47);
        dsv41_kernels_set_gemm_k4_wide(384u);
        const uint32_t ms2[2] = {160u, 192u};
        for (int mi = 0; mi < 2; ++mi) {
            const uint32_t M = ms2[mi];
            bad |= dsv41_plan_step(&P, M, f) || dsv41_plan_check(&P, &B, &why);
            for (uint32_t i = 0; i < P.n; ++i) {
                const Dsv41Launch *l = &P.l[i];
                if (l->kernel == K_ROUTER) {
                    bad |= l->grid_wgs != ((M + 15u) / 16u) * 24u || l->lds != PL_ROUTER_16X16_LDS || l->block != 256u;
                    ++n_rt16;
                }
                if (dsv41_launch_tg4c(l)) {
                    bad |= l->grid_wgs != ((M + 3u) / 4u) * 10u || l->cluster != 10u;
                    ++n_tg4c;
                }
                if (l->kernel == K_GEMM_K4 && l->wt == W_SH_DN) {
                    bad |= l->grid_wgs != (5120u / 32u) * ((M + 31u) / 32u) || l->lds != PL_GEMM_K4_LDS || l->epi != 0u;
                    ++n_shdn;
                }
            }
        }
        dsv41_kernels_use_router_16x16(0, PL_ROUTER_16X16_MAX_M);
        dsv41_kernels_use_router_v3(0);
        dsv41_kernels_use_seam_tg4c(0);
        dsv41_kernels_set_seam_tg4c_max(PL_SEAM_TG4C_MAX_M);
        dsv41_kernels_use_gemm_k4_mask(0);
        dsv41_kernels_set_gemm_k4_wide(0);
        printf("c64 opt-ins: gu_run %u, rt16 %u, tg4c %u, k4_shdn %u, plan_check %s -> %s\n",
               n_gu, n_rt16, n_tg4c, n_shdn, why[0] ? why : "ok",
               (bad || n_gu < 900 || n_rt16 != 80 || n_tg4c != 166 || n_shdn != 80) ? "FAIL" : "PASS");
        ok &= !bad && n_gu >= 900 && n_rt16 == 80 && n_tg4c == 166 && n_shdn == 80;
    }
    ok &= check_blobs(argc, argv);
    printf(ok ? "PLAN_OK\n" : "PLAN_FAIL\n");
    return ok ? 0 : 1;
}
