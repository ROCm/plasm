/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU-only fake-KFD verification of all five verified c64 M=160/192 winner families in one server kit:
 *   1. Router (lock-free c7):  k_dsv41_router_16x16_tdm128_lf.bin (grid ceil(M/16)*24, LDS 140816, block 256)
 *   2. Seam (tg4c occ4):       k_dsv41_hc_seam_tg4c_push.bin      (grid ceil(M/4)*10, cluster 10, LDS 29076, block 256)
 *   3. MoE GU + DN (run):      k_dsv41_moe_gu_w4a8_run1_tile.bin  (grid max_tasks*6, LDS 43008, block 192)
 *                              k_dsv41_moe_dn_w4a8_run_tile.bin   (grid max_tasks*10, LDS 12288, block 256; d6 opt mode 2)
 *   4. Dense MXFP8 GEMMs:      c512_m64n128_k256_c4x2 (NT_RT) on W_WQ_B & W_WO_B,
 *                              c512_m32n64_k256_c4x2 (base)   on W_WO_A, W_WQKV_A, W_SH_GU,
 *                              m32x32_k4 (base)               on W_SH_DN.
 *   5. Index Select (select1): k_dsv41_select1.bin                (select1_min: 8 launches/step @ M<=256, fallback @ M>256)
 * Verifies M=160 and M=192 (plus M=96, 256, 384, 1024) plan checks, kargs builds, arena counter/part/select1 capacities,
 * exact code-object pointers & packet geometry on fake KFD, and negative missing/stale blob rejection.
 * Usage: test_c64_winners BLOB_DIR...
 */
#include "dsv41_engine.c"
#include <sys/wait.h>
#include "fake_kfd.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 40) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static void enable_c64_winners(int dn_mode) {
    dsv41_kernels_use_gu_sh_k4();
    dsv41_kernels_use_gu_big(1);
    dsv41_engine_use_gu_tile(1);
    CHECK(dsv41_kernels_use_gu_run(1) == 0, "gu_run=1");
    dsv41_kernels_use_dn_big(1);
    dsv41_engine_use_dn_tile(1);
    CHECK(dsv41_kernels_use_dn_run(dn_mode) == 0, "dn_run=%d", dn_mode);

    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_m32_mask(7);
    dsv41_kernels_use_gemm_k4_mask(47);   /* 15 | 32 (W_SH_DN) */
    dsv41_kernels_set_gemm_k4_wide(384u);
    dsv41_kernels_use_gemm_k8_mask(31);
    CHECK(dsv41_kernels_use_gemm_c512_mask(31) == 0, "c512=31");
    dsv41_kernels_use_wob_128x160(1);
    dsv41_kernels_use_engram_bigm(1);

    dsv41_kernels_use_router_v3(1); dsv41_engine_use_router_v3(1);
    dsv41_kernels_use_router_bf16_tdm(1);
    dsv41_kernels_use_router_16x16(1, 256u);

    dsv41_engine_use_seam_push(1);
    dsv41_kernels_use_seam_tg1(1);
    dsv41_kernels_use_seam_cluster(1);
    dsv41_kernels_use_seam_tg2(1);
    dsv41_kernels_use_seam_tg16(1);
    dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, PL_SEAM_WIDE_TG8_MAX_M);
    dsv41_kernels_use_seam_wide(1);
    dsv41_kernels_set_seam_tg4c_max(256u);
    dsv41_kernels_use_seam_tg4c(1);

    dsv41_kernels_use_select1(1);
    dsv41_kernels_set_select1_max(256u);
}

