/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU-only fake-KFD & planner verification of DSV41_C64_V4 (DEFAULT OFF = 0):
 *   - Default OFF (0): zero v4 blobs loaded, zero v4 launches, bit-identical plans/kargs/arena vs v3.
 *   - Zero new weight layouts & byte-identical Dsv41Arena (memcmp(arena_off, arena_on) == 0).
 *   - Negative guards: without c64_v3, without gemm_plane, without cluster runtime (FAKE_NO_CLUSTER),
 *     missing/wrong-LDS/1-bit-flip across all 5 v4 blobs, and bad plan_check mutations.
 *   - Full fake-KFD end-to-end sweeps across M = 64, 96, 160, 192, 256, 384, 1024 (with full draft + index):
 *       * Verifies dsv41_plan_check PASS and staged-vs-direct index identity (ix_publish == direct) on every M.
 *       * Verifies exact dispatch counts, grids, blocks, LDS, and kernargs for ALL 4 v4 winners:
 *           1. Lock-free 2-launch select2 s2_c32_q12_bw (M <= 384: filter LDS 12336 + root LDS 12616,
 *              q12 G=6/12/2, boosted want, clean fallback at M=1024).
 *           2. MoE GU N=32 b128 (M > 256: T*3 WGs, blk 192, LDS 99328; keeps v3 GU W6 T*6 at M in 97..256).
 *           3. MoE DN b128 STH=4 (M > 96: T*10 WGs drop-in, blk 256, LDS 104448, w2_s_row_bytes=20).
 *           4. Index H32 p2 hybrid w3_c4_vopd (phase 2 layers 24,28,32,36: blk 32, LDS 0, grid >> 2,
 *              tile_shift - 2 & tile_mask; keeps v3 w3_wg128_xrow on p0/p1 layers 2,8,14,20).
 * Compiled with P2 limits (-DDSV41_DRAFT_MAX=170 -DDSV41_DRAFT_VERIFY_M=1024).
 * Usage: test_c64_v4 WORK_DIR BLOB_DIR...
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

static void rm_file(const char *dir, const char *name) {
    char p[4096];
    snprintf(p, sizeof p, "%s/%s", dir, name);
    remove(p);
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
        printf("refused: %-42s (%s)%s\n", what, why, ok ? "" : " FAIL");
        fflush(stdout);
        _exit(ok ? 0 : 1);
    }
    int st = 1;
    waitpid(p, &st, 0);
    CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "%s", what);
}

#ifndef FAKE_NO_CLUSTER
static void enable_v3_switches(uint32_t sel1_max) {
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
    dsv41_kernels_set_select1_max(sel1_max);
    dsv41_kernels_use_widek_draft(1);
    dsv41_kernels_use_c64_v3(1);
}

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
static Dsv41IndexStage *ix_stage;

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
    ix_stage = aligned_alloc(64, ((sizeof(Dsv41IndexStage) + 63u) & ~63ull));
    CHECK(ix_stage != NULL, "ix_stage alloc");
    memset(ix_stage, 0, sizeof *ix_stage);
    ix_stage->tiles = aligned_alloc(64, IX_MAX_TILES * sizeof(Dsv41IndexTile));
    ix_stage->capacity = IX_MAX_TILES;
    CHECK(ix_stage->tiles != NULL, "ix_stage tiles alloc");
}

typedef struct {
    uint32_t M, batch, seed_only;
} CaseCfg;

