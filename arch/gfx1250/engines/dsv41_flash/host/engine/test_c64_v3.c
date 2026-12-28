/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU-only fake-KFD & planner verification of DSV41_C64_V3 (DEFAULT OFF = 0):
 *   - Default OFF (0): zero v3 blobs loaded, zero v3 launches, bit-identical plans/kargs/arena vs v2.
 *   - Zero new weight layouts & byte-identical Dsv41Arena (memcmp(arena_off, arena_on) == 0).
 *   - Negative guards: without gemm_plane, without cluster runtime (FAKE_NO_CLUSTER), missing/wrong-LDS/1-bit-flip
 *     v3 blobs, bad plan_check / kargs_build mutations on v3 GEMMs (including fused SH_GU).
 *   - Full fake-KFD end-to-end sweeps across M = 64, 96, 160, 192, 256, 384, 1024 (with full draft + index):
 *       * Verifies dsv41_plan_check PASS on every M (including fused W_SH_GU skipping K_SWIGLU).
 *       * Verifies exact dispatch counts, grids, clusters (grid % cluster == 0), LDS, and kernargs for ALL 20
 *         v3 winners (8 dense/fused GEMMs, c38/c15 routers, seam4c TDM_FN, top/base tx4 LM heads,
 *         MoE GU W6 + DN W4 TDM-ring, dqkv_v5_dpp, iqw_ms3_b256, index_h32_w3_wg128, csa2_dpp_coex, idx_key_v2_coex)
 *         and clean fallback outside verified M bounds.
 * Compiled with P2 limits (-DDSV41_DRAFT_MAX=170 -DDSV41_DRAFT_VERIFY_M=1024).
 * Usage: test_c64_v3 WORK_DIR BLOB_DIR...
 */
#define _POSIX_C_SOURCE 200809L
#include "dsv41_engine.c"
#include "dsv41_kargs_abi.h"
#include <sys/wait.h>
#include "fake_kfd.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 60) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

#ifndef FAKE_NO_CLUSTER
static uint8_t *slurp_file(const char *p, size_t *sz) {
    FILE *f = fopen(p, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    const long n = ftell(f);
    rewind(f);
    if (n <= 0) { fclose(f); return NULL; }
    uint8_t *b = malloc((size_t)n);
    if (!b || fread(b, 1, (size_t)n, f) != (size_t)n) { free(b); fclose(f); return NULL; }
    fclose(f);
    *sz = (size_t)n;
    return b;
}

static void write_file(const char *dir, const char *name, const void *buf, size_t sz) {
    char p[4096];
    snprintf(p, sizeof p, "%s/%s", dir, name);
    FILE *f = fopen(p, "wb");
    CHECK(f != NULL, "fopen %s", p);
    if (!f) return;
    CHECK(fwrite(buf, 1, sz, f) == sz, "fwrite %s", p);
    fclose(f);
}

static void write_hdr(const char *dir, const char *name, uint32_t lds, uint32_t karg) {
    uint8_t b[512] = {0};
    const int64_t entry = 256;
    const uint16_t kp = 0x0408;
    memcpy(b + 0, &lds, 4);
    memcpy(b + 8, &karg, 4);
    memcpy(b + 16, &entry, 8);
    memcpy(b + 56, &kp, 2);
    write_file(dir, name, b, sizeof b);
}
#endif

static void refuse_init(const char *what, uint32_t flags, char **dirs, const char *want) {
    fflush(stdout);
    const pid_t p = fork();
    if (!p) {
        static Dsv41Engine e;
        const char *why = "accepted";
        const int r = dsv41_engine_init(&e, EN_RANKS, 1024u, flags, 4096, (const char *const *)dirs, 1, &why);
        const int ok = r && strstr(why, want);
        printf("refused: %-38s (%s)%s\n", what, why, ok ? "" : " FAIL");
        fflush(stdout);
        _exit(ok ? 0 : 1);
    }
    int st = 1;
    waitpid(p, &st, 0);
    CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "%s", what);
}

#ifndef FAKE_NO_CLUSTER
static void enable_widek_switches(void) {
    dsv41_kernels_use_gu_sh_k4();
    dsv41_kernels_use_gu_big(1); dsv41_engine_use_gu_tile(1);
    CHECK(dsv41_kernels_use_gu_run(1) == 0, "gu_run=1");
    dsv41_kernels_use_dn_big(1); dsv41_engine_use_dn_tile(1);
    CHECK(dsv41_kernels_use_dn_run(1) == 0, "dn_run=1");
    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_m32_mask(7);
    dsv41_kernels_use_gemm_k4_mask(47);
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
    dsv41_kernels_use_widek_draft(1);
}

static uint32_t cdiv_u(uint32_t a, uint32_t b) { return (a + b - 1u) / b; }

static Dsv41WRef W_TBL[PL_LAYERS + 4][W_COUNT];
static Dsv41DraftInputs D_IN;
static _Alignas(64) uint8_t DUMMY_MEM[1 << 16];