static void bind_all(Dsv41Engine *e) {
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static _Alignas(64) uint8_t dummy[1 << 16];
    const uint64_t d = (uint64_t)(uintptr_t)dummy;
    for (int L = 0; L < PL_LAYERS + 4; ++L)
        for (int k = 0; k < W_COUNT; ++k) W[L][k] = (Dsv41WRef){d, d + 64, d + 128, d + 192};
    for (int r = 0; r < e->n_rank; ++r) {
        Dsv41Bind *b = &e->bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])W;
        b->ws_n32k4 = NULL;
        for (int L = 0; L < PL_LAYERS; ++L) {
            Dsv41Pool *p = &b->pool[L];
            p->swa_kv = p->swa_sc = p->comp_kv = p->comp_sc = d;
            p->prev_v = d + 0x1000u + (uint64_t)L * 64u;
            p->prev_g = d + 0x4000u + (uint64_t)L * 64u;
        }
        for (int c = 0; c < 3; ++c)
            b->csr[c].indptr_prefix = b->csr[c].indices_prefix = b->csr[c].indptr_extend = b->csr[c].indices_extend = d;
        for (int c = 0; c < 2; ++c) { b->csa2[c].emit = d; b->csa2[c].tail = d; }
        for (int i = 0; i < B_COUNT; ++i)
            if (!e->arena.size[i]) b->ext[i] = 0x1000000000ull * (uint64_t)(1 + i);
    }
}

enum { IX_ROT_ROWS = 144000, IX_PAGES_REQ = 9000, IX_MAX_REQS = 64, IX_MAX_TILES = 262144 };
static uint32_t ix_ids[IX_MAX_REQS][IX_PAGES_REQ];
static Dsv41IndexRun ix_runs[IX_MAX_REQS];
static Dsv41TailState ix_states[IX_MAX_REQS];
static Dsv41IndexSetup ix_setup[EN_RANKS];
static float *ix_rot;
static Dsv41IndexTile *ix_tiles[EN_RANKS];
static Dsv41IndexBound *ix_out[EN_RANKS];

static void ix_init_bufs(void) {
    if (ix_rot) return;
    ix_rot = calloc(IX_ROT_ROWS, 64u * sizeof(float));
    CHECK(ix_rot != NULL, "ix_rot alloc");
    for (unsigned q = 0; q < IX_MAX_REQS; ++q)
        for (unsigned t = 0; t < IX_PAGES_REQ; ++t)
            ix_ids[q][t] = t * IX_MAX_REQS + q;
    for (int r = 0; r < EN_RANKS; ++r) {
        ix_tiles[r] = aligned_alloc(64, IX_MAX_TILES * sizeof(Dsv41IndexTile));
        ix_out[r]   = aligned_alloc(64, ((sizeof(Dsv41IndexBound) + 63u) & ~63ull));
        CHECK(ix_tiles[r] && ix_out[r], "ix rank %d alloc", r);
    }
}

static void ix_attach(Dsv41Engine *e, uint32_t M, uint32_t pos) {
    ix_init_bufs();
    unsigned n_reqs = 1, rows_per = M;
    if (M <= 384u && (M % 6u) == 0u) { n_reqs = M / 6u; rows_per = 6u; }
    else if (M == 160u) { n_reqs = 32u; rows_per = 5u; }
    CHECK(n_reqs <= IX_MAX_REQS && pos + rows_per <= IX_ROT_ROWS, "ix shape M=%u pos=%u", M, pos);
    for (unsigned q = 0; q < n_reqs; ++q) {
        ix_runs[q] = (Dsv41IndexRun){ix_ids[q], (void *)(0x660000000000ull + (uint64_t)q * 0x100000ull),
                                     IX_PAGES_REQ, pos, rows_per, 0, 0, 0};
        ix_states[q] = (Dsv41TailState){4u * q, 4u, (pos & 1u) ? 4u * q + 2u : DSV41_NO_TAIL, rows_per <= 6u};
    }
    uint32_t total_tiles = 0, max_words = 0, max_cands = 0;
    for (unsigned f = 0; f < 3u; ++f) {
        Dsv41IndexSize z;
        CHECK(!dsv41_index_size(ix_runs, n_reqs, f, &z), "dsv41_index_size f=%u", f);
        total_tiles += z.tiles;
        if (z.words > max_words) max_words = z.words;
        if (z.candidates > max_cands) max_cands = z.candidates;
    }
    CHECK(total_tiles <= IX_MAX_TILES, "total_tiles %u > %u", total_tiles, IX_MAX_TILES);
    for (int r = 0; r < e->n_rank; ++r) {
        Dsv41IndexSetup *s = &ix_setup[r];
        memset(s, 0, sizeof *s);
        s->runs = ix_runs; s->states = ix_states; s->count = n_reqs; s->slots = 4u * IX_MAX_REQS;
        s->pages = IX_MAX_REQS * IX_PAGES_REQ; s->rot = ix_rot; s->rot_rows = IX_ROT_ROWS;
        s->tiles = ix_tiles[r]; s->tile_count = total_tiles;
        s->words = max_words; s->candidate_count = max_cands;
        s->candidates = (void *)(0x500000000000ull + (uint64_t)r * 0x100000000ull);
        for (int j = 0; j < 4; ++j) {
            s->index_k[j]  = 0x330000000000ull + (uint64_t)(r * 4 + j) * 0x100000000ull;
            s->index_ks[j] = s->index_k[j] + 0x80000000ull;
        }
        e->index_in[r] = s;
        e->index_out[r] = ix_out[r];
    }
}