static const CaseCfg CASES[] = {
    {  64u, 16u, 0u},  /* Md=80  (select2 + h32_p2; MoE <=96 fallback) */
    {  96u, 16u, 0u},  /* Md=80  (select2 + h32_p2; MoE <=96 fallback) */
    { 128u, 24u, 0u},  /* Md=120 (W_WQ_B boundary: M=128 & Md=120 must fall back to C512_0; other v3 GEMMs active) */
    { 129u, 32u, 0u},  /* Md=160 (W_WQ_B boundary: M=129 & Md=160 use v3_k1_m64n128_c3x2, zero empty WGs) */
    { 160u, 32u, 0u},  /* Md=160 (select2 + dn_v4 + h32_p2; gu keeps v3 W6; wqb v3_k1_m64n128_c3x2) */
    { 192u, 32u, 0u},  /* Md=160 (W_WQ_B upper boundary: M=192 & Md=160 use v3_k1_m64n128_c3x2, zero empty WGs) */
    { 193u, 40u, 0u},  /* Md=200 (W_WQ_B boundary: M=193 & Md=200 must fall back to C512_1; other v3 GEMMs active) */
    { 256u, 48u, 0u},  /* Md=240 (select2 + dn_v4 + h32_p2; gu keeps v3 W6; wqb fallback to C512_1) */
    { 384u, 64u, 0u},  /* Md=320 (all 4 v4 winners active: select2 + gu_v4 + dn_v4 + h32_p2.) */
    {1024u, 16u, 1u},  /* seed_only prefill (gu_v4 + dn_v4 + h32_p2; select falls back >384) */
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
    e->index_stage = ix_stage;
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

static void run_sweep(const char *label, int v4_on, char **dirs) {
    fflush(stdout);
    const pid_t pid = fork();
    if (!pid) {
        fails = 0;
        setenv("DSV41_INDEX_CHECK", "1", 1); /* also verifies staged ix_publish == direct expansion. */
        static Dsv41Engine e;
        const char *why = "";
        const uint32_t flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED | PL_MID_PREFILL;
        enable_v3_switches(v4_on ? 384u : 256u);
        dsv41_kernels_use_c64_v4(v4_on);

        const int rc = dsv41_engine_init(&e, EN_RANKS, 1024u, flags, 4096u, (const char *const *)dirs, 1, &why);
        CHECK(rc == 0, "%s init rc=%d (%s)", label, rc, why);
        if (rc) _exit(1);

        if (v4_on) {
            for (int g = 0; g < e.n_gpu; ++g) {
                CHECK(e.kern_sel2_filter_v4.code[g] != NULL, "%s sel2_filter_v4 not loaded", label);
                CHECK(e.kern_sel2_root_v4.code[g]   != NULL, "%s sel2_root_v4 not loaded", label);
                CHECK(e.kern_moe_gu_v4.code[g]      != NULL, "%s moe_gu_v4 not loaded", label);
                CHECK(e.kern_h32_v4.code[g]         != NULL, "%s h32_v4 not loaded", label);
            }
            CHECK(e.kern_big[K_MOE_GU].lds == PL_V3_GU_LDS, "v3 gu_big lds=%u", e.kern_big[K_MOE_GU].lds);
            CHECK(e.kern_moe_gu_v4.lds == PL_V4_GU_LDS, "v4 gu lds=%u", e.kern_moe_gu_v4.lds);
            CHECK(e.kern_big[K_MOE_DN].lds == PL_V4_DN_LDS, "v4 dn lds=%u", e.kern_big[K_MOE_DN].lds);
        } else {
            CHECK(e.kern_sel2_filter_v4.code[0] == NULL && e.kern_sel2_root_v4.code[0] == NULL &&
                  e.kern_moe_gu_v4.code[0] == NULL && e.kern_h32_v4.code[0] == NULL,
                  "%s v4 sidecar loaded when OFF", label);
            CHECK(e.kern_big[K_MOE_DN].lds == PL_V3_DN_LDS, "v3 dn lds=%u when v4 OFF", e.kern_big[K_MOE_DN].lds);
        }

        bind_all(&e);
        printf("=== %s (v4=%d) ===\n", label, v4_on);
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

            const Dsv41Plan *P = &e.plan[0];
            CHECK(dsv41_plan_check(P, &e.arena, &why) == 0, "%s M=%u plan_check (%s)", label, M, why);

            uint32_t c_s2f = 0, c_s2r = 0, c_s1 = 0, c_sel = 0;
            uint32_t c_gu_v4 = 0, c_gu_v3 = 0, c_dn_v4 = 0, c_dn_v3 = 0;
            uint32_t c_h32_v4 = 0, c_h32_v3 = 0;
            uint32_t c_wqb_v3 = 0, c_wqb_c0 = 0, c_wqb_c1 = 0, c_woa_v3 = 0, c_wob_v3 = 0, c_eng_v3 = 0, c_eng_n224 = 0;
            for (uint32_t i = 0; i < P->n; ++i) {
                const Dsv41Launch *l = &P->l[i];
                if (dsv41_launch_sel2_filter_v4(l))      ++c_s2f;
                else if (dsv41_launch_sel2_root_v4(l))   ++c_s2r;
                else if (l->kernel == K_SELECT1)         ++c_s1;
                if (l->kernel == K_SELECT)               ++c_sel;
                if (dsv41_launch_moe_gu_v4(l))           ++c_gu_v4;
                if (dsv41_launch_moe_gu_v3(l))           ++c_gu_v3;
                if (dsv41_launch_moe_dn_v4(l))           ++c_dn_v4;
                if (dsv41_launch_moe_dn_v3(l))           ++c_dn_v3;
                if (dsv41_launch_h32_v4(l))              ++c_h32_v4;
                if (dsv41_launch_h32_v3(l))              ++c_h32_v3;
                if (l->kernel == K_GEMM_V3_K1_WQB) {
                    ++c_wqb_v3;
                    CHECK(l->M >= PL_V3_WQB_MIN_M && l->M <= PL_V3_WQB_MAX_M && l->cluster == 6u,
                          "%s M=%u unexpected wqb_v3 launch M=%u cl=%u", label, M, l->M, l->cluster);
                }
                if (l->wt == W_WQ_B && l->kernel == K_GEMM_C512_0) ++c_wqb_c0;
                if (l->wt == W_WQ_B && l->kernel == K_GEMM_C512_1) ++c_wqb_c1;
                if (l->kernel == K_GEMM_V3_K1_WOA) ++c_woa_v3;
                if (l->kernel == K_GEMM_V3_K1_WOB) ++c_wob_v3;
                if (l->kernel == K_GEMM_V3_ENG)    ++c_eng_v3;
                if (l->kernel == K_GEMM_ENG_N224)  ++c_eng_n224;
            }
            CHECK(c_eng_v3 == 0u, "%s M=%u K_GEMM_V3_ENG dispatched (%u)!", label, M, c_eng_v3);
            CHECK(c_eng_n224 == ((M >= 97u && M <= 512u) ? 2u : 0u),
                  "%s M=%u eng_n224=%u", label, M, c_eng_n224);
            const uint32_t want_wqb_v3 = (M >= PL_V3_WQB_MIN_M && M <= PL_V3_WQB_MAX_M ? 40u : 0u) +
                                         (!seed && Md >= PL_V3_WQB_MIN_M && Md <= PL_V3_WQB_MAX_M ? 3u : 0u);
            const uint32_t want_wo_v3  = (M >= PL_V3_MIN_M && M <= PL_V3_GEMM_MAX_M ? 40u : 0u) +
                                         (!seed && Md >= PL_V3_MIN_M && Md <= PL_V3_GEMM_MAX_M ? 3u : 0u);
            CHECK(c_wqb_v3 == want_wqb_v3, "%s M=%u wqb_v3=%u want=%u", label, M, c_wqb_v3, want_wqb_v3);
            CHECK(c_woa_v3 == want_wo_v3 && c_wob_v3 == want_wo_v3,
                  "%s M=%u woa=%u wob=%u want=%u (PL_V3_GEMM_MAX_M intact)", label, M, c_woa_v3, c_wob_v3, want_wo_v3);
            if (M == 128u) CHECK(c_wqb_v3 == 0u && c_wqb_c0 == 40u, "%s M=128 wqb_v3=%u c0=%u", label, c_wqb_v3, c_wqb_c0);
            if (M == 129u) CHECK(c_wqb_v3 == 43u && c_wqb_c0 == 0u && c_wqb_c1 == 0u, "%s M=129 wqb_v3=%u", label, c_wqb_v3);
            if (M == 192u) CHECK(c_wqb_v3 == 43u && c_wqb_c0 == 0u && c_wqb_c1 == 0u, "%s M=192 wqb_v3=%u", label, c_wqb_v3);
            if (M == 193u) CHECK(c_wqb_v3 == 0u && c_wqb_c1 == 43u, "%s M=193 wqb_v3=%u c1=%u", label, c_wqb_v3, c_wqb_c1);

            uint32_t p_s2f = 0, p_s2r = 0, p_gu_v4 = 0, p_gu_v3 = 0, p_dn_v4 = 0, p_h32_v4 = 0, p_h32_v3 = 0, p_wqb_v3 = 0;
            for (uint32_t i = 0; i < fake_n; ++i) {
                const FakeEnq *fc = &fake_log[i];
                const int g = fc->gpu;
                if (!v4_on) continue;
                if (fc->desc == e.kern_sel2_filter_v4.code[g]) {
                    ++p_s2f;
                    CHECK(fc->block_x == PL_SEL1_BLOCK && fc->lds == PL_V4_SEL2_FILTER_LDS,
                          "%s M=%u s2f blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                    const Dsv41Select1Args *sa = (const Dsv41Select1Args *)fc->karg;
                    CHECK(sa->count_a == M && sa->groups_a >= 2u && sa->groups_a <= 12u,
                          "%s M=%u s2f count_a=%u ga=%u gb=%u", label, M, sa->count_a, sa->groups_a, sa->groups_b);
                    /* Check q12 schedule at T~142K: ga in {6, 12, 2}, gb in {0, 7} */
                    CHECK(sa->groups_a == 6u || sa->groups_a == 12u || sa->groups_a == 2u,
                          "%s M=%u s2f unexpected ga=%u", label, M, sa->groups_a);
                    CHECK(sa->groups_b == 0u || sa->groups_b == 7u,
                          "%s M=%u s2f unexpected gb=%u", label, M, sa->groups_b);
                    /* Verify boosted want & quads <= 12 on task 0 */
                    const Dsv41Select1Task *t0 = sa->tasks;
                    CHECK(t0 && t0->quads >= 1u && t0->quads <= 12u && t0->cap_shift <= 9u,
                          "%s M=%u s2f t0 quads=%u cap_shift=%u", label, M, t0 ? t0->quads : 0u, t0 ? t0->cap_shift : 0u);
                    if (sa->groups_a == 6u)       CHECK(t0->want == 207u && t0->cap_shift == 8u, "p0 want=%u cs=%u", t0->want, t0->cap_shift);
                    else if (sa->groups_a == 12u) CHECK(t0->want == 192u && t0->cap_shift == 8u, "p1 want=%u cs=%u", t0->want, t0->cap_shift);
                    else if (sa->groups_a == 2u)  CHECK(t0->want == 432u && t0->cap_shift == 9u, "p2 want=%u cs=%u", t0->want, t0->cap_shift);
                } else if (fc->desc == e.kern_sel2_root_v4.code[g]) {
                    ++p_s2r;
                    CHECK(fc->block_x == PL_SEL1_BLOCK && fc->lds == PL_V4_SEL2_ROOT_LDS,
                          "%s M=%u s2r blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                    const Dsv41Select1Args *sa = (const Dsv41Select1Args *)fc->karg;
                    const uint32_t roots = sa->groups_b ? (2u * M) : M;
                    CHECK(fc->grid_x == roots * PL_SEL1_BLOCK,
                          "%s M=%u s2r grid=%u want=%u", label, M, fc->grid_x, roots * PL_SEL1_BLOCK);
                } else if (fc->desc == e.kern_moe_gu_v4.code[g]) {
                    ++p_gu_v4;
                    CHECK(fc->block_x == PL_GU_BIG_BLOCK && fc->lds == PL_V4_GU_LDS,
                          "%s M=%u gu_v4 blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                    const Dsv41MoeGuArgs *ga = (const Dsv41MoeGuArgs *)fc->karg;
                    CHECK(ga->H == 5120u && ga->I_local == 576u && fc->grid_x == ga->n_tasks * 3u * 192u,
                          "%s M=%u gu_v4 H=%u I=%u grid=%u T=%u", label, M, ga->H, ga->I_local, fc->grid_x, ga->n_tasks);
                } else if (fc->desc == e.kern_big[K_MOE_GU].code[g]) {
                    ++p_gu_v3;
                    CHECK(fc->block_x == PL_GU_BIG_BLOCK && fc->lds == PL_V3_GU_LDS,
                          "%s M=%u gu_v3 blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern_big[K_MOE_DN].code[g]) {
                    ++p_dn_v4;
                    CHECK(fc->block_x == PL_DN_BIG_BLOCK && fc->lds == PL_V4_DN_LDS,
                          "%s M=%u dn_v4 blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                    const Dsv41MoeDnArgs *da = (const Dsv41MoeDnArgs *)fc->karg;
                    CHECK(da->w2_s_row_bytes == 20u && da->w2_row_bytes == 320u && fc->grid_x == da->n_tasks * 10u * 256u,
                          "%s M=%u dn_v4 w2s=%u w2r=%u grid=%u T=%u", label, M, da->w2_s_row_bytes, da->w2_row_bytes, fc->grid_x, da->n_tasks);
                } else if (fc->desc == e.kern_h32_v4.code[g]) {
                    ++p_h32_v4;
                    CHECK(fc->block_x == PL_V4_H32_P2_BLOCK && fc->lds == 0u,
                          "%s M=%u h32_v4 blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                    const Dsv41ScoreArgs *ha = (const Dsv41ScoreArgs *)fc->karg;
                    /* p2 has 256 tiles -> base tile_shift=8 -> w3_c4_vopd tile_shift=6, tile_mask=63 */
                    CHECK(ha->tile_shift == 6u && ha->tile_mask == 63u,
                          "%s M=%u h32_v4 shift=%u mask=%u (want 6, 63)", label, M, ha->tile_shift, ha->tile_mask);
                } else if (fc->desc == e.kern_h32_v3.code[g]) {
                    ++p_h32_v3;
                    CHECK(fc->block_x == PL_V3_H32_BLOCK && fc->lds == 0u,
                          "%s M=%u h32_v3 blk=0x%x lds=%u", label, M, fc->block_x, fc->lds);
                } else if (fc->desc == e.kern[K_GEMM_V3_K1_WQB].code[g]) {
                    ++p_wqb_v3;
                    const uint32_t want_blk = PL_V3_GEMM_BLOCK | (6u << 16);
                    CHECK(fc->block_x == want_blk && fc->lds == PL_V3_K1_WQB_LDS &&
                          fc->grid_x == 192u * PL_V3_GEMM_BLOCK,
                          "%s M=%u wqb_v3 pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                }
            }
            if (v4_on) CHECK(p_wqb_v3 == EN_RANKS * c_wqb_v3, "%s M=%u wqb_v3 pkt=%u want=%u", label, M, p_wqb_v3, EN_RANKS * c_wqb_v3);

            if (!v4_on) {
                CHECK(c_s2f == 0u && c_s2r == 0u && c_gu_v4 == 0u && c_dn_v4 == 0u && c_h32_v4 == 0u,
                      "%s M=%u v4 OFF had v4 launches", label, M);
                CHECK(c_h32_v3 == 8u, "%s M=%u v4 OFF h32_v3=%u", label, M, c_h32_v3);
            } else {
                CHECK(p_s2f == EN_RANKS * c_s2f && p_s2r == EN_RANKS * c_s2r &&
                      p_gu_v4 == EN_RANKS * c_gu_v4 && p_gu_v3 == EN_RANKS * c_gu_v3 &&
                      p_dn_v4 == EN_RANKS * c_dn_v4 && p_h32_v4 == EN_RANKS * c_h32_v4 &&
                      p_h32_v3 == EN_RANKS * c_h32_v3,
                      "%s M=%u plan*4 != pkt mismatch", label, M);

                const uint32_t want_s2    = (M <= 384u) ? 8u : 0u;
                const uint32_t want_gu_v4 = (M > 256u ? (seed ? 39u : 40u) : 0u) + (!seed && Md > 256u ? 3u : 0u);
                const uint32_t want_gu_v3 = (M > 96u && M <= 256u ? 40u : 0u) + (!seed && Md > 96u && Md <= 256u ? 3u : 0u);
                const uint32_t want_dn_v4 = (M > 96u ? (seed ? 39u : 40u) : 0u) + (!seed && Md > 96u ? 3u : 0u);

                CHECK(c_s2f == want_s2 && c_s2r == want_s2 && c_s1 == 0u,
                      "M=%u s2f=%u s2r=%u s1=%u want=%u", M, c_s2f, c_s2r, c_s1, want_s2);
                if (M > 384u) CHECK(c_sel > 0u, "M=%u expected K_SELECT fallback", M);
                else          CHECK(c_sel == 0u, "M=%u unexpected K_SELECT=%u", M, c_sel);
                CHECK(c_gu_v4 == want_gu_v4 && c_gu_v3 == want_gu_v3,
                      "M=%u gu_v4=%u(want %u) gu_v3=%u(want %u)", M, c_gu_v4, want_gu_v4, c_gu_v3, want_gu_v3);
                CHECK(c_dn_v4 == want_dn_v4 && c_dn_v3 == 0u,
                      "M=%u dn_v4=%u(want %u) dn_v3=%u", M, c_dn_v4, want_dn_v4, c_dn_v3);
                CHECK(c_h32_v4 == 4u && c_h32_v3 == 4u,
                      "M=%u h32_v4=%u h32_v3=%u (want 4, 4)", M, c_h32_v4, c_h32_v3);
            }

            printf("  M=%4u (B=%2u Md=%3u seed=%u): sel2=(%u,%u) sel1=%u ksel=%2u | gu_v4=%2u gu_v3=%2u | dn_v4=%2u dn_v3=%2u | h32_v4=%u h32_v3=%u | wqb_v3=%2u\n",
                   M, B, Md, seed, c_s2f, c_s2r, c_s1, c_sel, c_gu_v4, c_gu_v3, c_dn_v4, c_dn_v3, c_h32_v4, c_h32_v3, c_wqb_v3);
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
    CHECK(dsv41_c64_v4_enabled() == 0, "DSV41_C64_V4 default not 0");

    /* 2. Negative engine_init guards: without c64_v3, without gemm_plane, without cluster runtime */
    dsv41_kernels_use_c64_v4(1);
    refuse_init("c64_v4 without c64_v3", f_fused, argv + 1, "c64_v4 requires DSV41_C64_V3=1");

    dsv41_kernels_use_c64_v3(1);
    refuse_init("c64_v4 without gemm_plane", f_fused, argv + 1, "requires gemm_plane");

    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);

#ifdef FAKE_NO_CLUSTER
    refuse_init("c64_v4 no cluster rt", f_fused, argv + 1, "requires a runtime with cluster packets");
    printf("C64_V4_OLDRT_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#else
    /* Populate WORK_DIR with real v3 + v4 blobs + minimal stubs for negative blob checks */
    static const char *const ALL_BLOBS[] = {
        /* 0..19: v3 blobs (including select1, gu_v3, dn_v3) */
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
        "k_dsv41_top_head_v3_192.bin",
        "k_dsv41_base_head_v3_160.bin",
        "k_dsv41_dual_qkv_prep_v3.bin",
        "k_dsv41_index_iqw_v3.bin",
        "k_dsv41_index_h32_w3_wg128.bin",
        "k_dsv41_csa2_compress_v3.bin",
        "k_dsv41_index_key_v3.bin",
        "k_dsv41_moe_gu_w4a8_v3_tile.bin",
        "k_dsv41_select1.bin",
        /* 19..23: the 5 new v4 blobs */
        "k_dsv41_select2_v4_filter.bin",
        "k_dsv41_select2_v4_root.bin",
        "k_dsv41_moe_gu_w4a8_v4_n32_tile.bin",
        "k_dsv41_moe_dn_w4a8_v4_b128_tile.bin",
        "k_dsv41_index_h32_w3_c4.bin",
    };
    enum { N_ALL = (int)(sizeof ALL_BLOBS / sizeof *ALL_BLOBS), I_V4 = 19 };
    uint8_t *bufs[N_ALL] = {0};
    size_t   szs[N_ALL]  = {0};
    for (int k = 0; k < N_ALL; ++k) {
        for (int i = 2; i < argc && !bufs[k]; ++i) {
            char p[4096];
            snprintf(p, sizeof p, "%s/%s", argv[i], ALL_BLOBS[k]);
            bufs[k] = slurp_file(p, &szs[k]);
        }
        CHECK(bufs[k] != NULL, "missing real blob %s", ALL_BLOBS[k]);
    }
    if (fails) return 1;

    write_hdr(dir, "k_dsv41_gemm_mxfp8_m16x32_inreg.bin", dsv41_kernels[K_GEMM_M1].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m2_kw4_plane.bin", dsv41_kernels[K_GEMM_M2].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m4_kw4_plane.bin", dsv41_kernels[K_GEMM_M4].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m6_kw4_plane.bin", dsv41_kernels[K_GEMM_M6].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_big2d.bin", PL_GEMM_BIG2D_LDS, 216);
    for (int k = 0; k < N_ALL; ++k) write_file(dir, ALL_BLOBS[k], bufs[k], szs[k]);

    dsv41_kernels_use_gu_big(1); dsv41_engine_use_gu_tile(1);
    dsv41_kernels_use_dn_big(1); dsv41_engine_use_dn_tile(1);
    dsv41_kernels_use_select1(1);

    char *only_work[2] = {argv[1], NULL};

    /* 3. Negative blob checks on all 5 v4 blobs: missing, wrong LDS, 1-bit flip */
    static const char *const V4_MISS[5] = {
        "missing k_dsv41_select2_v4_filter.bin",
        "missing k_dsv41_select2_v4_root.bin",
        "missing k_dsv41_moe_gu_w4a8_v4_n32_tile.bin",
        "missing k_dsv41_moe_dn_w4a8_v4_b128_tile.bin",
        "missing k_dsv41_index_h32_w3_c4.bin",
    };
    static const char *const V4_FLIP[5] = {
        "wrong c64 v3 blob image",
        "wrong c64 v3 blob image",
        "wrong c64 v3 blob image",
        "wrong moe dn_v4 image",
        "wrong c64 v3 blob image",
    };
    for (int j = 0; j < 5; ++j) {
        const int idx = I_V4 + j;
        rm_file(dir, ALL_BLOBS[idx]);
        refuse_init(ALL_BLOBS[idx], f_fused, only_work, V4_MISS[j]);
        uint8_t *flip = malloc(szs[idx]);
        memcpy(flip, bufs[idx], szs[idx]);
        flip[512] ^= 1u;
        write_file(dir, ALL_BLOBS[idx], flip, szs[idx]);
        free(flip);
        refuse_init("1-bit flip v4 blob", f_fused, only_work, V4_FLIP[j]);
        write_file(dir, ALL_BLOBS[idx], bufs[idx], szs[idx]);
    }
    write_hdr(dir, ALL_BLOBS[I_V4 + 0], PL_V4_SEL2_FILTER_LDS + 4u, 24u);
    refuse_init("sel2_filter wrong LDS", f_fused, only_work, "blob header differs");
    write_file(dir, ALL_BLOBS[I_V4 + 0], bufs[I_V4 + 0], szs[I_V4 + 0]);

    write_hdr(dir, ALL_BLOBS[I_V4 + 2], PL_V4_GU_LDS + 4u, 112u);
    refuse_init("moe_gu_v4 wrong LDS", f_fused, only_work, "blob header differs");
    write_file(dir, ALL_BLOBS[I_V4 + 2], bufs[I_V4 + 2], szs[I_V4 + 2]);

    write_hdr(dir, ALL_BLOBS[I_V4 + 3], PL_V4_DN_LDS + 4u, 176u);
    refuse_init("moe_dn_v4 wrong LDS", f_fused, only_work, "blob header differs");
    write_file(dir, ALL_BLOBS[I_V4 + 3], bufs[I_V4 + 3], szs[I_V4 + 3]);

    /* 4. Zero new/enlarged arena buffers: Dsv41Arena is 100% byte-identical OFF vs ON */
    for (int m_i = 0; m_i < 2; ++m_i) {
        const uint32_t s1_max = m_i ? 384u : 256u;
        Dsv41Arena A0, A1;
        enable_v3_switches(s1_max);
        dsv41_kernels_use_c64_v4(0);
        CHECK(dsv41_arena_init(&A0, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena off s1=%u", s1_max);
        dsv41_kernels_use_c64_v4(1);
        CHECK(dsv41_arena_init(&A1, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena on s1=%u", s1_max);
        CHECK(memcmp(&A0, &A1, sizeof A0) == 0, "arena differs when DSV41_C64_V4=1 (s1=%u)", s1_max);
    }

    /* 5. Bit-identical OFF plans & kargs vs explicit toggle 0->1->0 across all M */
    Dsv41Arena A0;
    enable_v3_switches(256u);
    dsv41_kernels_use_c64_v4(0);
    CHECK(dsv41_arena_init(&A0, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena base");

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
        dsv41_kernels_use_c64_v4(0);
        CHECK(!dsv41_plan_step(&P0, M, fl) && !dsv41_append_draft(&P0, M, batch, (int)seed), "plan0 M=%u", M);
        CHECK(!dsv41_plan_check(&P0, &A0, &why), "check0 M=%u (%s)", M, why);
        uint32_t ub0 = 0, ub1 = 0;
        CHECK(!dsv41_kargs_build(&P0, &A0, &B, KB0, sizeof KB0, O0, G0, &ub0, &why), "kargs0 M=%u (%s)", M, why);
        dsv41_kernels_use_c64_v4(1);
        dsv41_kernels_use_c64_v4(0);
        CHECK(!dsv41_plan_step(&P1, M, fl) && !dsv41_append_draft(&P1, M, batch, (int)seed), "plan1 M=%u", M);
        CHECK(memcmp(&P0, &P1, sizeof P0) == 0, "OFF plan not byte-identical M=%u", M);
        CHECK(!dsv41_kargs_build(&P1, &A0, &B, KB1, sizeof KB1, O1, G1, &ub1, &why), "kargs1 M=%u (%s)", M, why);
        const uint64_t kbytes = dsv41_kargs_bytes(&P0);
        CHECK(memcmp(KB0, KB1, (size_t)kbytes) == 0 && memcmp(O0, O1, P0.n * 4u) == 0 && memcmp(G0, G1, P0.n * 4u) == 0,
              "OFF kargs/off/grid not byte-identical M=%u", M);
    }

    /* 6. Negative plan_check & kargs_build mutations for v4 + W_WQ_B 129..192 guard */
    enable_v3_switches(384u);
    dsv41_kernels_use_c64_v4(1);
    Dsv41Arena A384;
    CHECK(dsv41_arena_init(&A384, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena 384");
    D_IN.batch = 64u;
    CHECK(!dsv41_plan_step(&P0, 384u, PL_FUSE_ZERO | PL_FUSE_EPI) && !dsv41_append_draft(&P0, 384u, 64u, 0), "mut plan 384");
    CHECK(!dsv41_plan_check(&P0, &A384, &why), "mut check 384 (%s)", why);
    int idx_gu = -1, idx_h32_p0 = -1;
    for (uint32_t i = 0; i < P0.n; ++i) {
        if (idx_gu < 0 && P0.l[i].kernel == K_MOE_GU) idx_gu = (int)i;
        if (idx_h32_p0 < 0 && P0.l[i].kernel == K_INDEX_H32 && P0.l[i].layer == 2u) idx_h32_p0 = (int)i;
    }
    CHECK(idx_gu >= 0 && idx_h32_p0 >= 0, "found gu=%d h32_p0=%d", idx_gu, idx_h32_p0);
    if (idx_gu >= 0) {
        Dsv41Plan Pm = P0; Pm.l[idx_gu].grid_wgs *= 2u; /* T*6 instead of T*3 */
        CHECK(dsv41_plan_check(&Pm, &A384, &why) != 0, "bad gu_v4 T*6 grid accepted");
        Pm = P0; Pm.l[idx_gu].lds = PL_V3_GU_LDS;
        CHECK(dsv41_plan_check(&Pm, &A384, &why) != 0, "bad gu_v4 v3 LDS accepted");
    }
    if (idx_h32_p0 >= 0) {
        Dsv41Plan Pm = P0; Pm.l[idx_h32_p0].epi = 1u; /* v4 p2 tag on p0 layer 2 */
        CHECK(dsv41_plan_check(&Pm, &A384, &why) != 0, "bad h32_v4 on p0 accepted");
    }
    /* Explicit W_WQ_B 129..192 negative mutations in BOTH plan_check and kargs_build */
    D_IN.batch = 32u;
    CHECK(!dsv41_plan_step(&P0, 192u, PL_FUSE_ZERO | PL_FUSE_EPI) && !dsv41_append_draft(&P0, 192u, 32u, 0), "mut plan 192");
    CHECK(!dsv41_plan_check(&P0, &A384, &why), "mut check 192 (%s)", why);
    int idx_wqb = -1;
    for (uint32_t i = 0; i < P0.n; ++i)
        if (P0.l[i].kernel == K_GEMM_V3_K1_WQB) { idx_wqb = (int)i; break; }
    CHECK(idx_wqb >= 0, "found wqb at M=192");
    if (idx_wqb >= 0) {
        uint32_t ub = 0;
        Dsv41Plan Pm = P0; Pm.l[idx_wqb].M = 128u;
        CHECK(dsv41_plan_check(&Pm, &A384, &why) != 0, "wqb M=128 accepted by plan_check");
        CHECK(dsv41_kargs_build(&Pm, &A384, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "wqb M=128 accepted by kargs_build");
        Pm = P0; Pm.l[idx_wqb].M = 193u; Pm.l[idx_wqb].grid_wgs *= 2u; /* valid grid formula for M=193 so M bound itself rejects */
        CHECK(dsv41_plan_check(&Pm, &A384, &why) != 0, "wqb M=193 accepted by plan_check");
        CHECK(dsv41_kargs_build(&Pm, &A384, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "wqb M=193 accepted by kargs_build");
    }
    dsv41_kernels_use_c64_v4(0);
    for (int k = 0; k < N_ALL; ++k) free(bufs[k]);

    /* 7. Full fake-KFD end-to-end sweeps: v3 (v4_OFF) vs v4 (v4_ON) */
    run_sweep("c64_v4_OFF", 0, argv + 2);
    run_sweep("c64_v4_ON",  1, argv + 2);

    printf("C64_V4_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#endif
}