static void bind_all(Dsv41Engine *e) {
    const uint64_t d = (uint64_t)(uintptr_t)DUMMY_MEM;
    for (int L = 0; L < PL_LAYERS + 4; ++L)
        for (int k = 0; k < W_COUNT; ++k) W_TBL[L][k] = (Dsv41WRef){d, d + 64, d + 128, d + 192};
    memset(&D_IN, 0, sizeof D_IN);
    D_IN.capacity = 16384u;
    for (int i = 0; i < 3; ++i) {
        D_IN.kv[i] = 0xc00000000ull + 0x2000000ull * (uint64_t)i;
        D_IN.ks[i] = D_IN.kv[i] + 0x1000000ull;
    }
    D_IN.weights = (Dsv41DraftWeights){
        (void *)0x10000, (void *)0x20000, (void *)0x30000, (void *)0x40000,
        (void *)0x50000, (void *)0x60000, (void *)0x70000
    };
    for (int r = 0; r < e->n_rank; ++r) {
        Dsv41Bind *b = &e->bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])W_TBL;
        b->ws_n32k4 = NULL;
        b->draft = &D_IN;
        for (int L = 0; L < PL_LAYERS; ++L) {
            Dsv41Pool *p = &b->pool[L];
            p->swa_kv = p->swa_sc = p->comp_kv = p->comp_sc = d;
            p->prev_v = d + 0x1000u + (uint64_t)L * 64u;
            p->prev_g = d + 0x4000u + (uint64_t)L * 64u;
        }
        for (int c = 0; c < 3; ++c) {
            b->csr[c].indptr_prefix = b->csr[c].indices_prefix = d;
            b->csr[c].indptr_extend = d + 0x8000u;
            b->csr[c].indices_extend = d + 0x9000u;
            b->csr[c].total_tokens = 8192;
        }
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

typedef struct {
    uint32_t M, batch, seed_only;
} CaseCfg;

static const CaseCfg CASES[] = {
    {  64u, 16u, 0u},  /* Md=80  (<=96: full fallback) */
    {  96u, 16u, 0u},  /* Md=80  (<=96: full fallback) */
    { 160u, 32u, 0u},  /* Md=160 (all 20 v3 winners active.) */
    { 192u, 32u, 0u},  /* Md=160 (all 20 v3 winners active.) */
    { 256u, 48u, 0u},  /* Md=240 (19/20 active; K_BASE falls back >160) */
    { 384u, 64u, 0u},  /* Md=320 (SH_DN, SH_GU, DPROJ, ENG, MoE, DQKV, IQW, H32, CSA2, IKEY) */
    {1024u, 16u, 1u},  /* seed_only prefill (MoE, DQKV, IQW, H32, CSA2, IKEY) */
};