static void check_step_m(Dsv41Engine *e, uint32_t M) {
    const char *why = "";
    const uint32_t pos = M <= 384u ? 142010u : 131072u;
    ix_attach(e, M, pos);
    const uint32_t c_before = fake_n;
    const uint64_t s1_before = e->select1_launches;
    const int rc = dsv41_engine_step(e, M, &why);
    CHECK(rc == 0, "step M=%u rc=%d (%s)", M, rc, why);
    if (rc) return;

    /* Verify buffer sizing invariants for c7 router and select1_min:
     * router counter: [0 .. ceil(M/16)] u32 inside [KC_ROUTER=128, KC_MOE=512) = 96 u32
     * router part:    (M*E + ceil(M/16)*E + M*6) * 4 B inside B_ROUTER_PART
     * select1:        B_SEL_SYNC = 2*min(max_m,256)*576 = 294,912 B; B_SEL_PAIRS = 2*256*49152 = 25,165,824 B */
    const uint64_t rt_tiles = (M + 15u) / 16u;
    const uint64_t rt_ctrs_needed = 1u + rt_tiles;
    const uint64_t rt_part_needed = 4ull * ((uint64_t)M * 384u + rt_tiles * 384u + (uint64_t)M * 6u);
    CHECK(rt_ctrs_needed <= (KC_MOE - KC_ROUTER) / 4u, "M=%u router counters %llu > 96", M, (unsigned long long)rt_ctrs_needed);
    CHECK(rt_part_needed <= e->arena.size[B_ROUTER_PART], "M=%u router part %llu > %llu", M,
          (unsigned long long)rt_part_needed, (unsigned long long)e->arena.size[B_ROUTER_PART]);
    CHECK(e->arena.size[B_SEL_SYNC] == 294912ull && e->arena.size[B_SEL_PAIRS] == 25165824ull,
          "M=%u select1 arena sync=%llu pairs=%llu", M,
          (unsigned long long)e->arena.size[B_SEL_SYNC], (unsigned long long)e->arena.size[B_SEL_PAIRS]);

    /* Verify exact winner launches in fake_log */
    uint32_t n_rt_c7 = 0, n_rt_kt128 = 0, n_rt_kt64 = 0;
    uint32_t n_seam_tg4c = 0, n_seam_tg16w = 0;
    uint32_t n_gu_run = 0, n_dn_run = 0;
    uint32_t n_c512_0 = 0, n_c512_1 = 0, n_c512_2 = 0, n_c512_3 = 0, n_k4_sh_dn = 0;
    uint32_t n_sel1 = 0, n_sel_old = 0;
    const uint32_t max_tasks = dsv41_moe_tasks_bound(M);
    const uint32_t want_rt_wgs = (uint32_t)rt_tiles * 24u;
    const uint32_t want_seam_wgs = ((M + 3u) / 4u) * 10u;

    for (uint32_t i = c_before; i < fake_n; ++i) {
        const FakeEnq *fc = &fake_log[i];
        const int g = fc->gpu;
        if (fc->desc == e->router_16x16.code[g]) {
            ++n_rt_c7;
            CHECK(fc->grid_x == want_rt_wgs * 256u && fc->block_x == 256u && fc->lds == PL_ROUTER_16X16_LDS,
                  "M=%u c7 router pkt grid=%u blk=%u lds=%u", M, fc->grid_x, fc->block_x, fc->lds);
        } else if (fc->desc == e->router_kt128.code[g]) {
            ++n_rt_kt128;
        } else if (fc->desc == e->router_kt64.code[g]) {
            ++n_rt_kt64;
        } else if (fc->desc == e->kern_tg4c[K_HC_SEAM].code[g] ||
                   fc->desc == e->kern_tg4c[K_HC_POST].code[g] ||
                   fc->desc == e->kern_tg4c[K_HC_MIX].code[g]) {
            ++n_seam_tg4c;
            CHECK(fc->grid_x == want_seam_wgs * 256u && fc->block_x == (256u | (10u << 16)) && fc->lds == PL_SEAM_TG4C_LDS,
                  "M=%u tg4c seam pkt grid=%u blk=0x%x lds=%u", M, fc->grid_x, fc->block_x, fc->lds);
        } else if (fc->desc == e->kern_tg16w.code[g]) {
            ++n_seam_tg16w;
        } else if (fc->desc == e->kern_big[K_MOE_GU].code[g]) {
            ++n_gu_run;
            CHECK(fc->grid_x == max_tasks * 6u * PL_GU_BIG_BLOCK && fc->block_x == PL_GU_BIG_BLOCK && fc->lds == PL_GU_RUN1_LDS,
                  "M=%u gu_run pkt grid=%u blk=%u lds=%u", M, fc->grid_x, fc->block_x, fc->lds);
        } else if (fc->desc == e->kern_big[K_MOE_DN].code[g]) {
            ++n_dn_run;
            CHECK(fc->grid_x == max_tasks * 10u * PL_DN_BIG_BLOCK && fc->block_x == PL_DN_BIG_BLOCK && fc->lds == PL_DN_BIG_LDS,
                  "M=%u dn_run pkt grid=%u blk=%u lds=%u", M, fc->grid_x, fc->block_x, fc->lds);
        } else if (fc->desc == e->kern[K_GEMM_C512_0].code[g]) {
            ++n_c512_0;
            CHECK(fc->block_x == (128u | (8u << 16)) && fc->lds == PL_GEMM_C512_LDS_32, "M=%u c512_0 pkt", M);
        } else if (fc->desc == e->kern[K_GEMM_C512_1].code[g]) {
            ++n_c512_1;
            CHECK(fc->block_x == (128u | (8u << 16)) && fc->lds == PL_GEMM_C512_LDS_64, "M=%u c512_1 pkt", M);
        } else if (fc->desc == e->kern[K_GEMM_C512_2].code[g]) {
            ++n_c512_2;
        } else if (fc->desc == e->kern[K_GEMM_C512_3].code[g]) {
            ++n_c512_3;
        } else if (fc->desc == e->kern[K_GEMM_K4].code[g]) {
            if (fc->grid_x == (5120u / 32u) * ((M + 31u) / 32u) * 256u) ++n_k4_sh_dn;
            CHECK(fc->block_x == PL_GEMM_K4_BLOCK && fc->lds == PL_GEMM_K4_LDS, "M=%u k4 pkt", M);
        } else if (fc->desc == e->kern[K_SELECT1].code[g]) {
            ++n_sel1;
            CHECK(fc->block_x == PL_SEL1_BLOCK && fc->lds == PL_SEL1_LDS, "M=%u select1 pkt blk=%u lds=%u", M, fc->block_x, fc->lds);
        } else if (fc->desc == e->kern[K_SELECT].code[g]) {
            ++n_sel_old;
        }
    }

    const uint32_t nr = (uint32_t)e->n_rank;
    const uint64_t s1_step = e->select1_launches - s1_before;
    if (M <= 256u) {
        CHECK(s1_step == 8u && n_sel1 == nr * 8u && n_sel_old == 0u,
              "M=%u expected 8 select1/rank (got stat=%llu pkt=%u old=%u)", M, (unsigned long long)s1_step, n_sel1, n_sel_old);
        /* Verify exact select1_min groups at M=192 @ 142K and sync/pairs bounds on rank 0 */
        const Dsv41IndexBound *ob = ix_out[0];
        if (M == 192u) {
            CHECK(ob->one_arg[0].count_a == 192u && ob->one_arg[0].groups_a == 12u && ob->one_arg[0].groups_b == 0u && ob->one_groups[0] == 2304u,
                  "M=192 p0 select1_min got ca=%u ga=%u gb=%u g=%u", ob->one_arg[0].count_a, ob->one_arg[0].groups_a, ob->one_arg[0].groups_b, ob->one_groups[0]);
            CHECK(ob->one_arg[1].count_a == 192u && ob->one_arg[1].groups_a == 24u && ob->one_arg[1].groups_b == 7u && ob->one_groups[1] == 5952u,
                  "M=192 p1 select1_min got ca=%u ga=%u gb=%u g=%u", ob->one_arg[1].count_a, ob->one_arg[1].groups_a, ob->one_arg[1].groups_b, ob->one_groups[1]);
            CHECK(ob->one_arg[2].count_a == 192u && ob->one_arg[2].groups_a == 3u && ob->one_arg[2].groups_b == 0u && ob->one_groups[2] == 576u,
                  "M=192 p2 select1_min got ca=%u ga=%u gb=%u g=%u", ob->one_arg[2].count_a, ob->one_arg[2].groups_a, ob->one_arg[2].groups_b, ob->one_groups[2]);
            /* Verify every task's sync and pairs range fits strictly within rank 0 arena */
            const uint64_t sync_base = dsv41_buf_va(&e->arena, &e->bind[0], 0, B_SEL_SYNC);
            const uint64_t pairs_base = dsv41_buf_va(&e->arena, &e->bind[0], 0, B_SEL_PAIRS);
            for (unsigned f = 0; f < 3u; ++f) {
                const unsigned nt = ob->plans[f].select_count[2];
                for (unsigned u = 0; u < nt; ++u) {
                    const uint64_t sv = (uintptr_t)ob->one[f][u].sync;
                    const uint64_t pv = (uintptr_t)ob->one[f][u].pairs;
                    CHECK(sv >= sync_base && sv + PL_SEL1_SYNC_TASK <= sync_base + e->arena.size[B_SEL_SYNC], "M=192 f=%u u=%u sync oob", f, u);
                    CHECK(pv >= pairs_base && pv + PL_SEL1_PAIR_TASK <= pairs_base + e->arena.size[B_SEL_PAIRS], "M=192 f=%u u=%u pairs oob", f, u);
                }
            }
        }
    } else {
        CHECK(s1_step == 0u && n_sel1 == 0u && n_sel_old > 0u,
              "M=%u expected fallback to K_SELECT (got stat=%llu pkt=%u old=%u)", M, (unsigned long long)s1_step, n_sel1, n_sel_old);
    }
    if (M == 160u || M == 192u) {
        /* Target layers = 40; seams = 2*40 + 1 final + 2 engram splits (each split replaces 1 seam with post+mix) = 83 per rank */
        CHECK(n_rt_c7 == nr * PL_LAYERS, "M=%u expected %u c7 router launches, got %u", M, nr * PL_LAYERS, n_rt_c7);
        CHECK(n_rt_kt128 == 0 && n_rt_kt64 == 0, "M=%u unexpected kt router", M);
        CHECK(n_seam_tg4c == nr * 83u, "M=%u expected %u tg4c seam launches, got %u", M, nr * 83u, n_seam_tg4c);
        CHECK(n_gu_run == nr * PL_LAYERS, "M=%u expected %u gu_run launches, got %u", M, nr * PL_LAYERS, n_gu_run);
        CHECK(n_dn_run == nr * PL_LAYERS, "M=%u expected %u dn_run launches, got %u", M, nr * PL_LAYERS, n_dn_run);
        /* 3 weights on c512_0 (WO_A, WQKV_A, SH_GU), 2 on c512_1 (WQ_B, WO_B), 1 on k4 (SH_DN) */
        CHECK(n_c512_0 == nr * 3u * PL_LAYERS, "M=%u expected %u c512_0, got %u", M, nr * 3u * PL_LAYERS, n_c512_0);
        CHECK(n_c512_1 == nr * 2u * PL_LAYERS, "M=%u expected %u c512_1, got %u", M, nr * 2u * PL_LAYERS, n_c512_1);
        CHECK(n_k4_sh_dn == nr * PL_LAYERS, "M=%u expected %u k4 SH_DN, got %u", M, nr * PL_LAYERS, n_k4_sh_dn);
    } else if (M == 384u) {
        CHECK(n_rt_c7 == 0 && n_rt_kt128 == nr * PL_LAYERS, "M=384 kt128");
        CHECK(n_seam_tg4c == 0 && n_seam_tg16w > 0, "M=384 tg16w");
        CHECK(n_gu_run == nr * PL_LAYERS && n_dn_run == nr * PL_LAYERS, "M=384 moe run");
        CHECK(n_c512_0 == nr * 3u * PL_LAYERS && n_c512_3 == nr * 2u * PL_LAYERS && n_k4_sh_dn == nr * PL_LAYERS, "M=384 gemm");
    } else if (M == 1024u) {
        CHECK(n_rt_c7 == 0 && n_rt_kt64 == nr * PL_LAYERS, "M=1024 kt64");
        CHECK(n_gu_run == nr * PL_LAYERS && n_dn_run == nr * PL_LAYERS, "M=1024 moe run");
        CHECK(n_c512_1 == nr * PL_LAYERS && n_c512_2 == nr * 2u * PL_LAYERS, "M=1024 c512");
    }
    printf("M=%4u: rt_c7=%u kt128=%u kt64=%u | seam_tg4c=%u | gu_run=%u dn_run=%u | c512=(%u,%u,%u,%u) k4_shdn=%u | sel1=%u sel_old=%u | part=%llu/%llu B ctrs=%llu/96\n",
           M, n_rt_c7, n_rt_kt128, n_rt_kt64, n_seam_tg4c, n_gu_run, n_dn_run,
           n_c512_0, n_c512_1, n_c512_2, n_c512_3, n_k4_sh_dn, n_sel1, n_sel_old,
           (unsigned long long)rt_part_needed, (unsigned long long)e->arena.size[B_ROUTER_PART],
           (unsigned long long)rt_ctrs_needed);
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: %s BLOB_DIR...\n", argv[0]); return 2; }
    const uint32_t flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED | PL_MID_PREFILL;
    const char *why = "";

    /* Test mode 1 (dn_run_d8_ntrt_opt) */
    {
        static Dsv41Engine e;
        enable_c64_winners(1);
        const int rc = dsv41_engine_init(&e, EN_RANKS, 1024u, flags, 4096u, (const char *const *)argv + 1, 1, &why);
        CHECK(rc == 0, "engine_init mode1 rc=%d (%s)", rc, why);
        if (!rc) {
            bind_all(&e);
            const uint32_t ms[] = {96u, 160u, 192u, 256u, 384u, 1024u};
            for (size_t i = 0; i < sizeof ms / sizeof *ms; ++i) check_step_m(&e, ms[i]);
            dsv41_engine_fini(&e);
        }
    }

    /* Test mode 2 (dn_run_d6_nt_opt) in child process */
    {
        fflush(stdout);
        const pid_t p = fork();
        if (!p) {
            static Dsv41Engine e2;
            enable_c64_winners(2);
            const int rc = dsv41_engine_init(&e2, EN_RANKS, 1024u, flags, 4096u, (const char *const *)argv + 1, 1, &why);
            if (rc) { printf("  FAIL mode2 init rc=%d (%s)\n", rc, why); _exit(1); }
            bind_all(&e2);
            if (dsv41_engine_step(&e2, 160u, &why) || dsv41_engine_step(&e2, 192u, &why)) {
                printf("  FAIL mode2 step (%s)\n", why); _exit(1);
            }
            printf("mode2 (dn_run_d6_nt_opt) M=160,192: PASS\n");
            fflush(stdout);
            _exit(0);
        }
        int st = 1;
        waitpid(p, &st, 0);
        CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "mode2 child");
    }

    printf("C64_WINNERS_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
}