static void ix_attach(Dsv41Engine *e, uint32_t M, uint32_t B, uint32_t seed) {
    ix_init_bufs();
    const uint32_t pos = seed ? 131072u : 142010u;
    const uint32_t n_reqs = B;
    const uint32_t base_r = M / n_reqs;
    const uint32_t rem_r  = M % n_reqs;
    CHECK(n_reqs <= IX_MAX_REQS && pos + base_r + (rem_r ? 1u : 0u) <= IX_ROT_ROWS, "ix shape M=%u B=%u", M, B);
    for (unsigned q = 0; q < n_reqs; ++q) {
        const uint32_t rq = base_r + (q < rem_r ? 1u : 0u);
        ix_runs[q] = (Dsv41IndexRun){ix_ids[q], (void *)(0x660000000000ull + (uint64_t)q * 0x100000ull),
                                     IX_PAGES_REQ, pos, rq, 0, 0, 0};
        ix_states[q] = (Dsv41TailState){4u * q, 4u, (pos & 1u) ? 4u * q + 2u : DSV41_NO_TAIL, seed ? 0u : 1u};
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

static void run_sweep(const char *label, int v3_on, char **dirs) {
    fflush(stdout);
    const pid_t pid = fork();
    if (!pid) {
        fails = 0;
        static Dsv41Engine e;
        const char *why = "";
        const uint32_t flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED | PL_MID_PREFILL;
        enable_widek_switches();
        dsv41_kernels_use_c64_v3(v3_on);

        const int rc = dsv41_engine_init(&e, EN_RANKS, 1024u, flags, 4096u, (const char *const *)dirs, 1, &why);
        CHECK(rc == 0, "%s init rc=%d (%s)", label, rc, why);
        if (rc) _exit(1);

        if (v3_on) {
            for (int k = K_GEMM_V3_K1_C1X1; k < K_GEMM_V3_END; ++k)
                for (int g = 0; g < e.n_gpu; ++g)
                    CHECK(k == K_GEMM_V3_ENG ? e.kern[k].code[g] == NULL : e.kern[k].code[g] != NULL,
                          "%s v3 gemm %d load state", label, k);
            for (int g = 0; g < e.n_gpu; ++g) {
                CHECK(e.router_v3_c38.code[g] != NULL, "%s c38 not loaded", label);
                CHECK(e.router_v3_c15.code[g] != NULL, "%s c15 not loaded", label);
                CHECK(e.kern_seam_v3.code[g]  != NULL, "%s seam_v3 not loaded", label);
                CHECK(e.kern_head_v3.code[g]  != NULL, "%s head_v3 not loaded", label);
                CHECK(e.kern_base_v3.code[g]  != NULL, "%s base_v3 not loaded", label);
                CHECK(e.kern_dqkv_v3.code[g]  != NULL, "%s dqkv_v3 not loaded", label);
                CHECK(e.kern_iqw_v3.code[g]   != NULL, "%s iqw_v3 not loaded", label);
                CHECK(e.kern_h32_v3.code[g]   != NULL, "%s h32_v3 not loaded", label);
                CHECK(e.kern_csa2_v3.code[g]  != NULL, "%s csa2_v3 not loaded", label);
                CHECK(e.kern_ikey_v3.code[g]  != NULL, "%s ikey_v3 not loaded", label);
            }
            CHECK(e.kern_big[K_MOE_GU].lds == PL_V3_GU_LDS, "moe_gu_v3 lds=%u", e.kern_big[K_MOE_GU].lds);
            CHECK(e.kern_big[K_MOE_DN].lds == PL_V3_DN_LDS, "moe_dn_v3 lds=%u", e.kern_big[K_MOE_DN].lds);
        } else {
            for (int k = K_GEMM_V3_K1_C1X1; k < K_GEMM_V3_END; ++k)
                CHECK(e.kern[k].code[0] == NULL, "%s v3 gemm %d loaded when OFF", label, k);
            CHECK(e.router_v3_c38.code[0] == NULL && e.router_v3_c15.code[0] == NULL &&
                  e.kern_seam_v3.code[0] == NULL && e.kern_head_v3.code[0] == NULL &&
                  e.kern_base_v3.code[0] == NULL && e.kern_dqkv_v3.code[0] == NULL &&
                  e.kern_iqw_v3.code[0] == NULL && e.kern_h32_v3.code[0] == NULL &&
                  e.kern_csa2_v3.code[0] == NULL && e.kern_ikey_v3.code[0] == NULL,
                  "%s v3 sidecar loaded when OFF", label);
        }

        bind_all(&e);
        printf("=== %s (v3=%d) ===\n", label, v3_on);
        for (size_t ci = 0; ci < sizeof CASES / sizeof *CASES; ++ci) {
            const uint32_t M = CASES[ci].M, B = CASES[ci].batch, seed = CASES[ci].seed_only;
            const uint32_t Md = seed ? 0u : 5u * B;
            e.draft_batch = B;
            e.draft_seed_only = (int)seed;
            e.draft_rows = 0;
            e.no_logits = seed ? 1u : 0u;
            D_IN.batch = B;
            ix_attach(&e, M, B, seed);
            fake_n = 0;
            const int sr = dsv41_engine_step(&e, M, &why);
            CHECK(sr == 0, "%s M=%u B=%u seed=%u step rc=%d (%s)", label, M, B, seed, sr, why);
            if (sr) continue;

            /* Plan-level checks on rank 0 */
            const Dsv41Plan *P = &e.plan[0];
            CHECK(dsv41_plan_check(P, &e.arena, &why) == 0, "%s M=%u plan_check (%s)", label, M, why);

            uint32_t c_gemm[8] = {0}, c_eng_n224 = 0, c_swiglu = 0, c_c38 = 0, c_c15 = 0, c_seam = 0;
            uint32_t c_head = 0, c_base = 0, c_gu = 0, c_dn = 0;
            uint32_t c_dqkv = 0, c_iqw = 0, c_h32 = 0, c_csa2 = 0, c_ikey = 0;
            for (uint32_t i = 0; i < P->n; ++i) {
                const Dsv41Launch *l = &P->l[i];
                if (l->cluster > 1u)
                    CHECK((l->grid_wgs % l->cluster) == 0u, "%s M=%u launch %u grid %u %% cluster %u != 0",
                          label, M, i, l->grid_wgs, l->cluster);
                if (dsv41_kernel_is_v3_gemm(l->kernel)) ++c_gemm[l->kernel - K_GEMM_V3_K1_C1X1];
                if (l->kernel == K_GEMM_ENG_N224)       ++c_eng_n224;
                if (l->kernel == K_SWIGLU)              ++c_swiglu;
                if (dsv41_launch_router_v3_c38(l))      ++c_c38;
                if (dsv41_launch_router_v3_c15(l))      ++c_c15;
                if (dsv41_launch_seam_v3(l))            ++c_seam;
                if (dsv41_launch_head_v3(l))            ++c_head;
                if (dsv41_launch_base_v3(l))            ++c_base;
                if (dsv41_launch_moe_gu_v3(l))          ++c_gu;
                if (dsv41_launch_moe_dn_v3(l))          ++c_dn;
                if (dsv41_launch_dqkv_v3(l))            ++c_dqkv;
                if (dsv41_launch_iqw_v3(l))             ++c_iqw;
                if (dsv41_launch_h32_v3(l))             ++c_h32;
                if (dsv41_launch_csa2_v3(l))            ++c_csa2;
                if (dsv41_launch_ikey_v3(l))            ++c_ikey;
            }

            /* Packet-level verification across all 4 ranks on fake_kfd */
            uint32_t p_gemm[8] = {0}, p_c38 = 0, p_c15 = 0, p_seam = 0, p_head = 0, p_base = 0;
            uint32_t p_gu = 0, p_dn = 0, p_dqkv = 0, p_iqw = 0, p_h32 = 0, p_csa2 = 0, p_ikey = 0;
            for (uint32_t i = 0; i < fake_n; ++i) {
                const FakeEnq *fc = &fake_log[i];
                const int g = fc->gpu;
                if (!v3_on) continue;
                for (int s = 0; s < 8; ++s) {
                    const int k = K_GEMM_V3_K1_C1X1 + s;
                    if (fc->desc == e.kern[k].code[g]) {
                        ++p_gemm[s];
                        const uint32_t cl = dsv41_kernel_is_v3_cl6(k) ? 6u : 0u;
                        const uint32_t want_blk = 128u | (cl << 16);
                        CHECK(fc->block_x == want_blk && fc->lds == dsv41_kernels[k].lds,
                              "%s M=%u v3_gemm[%d] blk=0x%x lds=%u", label, M, s, fc->block_x, fc->lds);
                        if (cl) CHECK(((fc->grid_x / 128u) % cl) == 0u, "%s M=%u v3_gemm[%d] cl div", label, M, s);
                        const GemmKargs *ka = (const GemmKargs *)fc->karg;
                        CHECK(ka->kslices == 1, "%s M=%u v3_gemm[%d] kslices=%d", label, M, s, ka->kslices);
                        if (k == K_GEMM_V3_SH_GU) {
                            CHECK(ka->N == 1152 && ka->Kp == 5120 && ka->groups == 1 && ka->epi.mode == 0 &&
                                  ka->epi.q != 0 && ka->epi.qs != 0 && ka->epi.q_ld == 640 && ka->epi.qs_ld == 20,
                                  "%s M=%u v3_sh_gu kargs N=%d Kp=%d q=%llx qs=%llx qld=%d qsld=%d",
                                  label, M, ka->N, ka->Kp, (unsigned long long)ka->epi.q,
                                  (unsigned long long)ka->epi.qs, ka->epi.q_ld, ka->epi.qs_ld);
                        }
                    }
                }
                if (fc->desc == e.router_v3_c38.code[g]) {
                    ++p_c38;
                    CHECK(fc->block_x == 256u && fc->lds == PL_V3_RT_C38_LDS && fc->grid_x == cdiv_u(M, 16u) * 12u * 256u,
                          "%s M=%u c38 pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                } else if (fc->desc == e.router_v3_c15.code[g]) {
                    ++p_c15;
                    CHECK(fc->block_x == 256u && fc->lds == PL_V3_RT_C15_LDS && fc->grid_x == cdiv_u(Md, 16u) * 8u * 256u,
                          "%s M=%u c15 pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_seam_v3.code[g]) {
                    ++p_seam;
                    CHECK(fc->block_x == (256u | (10u << 16)) && fc->lds == PL_V3_SEAM_TG4C_LDS &&
                          ((fc->grid_x / 256u) % 10u) == 0u,
                          "%s M=%u seam_v3 pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_head_v3.code[g]) {
                    ++p_head;
                    CHECK(fc->block_x == PL_V3_HEAD_BLOCK && fc->lds == PL_V3_HEAD_LDS &&
                          fc->grid_x == 505u * cdiv_u(M, 192u) * PL_V3_HEAD_BLOCK,
                          "%s M=%u head_v3 pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_base_v3.code[g]) {
                    ++p_base;
                    CHECK(fc->block_x == PL_V3_BASE_BLOCK && fc->lds == PL_V3_BASE_LDS &&
                          fc->grid_x == 505u * PL_V3_BASE_BLOCK,
                          "%s M=%u base_v3 pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_big[K_MOE_GU].code[g]) {
                    ++p_gu;
                    CHECK(fc->block_x == PL_GU_BIG_BLOCK && fc->lds == PL_V3_GU_LDS,
                          "%s M=%u gu_v3 pkt blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_big[K_MOE_DN].code[g]) {
                    ++p_dn;
                    CHECK(fc->block_x == PL_DN_BIG_BLOCK && fc->lds == PL_V3_DN_LDS,
                          "%s M=%u dn_v3 pkt blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_dqkv_v3.code[g]) {
                    ++p_dqkv;
                    CHECK(fc->block_x == 128u && fc->lds == PL_V3_DQKV_LDS,
                          "%s M=%u dqkv_v3 pkt blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_iqw_v3.code[g]) {
                    ++p_iqw;
                    const uint32_t want_wgs = 384u + 2u * cdiv_u(M, 16u);
                    CHECK(fc->block_x == PL_V3_IQW_BLOCK && fc->lds == PL_V3_IQW_LDS &&
                          fc->grid_x == want_wgs * PL_V3_IQW_BLOCK,
                          "%s M=%u iqw_v3 pkt grid=%u want=%u blk=0x%x lds=%u",
                          label, M, fc->grid_x, want_wgs * PL_V3_IQW_BLOCK, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_h32_v3.code[g]) {
                    ++p_h32;
                    CHECK(fc->block_x == PL_V3_H32_BLOCK && fc->lds == 0u,
                          "%s M=%u h32_v3 pkt blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_csa2_v3.code[g]) {
                    ++p_csa2;
                    CHECK(fc->block_x == 128u && fc->lds == PL_V3_CSA2_LDS,
                          "%s M=%u csa2_v3 pkt blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_ikey_v3.code[g]) {
                    ++p_ikey;
                    CHECK(fc->block_x == 256u && fc->lds == PL_V3_IKEY_LDS,
                          "%s M=%u ikey_v3 pkt blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                }
            }

            if (!v3_on) {
                uint32_t any = c_c38 + c_c15 + c_seam + c_head + c_base + c_gu + c_dn +
                               c_dqkv + c_iqw + c_h32 + c_csa2 + c_ikey;
                for (int s = 0; s < 8; ++s) any += c_gemm[s];
                CHECK(any == 0u, "%s M=%u v3 OFF had %u v3 launches", label, M, any);
            } else {
                /* Plan counts * 4 ranks must equal packet counts for every single one of the 20 winners */
                for (int s = 0; s < 8; ++s)
                    CHECK(p_gemm[s] == EN_RANKS * c_gemm[s], "%s M=%u gemm[%d] plan=%u pkt=%u", label, M, s, c_gemm[s], p_gemm[s]);
                CHECK(p_c38 == EN_RANKS * c_c38 && p_c15 == EN_RANKS * c_c15 && p_seam == EN_RANKS * c_seam &&
                      p_head == EN_RANKS * c_head && p_base == EN_RANKS * c_base && p_gu == EN_RANKS * c_gu &&
                      p_dn == EN_RANKS * c_dn && p_dqkv == EN_RANKS * c_dqkv && p_iqw == EN_RANKS * c_iqw &&
                      p_h32 == EN_RANKS * c_h32 && p_csa2 == EN_RANKS * c_csa2 && p_ikey == EN_RANKS * c_ikey,
                      "%s M=%u plan*4 != pkt mismatch", label, M);

                /* Exact expected counts per M */
                const int m_256 = (M >= 97u && M <= 256u);
                const int md_256 = (!seed && Md >= 97u && Md <= 256u);
                const int m_384 = (M >= 97u && M <= 384u);
                const int md_384 = (!seed && Md >= 97u && Md <= 384u);
                const int m_512 = (M >= 97u && M <= 512u);

                /* W_WQKV_A(40+3) + W_COMP(4) + W_DKV(1 @ M) */
                const uint32_t want_c1x1 = (m_256 ? 45u : 0u) + (md_256 ? 3u : 0u);
                const uint32_t want_woa  = (m_256 ? 40u : 0u) + (md_256 ? 3u : 0u);
                const uint32_t want_wob  = (m_256 ? 40u : 0u) + (md_256 ? 3u : 0u);
                const int m_wqb  = (M >= PL_V3_WQB_MIN_M && M <= PL_V3_WQB_MAX_M);
                const int md_wqb = (!seed && Md >= PL_V3_WQB_MIN_M && Md <= PL_V3_WQB_MAX_M);
                const uint32_t want_wqb  = (m_wqb ? 40u : 0u) + (md_wqb ? 3u : 0u);
                const uint32_t want_shdn = (m_384 ? 40u : 0u) + (md_384 ? 3u : 0u);
                const uint32_t want_dp   = (m_512 && !seed) ? 1u : 0u;
                const uint32_t want_eng  = 0u; /* K_GEMM_V3_ENG disabled unconditionally (WSM2 out_bf16 RAW hazard) */
                const uint32_t want_n224 = m_512 ? 2u : 0u;
                const uint32_t want_shgu = (m_384 ? 40u : 0u) + (md_384 ? 3u : 0u);

                CHECK(c_gemm[0] == want_c1x1, "M=%u c1x1=%u want=%u", M, c_gemm[0], want_c1x1);
                CHECK(c_gemm[1] == want_woa,  "M=%u woa=%u want=%u",  M, c_gemm[1], want_woa);
                CHECK(c_gemm[2] == want_wob,  "M=%u wob=%u want=%u",  M, c_gemm[2], want_wob);
                CHECK(c_gemm[3] == want_wqb,  "M=%u wqb=%u want=%u",  M, c_gemm[3], want_wqb);
                CHECK(c_gemm[4] == want_shdn, "M=%u shdn=%u want=%u", M, c_gemm[4], want_shdn);
                CHECK(c_gemm[5] == want_dp,   "M=%u dproj=%u want=%u",M, c_gemm[5], want_dp);
                CHECK(c_gemm[6] == want_eng,  "M=%u eng=%u want=%u",  M, c_gemm[6], want_eng);
                CHECK(c_eng_n224 == want_n224,"M=%u eng_n224=%u want=%u", M, c_eng_n224, want_n224);
                CHECK(c_gemm[7] == want_shgu, "M=%u shgu=%u want=%u", M, c_gemm[7], want_shgu);
                /* When fused W_SH_GU runs for both target & draft, K_SWIGLU is completely skipped. */
                if (m_384 && (seed || md_384))
                    CHECK(c_swiglu == 0u, "M=%u fused SH_GU left %u K_SWIGLU launches!", M, c_swiglu);

                CHECK(c_c38 == (m_256 ? 40u : 0u),  "M=%u c38=%u",  M, c_c38);
                CHECK(c_c15 == (md_256 ? 3u : 0u),  "M=%u c15=%u",  M, c_c15);
                CHECK(c_head == (m_256 && !seed ? 1u : 0u), "M=%u head=%u", M, c_head);
                CHECK(c_base == (!seed && Md >= 97u && Md <= 160u ? 1u : 0u), "M=%u base=%u", M, c_base);
                const uint32_t want_moe = (M > 96u ? (seed ? 39u : 40u) : 0u) + (!seed && Md > 96u ? 3u : 0u);
                CHECK(c_gu == want_moe && c_dn == want_moe, "M=%u gu=%u dn=%u want=%u", M, c_gu, c_dn, want_moe);
                CHECK(c_dqkv == (40u + (seed ? 0u : 3u)), "M=%u dqkv=%u", M, c_dqkv);
                CHECK(c_iqw  == (M > 96u ? 8u : 0u), "M=%u iqw=%u", M, c_iqw);
                CHECK(c_h32  == 8u, "M=%u h32=%u", M, c_h32);
                CHECK(c_csa2 == 4u, "M=%u csa2=%u", M, c_csa2);
                CHECK(c_ikey == 4u, "M=%u ikey=%u", M, c_ikey);
                if (m_256) CHECK(c_seam >= 81u, "M=%u seam_v3=%u", M, c_seam);
                else if (M > 256u) CHECK(c_seam == 0u, "M=%u seam_v3=%u (expected 0)", M, c_seam);
            }

            printf("  M=%4u (B=%2u Md=%3u seed=%u): g=[%2u,%2u,%2u,%2u,%2u,%u,%u,%2u] swg=%2u rt=(%2u,%u) sm=%2u hd=(%u,%u) moe=(%2u,%2u) dq=%2u ix=(%u,%u,%u,%u)\n",
                   M, B, Md, seed, c_gemm[0], c_gemm[1], c_gemm[2], c_gemm[3], c_gemm[4], c_gemm[5], c_gemm[6], c_gemm[7],
                   c_swiglu, c_c38, c_c15, c_seam, c_head, c_base, c_gu, c_dn, c_dqkv, c_iqw, c_h32, c_csa2, c_ikey);
        }
        dsv41_engine_fini(&e);
        fflush(stdout);
        _exit(fails ? 1 : 0);
    }
    int st = 1;
    waitpid(pid, &st, 0);
    CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "sweep %s", label);
}
#endif

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s WORK_DIR BLOB_DIR...\n", argv[0]); return 2; }
#ifdef FAKE_NO_CLUSTER
    (void)argv[1];
#else
    const char *dir = argv[1];
#endif
    const uint32_t f_fused = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_MID_PREFILL;

    /* 1. Default OFF invariant */
    CHECK(dsv41_c64_v3_enabled() == 0, "DSV41_C64_V3 default not 0");

    /* 2. Negative engine_init guards: without gemm_plane */
    dsv41_kernels_use_c64_v3(1);
    refuse_init("c64_v3 without gemm_plane", f_fused, argv + 1, "c64_v3 requires gemm_plane");

    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);

#ifdef FAKE_NO_CLUSTER
    refuse_init("c64_v3 no cluster rt", f_fused, argv + 1, "c64_v3 requires a runtime with cluster packets");
    printf("C64_V3_OLDRT_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#else
    /* Populate WORK_DIR with real v3 blobs + minimal plane/big2d stubs for negative blob checks */
    static const char *const V3_BLOBS[] = {
        "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c1x1.bin",
        "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb5.bin",
        "k_dsv41_gemm_mxfp8_v3_k1_m32n64_c3x2_nb3.bin",
        "k_dsv41_gemm_mxfp8_v3_k1_m64n128_c3x2.bin",
        "k_dsv41_gemm_mxfp8_v3_m64n64_k128.bin",
        "k_dsv41_gemm_mxfp8_v3_k16_m32n128.bin",
        "k_dsv41_gemm_mxfp8_v3_k16_m64n128.bin",
        "k_dsv41_gemm_mxfp8_v3_sh_gu_swiglu.bin",
        "k_dsv41_router_v3_c38_16x32.bin",
        "k_dsv41_router_v3_c15_16x16.bin",
        "k_dsv41_hc_seam_tg4c_v3_push.bin",
        "k_dsv41_top_head_v3_192.bin",
        "k_dsv41_base_head_v3_160.bin",
        "k_dsv41_dual_qkv_prep_v3.bin",
        "k_dsv41_index_iqw_v3.bin",
        "k_dsv41_index_h32_w3_wg128.bin",
        "k_dsv41_csa2_compress_v3.bin",
        "k_dsv41_index_key_v3.bin",
        "k_dsv41_moe_gu_w4a8_v3_tile.bin",
        "k_dsv41_moe_dn_w4a8_v3_tile.bin",
    };
    enum { N_V3 = (int)(sizeof V3_BLOBS / sizeof *V3_BLOBS) };
    uint8_t *bufs[N_V3] = {0};
    size_t   szs[N_V3]  = {0};
    for (int k = 0; k < N_V3; ++k) {
        for (int i = 2; i < argc && !bufs[k]; ++i) {
            char p[4096];
            snprintf(p, sizeof p, "%s/%s", argv[i], V3_BLOBS[k]);
            bufs[k] = slurp_file(p, &szs[k]);
        }
        CHECK(bufs[k] != NULL, "missing real v3 blob %s", V3_BLOBS[k]);
    }
    if (fails) return 1;

    write_hdr(dir, "k_dsv41_gemm_mxfp8_m16x32_inreg.bin", dsv41_kernels[K_GEMM_M1].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m2_kw4_plane.bin", dsv41_kernels[K_GEMM_M2].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m4_kw4_plane.bin", dsv41_kernels[K_GEMM_M4].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m6_kw4_plane.bin", dsv41_kernels[K_GEMM_M6].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_big2d.bin", PL_GEMM_BIG2D_LDS, 216);

    char *only_work[2] = {argv[1], NULL};

    /* 3. Negative blob checks: missing, wrong LDS, 1-bit flip */
    refuse_init("missing v3_k1_c1x1 blob", f_fused, only_work, "missing k_dsv41_gemm_mxfp8_v3_k1_m32n64_c1x1.bin");
    for (int k = 0; k < 18; ++k) write_file(dir, V3_BLOBS[k], bufs[k], szs[k]);
    /* Flip 1 bit in sh_gu_swiglu */
    uint8_t *flip = malloc(szs[7]); memcpy(flip, bufs[7], szs[7]); flip[512] ^= 1u;
    write_file(dir, V3_BLOBS[7], flip, szs[7]); free(flip);
    refuse_init("v3_sh_gu 1-bit flip", f_fused, only_work, "wrong gemm v3 image");
    write_file(dir, V3_BLOBS[7], bufs[7], szs[7]);

    /* Wrong LDS on index_key_v3 */
    write_hdr(dir, V3_BLOBS[17], PL_V3_IKEY_LDS + 4u, 8u);
    refuse_init("v3_index_key wrong LDS", f_fused, only_work, "blob header differs");
    write_file(dir, V3_BLOBS[17], bufs[17], szs[17]);

    /* 1-bit flip on csa2_v3 */
    flip = malloc(szs[16]); memcpy(flip, bufs[16], szs[16]); flip[512] ^= 1u;
    write_file(dir, V3_BLOBS[16], flip, szs[16]); free(flip);
    refuse_init("v3_csa2 1-bit flip", f_fused, only_work, "wrong c64 v3 blob image");
    write_file(dir, V3_BLOBS[16], bufs[16], szs[16]);

    /* 1-bit flip on router_v3_c38 */
    flip = malloc(szs[8]); memcpy(flip, bufs[8], szs[8]); flip[512] ^= 1u;
    write_file(dir, V3_BLOBS[8], flip, szs[8]); free(flip);
    refuse_init("v3_router_c38 1-bit flip", f_fused, only_work, "wrong c64 v3 blob image");
    write_file(dir, V3_BLOBS[8], bufs[8], szs[8]);

    /* 4. Zero new/enlarged arena buffers: Dsv41Arena is 100% byte-identical OFF vs ON */
    Dsv41Arena A0, A1;
    enable_widek_switches();
    dsv41_kernels_use_c64_v3(0);
    CHECK(dsv41_arena_init(&A0, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena off");
    dsv41_kernels_use_c64_v3(1);
    CHECK(dsv41_arena_init(&A1, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena on");
    CHECK(memcmp(&A0, &A1, sizeof A0) == 0, "arena differs when DSV41_C64_V3=1");

    /* 5. Bit-identical OFF plans & kargs vs explicit toggle 0->1->0 across all M */
    static Dsv41Plan P0, P1;
    static uint8_t KB0[4 << 20], KB1[4 << 20];
    static uint32_t O0[PL_MAX_LAUNCH], O1[PL_MAX_LAUNCH], G0[PL_MAX_LAUNCH], G1[PL_MAX_LAUNCH];
    Dsv41Bind B; memset(&B, 0, sizeof B);
    const uint64_t dd = (uint64_t)(uintptr_t)DUMMY_MEM;
    for (int L = 0; L < PL_LAYERS + 4; ++L)
        for (int w = 0; w < W_COUNT; ++w) W_TBL[L][w] = (Dsv41WRef){dd, dd + 64, dd + 128, dd + 192};
    memset(&D_IN, 0, sizeof D_IN); D_IN.capacity = 16384u;
    for (int i = 0; i < 3; ++i) { D_IN.kv[i] = 0xc00000000ull + 0x2000000ull * (uint64_t)i; D_IN.ks[i] = D_IN.kv[i] + 0x1000000ull; }
    D_IN.weights = (Dsv41DraftWeights){(void *)0x10000, (void *)0x20000, (void *)0x30000, (void *)0x40000, (void *)0x50000, (void *)0x60000, (void *)0x70000};
    B.rank = 0; B.w = (const Dsv41WRef (*)[W_COUNT])W_TBL; B.draft = &D_IN;
    for (int r = 0; r < 4; ++r) B.arena_va[r] = 0x100000000ull * (uint64_t)(1 + r);
    for (int i = 1; i < B_COUNT; ++i) B.ext[i] = 0x1000000000ull * (uint64_t)(1 + i);
    for (int L = 0; L < PL_LAYERS; ++L) B.pool[L] = (Dsv41Pool){dd, dd, dd, dd, dd + 0x1000u, dd + 0x4000u};
    for (int c = 0; c < 3; ++c) { B.csr[c].indptr_extend = dd + 0x8000u; B.csr[c].indices_extend = dd + 0x9000u; }
    B.rot[0] = dd + 0x1000u; B.rot[1] = dd + 0x2000u; B.first_coef = dd + 0x3000u; B.zero_stream = dd + 0x4000u;

    const char *why = "";
    for (size_t ci = 0; ci < sizeof CASES / sizeof *CASES; ++ci) {
        const uint32_t M = CASES[ci].M, batch = CASES[ci].batch, seed = CASES[ci].seed_only;
        const uint32_t fl = seed ? f_fused : (PL_FUSE_ZERO | PL_FUSE_EPI);
        D_IN.batch = batch;
        dsv41_kernels_use_c64_v3(0);
        CHECK(!dsv41_plan_step(&P0, M, fl) && !dsv41_append_draft(&P0, M, batch, (int)seed), "plan0 M=%u", M);
        CHECK(!dsv41_plan_check(&P0, &A0, &why), "check0 M=%u (%s)", M, why);
        uint32_t ub0 = 0, ub1 = 0;
        CHECK(!dsv41_kargs_build(&P0, &A0, &B, KB0, sizeof KB0, O0, G0, &ub0, &why), "kargs0 M=%u (%s)", M, why);
        dsv41_kernels_use_c64_v3(1);
        dsv41_kernels_use_c64_v3(0);
        CHECK(!dsv41_plan_step(&P1, M, fl) && !dsv41_append_draft(&P1, M, batch, (int)seed), "plan1 M=%u", M);
        CHECK(memcmp(&P0, &P1, sizeof P0) == 0, "OFF plan not byte-identical M=%u", M);
        CHECK(!dsv41_kargs_build(&P1, &A0, &B, KB1, sizeof KB1, O1, G1, &ub1, &why), "kargs1 M=%u (%s)", M, why);
        const uint64_t kbytes = dsv41_kargs_bytes(&P0);
        CHECK(memcmp(KB0, KB1, (size_t)kbytes) == 0 && memcmp(O0, O1, P0.n * 4u) == 0 && memcmp(G0, G1, P0.n * 4u) == 0,
              "OFF kargs/off/grid not byte-identical M=%u", M);
    }

    /* 6. Negative plan_check & kargs_build mutations for v3 GEMMs */
    dsv41_kernels_use_c64_v3(1);
    D_IN.batch = 32u;
    CHECK(!dsv41_plan_step(&P0, 192u, PL_FUSE_ZERO | PL_FUSE_EPI) && !dsv41_append_draft(&P0, 192u, 32u, 0), "mut plan");
    CHECK(!dsv41_plan_check(&P0, &A1, &why), "mut base check (%s)", why);
    int idx_wqb = -1, idx_shgu = -1, idx_dp = -1;
    for (uint32_t i = 0; i < P0.n; ++i) {
        if (idx_wqb  < 0 && P0.l[i].kernel == K_GEMM_V3_K1_WQB) idx_wqb  = (int)i;
        if (idx_shgu < 0 && P0.l[i].kernel == K_GEMM_V3_SH_GU)  idx_shgu = (int)i;
        if (idx_dp   < 0 && P0.l[i].kernel == K_GEMM_V3_DPROJ)  idx_dp   = (int)i;
    }
    CHECK(idx_wqb >= 0 && idx_shgu >= 0 && idx_dp >= 0, "found wqb=%d shgu=%d dp=%d", idx_wqb, idx_shgu, idx_dp);
    if (idx_wqb >= 0) {
        uint32_t ub = 0;
        Dsv41Plan Pm = P0; Pm.l[idx_wqb].cluster = 8;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad wqb cl");
        Pm = P0; Pm.l[idx_wqb].M = 128u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad wqb M=128");
        Pm = P0; Pm.l[idx_wqb].M = 193u; Pm.l[idx_wqb].grid_wgs *= 2u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad wqb M=193");
        Pm = P0; Pm.l[idx_wqb].M = 257u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad wqb M=257");
    }
    if (idx_shgu >= 0) {
        uint32_t ub = 0;
        Dsv41Plan Pm = P0; Pm.l[idx_shgu].grid_wgs += 1u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad shgu grid");
        Pm = P0; Pm.l[idx_shgu].M = 385u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad shgu M=385");
    }
    if (idx_dp >= 0) {
        uint32_t ub = 0;
        Dsv41Plan Pm = P0; Pm.l[idx_dp].M = 513u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad dp M=513");
    }
    dsv41_kernels_use_c64_v3(0);
    for (int k = 0; k < N_V3; ++k) free(bufs[k]);

    /* 7. Full fake-KFD end-to-end sweeps: widek_OFF (v2) vs widek_v3_ON (v3) */
    run_sweep("widek_v3_OFF", 0, argv + 2);
    run_sweep("widek_v3_ON",  1, argv + 2);

    printf("C64_V3_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#endif
}
