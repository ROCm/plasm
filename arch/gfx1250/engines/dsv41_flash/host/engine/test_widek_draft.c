/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU-only fake-KFD & planner verification of DSV41_WIDEK_DRAFT (DEFAULT OFF = 0):
 *   - Default OFF (0): bit-identical plans, kargs, arena, and packets to v1 (zero K_GEMM_DPROJ_WK / K_GEMM_ENG_N224).
 *   - Switch ON  (1): across M = 64, 96, 160, 192, 256, 384, 1024 (both standalone on base AND combined with new_set):
 *       1. W_DPROJ (K=15360): k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin (cluster=8, LDS=233344, grid=ceil(M/256)*160)
 *          for M in 97..1024; clean fallback for M <= 96.
 *       2. W_ENG_WKV (K=6144, 2 launches): k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin (cluster=2*ceil(M/128), LDS=308544,
 *          grid=58*cluster) for M in 97..512; clean fallback for M <= 96 and M > 512 (K_GEMM_ENG_256 or big2d).
 *       3. Dense draft GEMMs (layers 40..42, 3 x 6 = 18 launches at M_draft = 5*batch where eligible):
 *          W_WQ_B & W_WO_B -> c512_m64n128_ntrt (M_draft 129..256) / c512_m128n128 (257..512),
 *          W_WO_A, W_WQKV_A, W_SH_GU -> c512_m32n64_base (128..512), W_SH_DN -> m32x32_k4 (97..384),
 *          clean fallback for M_draft <= 96 (batch <= 19).
 *   - Zero new weight layouts & byte-identical Dsv41Arena (zero new/enlarged buffers).
 *   - Negative guards: without gemm_plane, without cluster runtime, missing/corrupt/wrong-LDS blobs, bad plan/kargs mutations.
 * Compiled with P2 limits (-DDSV41_DRAFT_MAX=170 -DDSV41_DRAFT_VERIFY_M=1024).
 * Usage: test_widek_draft WORK_DIR BLOB_DIR...
 */
#define _POSIX_C_SOURCE 200809L
#include "dsv41_engine.c"
#include "dsv41_kargs_abi.h"
#include <sys/wait.h>
#include "fake_kfd.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 50) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)

static const char *const DPROJ_NAME = "k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin";
static const char *const ENG224_NAME = "k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin";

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

static void refuse_init(const char *what, uint32_t flags, char **dirs, const char *want) {
    fflush(stdout);
    const pid_t p = fork();
    if (!p) {
        static Dsv41Engine e;
        const char *why = "accepted";
        const int r = dsv41_engine_init(&e, EN_RANKS, 1024u, flags, 4096, (const char *const *)dirs, 1, &why);
        const int ok = r && strstr(why, want);
        printf("refused: %-34s (%s)%s\n", what, why, ok ? "" : " FAIL");
        fflush(stdout);
        _exit(ok ? 0 : 1);
    }
    int st = 1;
    waitpid(p, &st, 0);
    CHECK(WIFEXITED(st) && !WEXITSTATUS(st), "%s", what);
}

#ifndef FAKE_NO_CLUSTER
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

static void enable_base_switches(void) {
    dsv41_kernels_use_gu_sh_k4();
    dsv41_kernels_use_gu_big(1); dsv41_engine_use_gu_tile(1);
    dsv41_kernels_use_dn_big(1); dsv41_engine_use_dn_tile(1);
    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_m32_mask(7);
    dsv41_kernels_use_gemm_k4_mask(15);
    dsv41_kernels_set_gemm_k4_wide(0u);
    dsv41_kernels_use_gemm_k8_mask(31);
    CHECK(dsv41_kernels_use_gemm_c512_mask(0) == 0, "c512=0");
    dsv41_kernels_use_wob_128x160(0);
    dsv41_kernels_use_engram_bigm(0);
    dsv41_kernels_use_router_v3(1); dsv41_engine_use_router_v3(1);
    dsv41_engine_use_seam_push(1);
    dsv41_kernels_use_seam_tg1(1);
    dsv41_kernels_use_seam_cluster(1);
    dsv41_kernels_use_seam_tg2(1);
    dsv41_kernels_use_seam_tg16(1);
    dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, PL_SEAM_TG8_MAX_M);
}

static void enable_new_set_switches(void) {
    enable_base_switches();
    CHECK(dsv41_kernels_use_gu_run(1) == 0, "gu_run=1");
    CHECK(dsv41_kernels_use_dn_run(1) == 0, "dn_run=1");
    dsv41_kernels_use_gemm_k4_mask(47);
    dsv41_kernels_set_gemm_k4_wide(384u);
    CHECK(dsv41_kernels_use_gemm_c512_mask(31) == 0, "c512=31");
    dsv41_kernels_use_wob_128x160(1);
    dsv41_kernels_use_engram_bigm(1);
    dsv41_kernels_use_router_bf16_tdm(1);
    dsv41_kernels_use_router_16x16(1, 256u);
    dsv41_kernels_use_seam_tg8(1, PL_SEAM_TG8_MIN_M, PL_SEAM_WIDE_TG8_MAX_M);
    dsv41_kernels_use_seam_wide(1);
    dsv41_kernels_set_seam_tg4c_max(256u);
    dsv41_kernels_use_seam_tg4c(1);
    dsv41_kernels_use_select1(1);
    dsv41_kernels_set_select1_max(256u);
}

typedef struct {
    uint32_t M, batch, seed_only;
} CaseCfg;

/* M=64 (batch 16, draft M=80), M=96 (batch 16, draft M=80), M=160 (batch 32, draft M=160),
 * M=192 (batch 32, draft M=160), M=256 (batch 48, draft M=240), M=384 (batch 64, draft M=320),
 * M=1024 (seed_only prefill batch=16). */
static const CaseCfg CASES[] = {
    {  64u, 16u, 0u},
    {  96u, 16u, 0u},
    { 160u, 32u, 0u},
    { 192u, 32u, 0u},
    { 256u, 48u, 0u},
    { 384u, 64u, 0u},
    {1024u, 16u, 1u},
};

static void run_sweep(const char *label, int new_set, int widek_on, char **dirs) {
    fflush(stdout);
    const pid_t pid = fork();
    if (!pid) {
        static Dsv41Engine e;
        const char *why = "";
        const uint32_t flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED | PL_MID_PREFILL;
        if (new_set) enable_new_set_switches();
        else enable_base_switches();
        dsv41_kernels_use_widek_draft(widek_on);

        const int rc = dsv41_engine_init(&e, EN_RANKS, 1024u, flags, 4096u, (const char *const *)dirs, 1, &why);
        CHECK(rc == 0, "%s init rc=%d (%s)", label, rc, why);
        if (rc) _exit(1);

        if (widek_on) {
            for (int g = 0; g < e.n_gpu; ++g) {
                CHECK(e.kern[K_GEMM_DPROJ_WK].code[g] != NULL, "%s dproj_wk not loaded", label);
                CHECK(e.kern[K_GEMM_ENG_N224].code[g] != NULL, "%s eng_n224 not loaded", label);
                CHECK(e.kern[K_GEMM_C512_0].code[g] != NULL, "%s c512_0 not loaded", label);
                CHECK(e.kern[K_GEMM_C512_1].code[g] != NULL, "%s c512_1 not loaded", label);
                CHECK(e.kern[K_GEMM_K4].code[g] != NULL, "%s k4 not loaded", label);
            }
            CHECK(e.kern[K_GEMM_DPROJ_WK].lds == PL_WIDEK_DPROJ_LDS && e.kern[K_GEMM_DPROJ_WK].karg == 216u, "dproj hdr");
            CHECK(e.kern[K_GEMM_ENG_N224].lds == PL_WIDEK_ENG_LDS && e.kern[K_GEMM_ENG_N224].karg == 216u, "eng224 hdr");
        } else {
            CHECK(e.kern[K_GEMM_DPROJ_WK].code[0] == NULL, "%s dproj_wk loaded when OFF", label);
            CHECK(e.kern[K_GEMM_ENG_N224].code[0] == NULL, "%s eng_n224 loaded when OFF", label);
        }

        bind_all(&e);
        printf("=== %s (new_set=%d widek=%d) ===\n", label, new_set, widek_on);
        for (size_t ci = 0; ci < sizeof CASES / sizeof *CASES; ++ci) {
            const uint32_t M = CASES[ci].M, B = CASES[ci].batch, seed = CASES[ci].seed_only;
            const uint32_t Md = seed ? 0u : 5u * B;
            e.draft_batch = B;
            e.draft_seed_only = (int)seed;
            e.draft_rows = 0;
            e.no_logits = seed ? 1u : 0u;
            D_IN.batch = B;
            fake_n = 0;
            const int sr = dsv41_engine_step(&e, M, &why);
            CHECK(sr == 0, "%s M=%u B=%u seed=%u step rc=%d (%s)", label, M, B, seed, sr, why);
            if (sr) continue;

            /* Count per-rank plan launches (plan[0]) + verify fake_log packet geometry across all 4 ranks */
            const Dsv41Plan *P = &e.plan[0];
            uint32_t p_dproj_wk = 0, p_dproj_old = 0;
            uint32_t p_eng_n224 = 0, p_eng_128 = 0, p_eng_256 = 0, p_eng_old = 0;
            uint32_t p_dr_c512_0 = 0, p_dr_c512_1 = 0, p_dr_c512_3 = 0, p_dr_k4_shdn = 0, p_dr_other = 0;
            for (uint32_t i = 0; i < P->n; ++i) {
                const Dsv41Launch *l = &P->l[i];
                if (l->wt == W_DPROJ) {
                    if (l->kernel == K_GEMM_DPROJ_WK) ++p_dproj_wk;
                    else ++p_dproj_old;
                }
                if (l->wt == W_ENG_WKV) {
                    if (l->kernel == K_GEMM_ENG_N224) ++p_eng_n224;
                    else if (l->kernel == K_GEMM_ENG_128) ++p_eng_128;
                    else if (l->kernel == K_GEMM_ENG_256) ++p_eng_256;
                    else ++p_eng_old;
                }
                if (l->layer >= PL_LAYERS && (l->wt == W_WQ_B || l->wt == W_WO_B || l->wt == W_WO_A ||
                                              l->wt == W_WQKV_A || l->wt == W_SH_GU || l->wt == W_SH_DN)) {
                    if (l->kernel == K_GEMM_C512_0) ++p_dr_c512_0;
                    else if (l->kernel == K_GEMM_C512_1) ++p_dr_c512_1;
                    else if (l->kernel == K_GEMM_C512_3) ++p_dr_c512_3;
                    else if (l->kernel == K_GEMM_K4 && l->wt == W_SH_DN) ++p_dr_k4_shdn;
                    else ++p_dr_other;
                }
            }

            /* Verify fake_kfd packet geometry & kargs for every DPROJ_WK and ENG_N224 packet */
            uint32_t pkt_dproj_wk = 0, pkt_eng_n224 = 0;
            const uint32_t want_dp_wgs = cdiv_u(M, 256u) * 160u;
            const uint32_t want_en_cl  = 2u * cdiv_u(M, 128u);
            const uint32_t want_en_wgs = 58u * want_en_cl;
            for (uint32_t i = 0; i < fake_n; ++i) {
                const FakeEnq *fc = &fake_log[i];
                const int g = fc->gpu;
                if (widek_on && fc->desc == e.kern[K_GEMM_DPROJ_WK].code[g]) {
                    ++pkt_dproj_wk;
                    CHECK(fc->grid_x == want_dp_wgs * 128u && fc->block_x == (128u | (8u << 16)) && fc->lds == PL_WIDEK_DPROJ_LDS,
                          "%s M=%u dproj_wk pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                    const GemmKargs *ka = (const GemmKargs *)fc->karg;
                    CHECK(ka->M == (int)M && ka->N == 5120 && ka->Kp == 15360 && ka->groups == 1 &&
                          ka->out_bf16 == 0 && ka->kslices == 1 && ka->ldx == 15360 && ka->ldy == 5120 &&
                          ka->epi.mode == EPI_NONE, "%s M=%u dproj_wk kargs", label, M);
                } else if (widek_on && fc->desc == e.kern[K_GEMM_ENG_N224].code[g]) {
                    ++pkt_eng_n224;
                    CHECK(fc->grid_x == want_en_wgs * 128u && fc->block_x == (128u | (want_en_cl << 16)) && fc->lds == PL_WIDEK_ENG_LDS,
                          "%s M=%u eng_n224 pkt grid=%u blk=0x%x lds=%u", label, M, fc->grid_x, fc->block_x, fc->lds);
                    const GemmKargs *ka = (const GemmKargs *)fc->karg;
                    CHECK(ka->M == (int)M && ka->N == 25600 && ka->Kp == 6144 && ka->groups == 1 &&
                          ka->out_bf16 == 1 && ka->kslices == 1 && ka->ldx == 6144 && ka->ldy == 25600 &&
                          ka->epi.mode == EPI_NONE, "%s M=%u eng_n224 kargs", label, M);
                }
            }

            /* Exact dispatch count assertions */
            const uint32_t want_dp = (widek_on && M >= PL_WIDEK_DPROJ_MIN_M && M <= PL_WIDEK_DPROJ_MAX_M) ? 1u : 0u;
            const uint32_t want_en = (widek_on && M >= PL_WIDEK_ENG_MIN_M && M <= PL_WIDEK_ENG_MAX_M) ? 2u : 0u;
            CHECK(p_dproj_wk == want_dp && p_dproj_old == (1u - want_dp) && pkt_dproj_wk == EN_RANKS * want_dp,
                  "%s M=%u dproj_wk=%u old=%u pkt=%u", label, M, p_dproj_wk, p_dproj_old, pkt_dproj_wk);
            CHECK(p_eng_n224 == want_en && pkt_eng_n224 == EN_RANKS * want_en,
                  "%s M=%u eng_n224=%u pkt=%u", label, M, p_eng_n224, pkt_eng_n224);
            if (!want_en) {
                if (new_set && M >= 384u && M <= 512u) CHECK(p_eng_128 == 2u, "%s M=%u eng128", label, M);
                else if (new_set && M > 512u)          CHECK(p_eng_256 == 2u, "%s M=%u eng256", label, M);
                else                                   CHECK(p_eng_old == 2u, "%s M=%u eng_old", label, M);
            }
            if (!seed) {
                const int dr_fast = (widek_on || new_set) && Md >= 128u;
                if (dr_fast && Md <= 256u) {
                    /* 3 draft layers: 3*(WO_A, WQKV_A, SH_GU)=9 on c512_0, 3*(WQ_B, WO_B)=6 on c512_1, 3*SH_DN=3 on k4 = 18 */
                    CHECK(p_dr_c512_0 == 9u && p_dr_c512_1 == 6u && p_dr_c512_3 == 0u && p_dr_k4_shdn == 3u && p_dr_other == 0u,
                          "%s M=%u Md=%u draft=(%u,%u,%u,%u,other=%u)", label, M, Md, p_dr_c512_0, p_dr_c512_1, p_dr_c512_3, p_dr_k4_shdn, p_dr_other);
                } else if (dr_fast && Md <= 384u) {
                    CHECK(p_dr_c512_0 == 9u && p_dr_c512_1 == 0u && p_dr_c512_3 == 6u && p_dr_k4_shdn == 3u && p_dr_other == 0u,
                          "%s M=%u Md=%u draft=(%u,%u,%u,%u,other=%u)", label, M, Md, p_dr_c512_0, p_dr_c512_1, p_dr_c512_3, p_dr_k4_shdn, p_dr_other);
                } else {
                    CHECK(p_dr_c512_0 == 0u && p_dr_c512_1 == 0u && p_dr_c512_3 == 0u,
                          "%s M=%u Md=%u unexpected draft c512=(%u,%u,%u)", label, M, Md, p_dr_c512_0, p_dr_c512_1, p_dr_c512_3);
                }
            }
            printf("  M=%4u (B=%2u Md=%3u seed=%u): dproj(wk=%u old=%u) eng(n224=%u 128=%u 256=%u old=%u) draft(c0=%u c1=%u c3=%u k4=%u oth=%u)\n",
                   M, B, Md, seed, p_dproj_wk, p_dproj_old, p_eng_n224, p_eng_128, p_eng_256, p_eng_old,
                   p_dr_c512_0, p_dr_c512_1, p_dr_c512_3, p_dr_k4_shdn, p_dr_other);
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
    const char *dir = argv[1];
    const uint32_t f_fused = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_MID_PREFILL;

    /* 1. Default OFF invariant */
    CHECK(dsv41_widek_draft_enabled() == 0, "DSV41_WIDEK_DRAFT default not 0");

    uint8_t *real_dp = NULL, *real_en = NULL, *real_k4 = NULL, *real_c[4] = {0};
    size_t sz_dp = 0, sz_en = 0, sz_k4 = 0, sz_c[4] = {0};
    static const char *const C512_NAMES[4] = {
        "k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2.bin",
        "k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x2.bin",
        "k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x1.bin",
        "k_dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2.bin",
    };
    for (int i = 2; i < argc; ++i) {
        char p[4096];
        if (!real_dp) { snprintf(p, sizeof p, "%s/%s", argv[i], DPROJ_NAME); real_dp = slurp_file(p, &sz_dp); }
        if (!real_en) { snprintf(p, sizeof p, "%s/%s", argv[i], ENG224_NAME); real_en = slurp_file(p, &sz_en); }
        if (!real_k4) { snprintf(p, sizeof p, "%s/k_dsv41_gemm_mxfp8_m32x32_k4.bin", argv[i]); real_k4 = slurp_file(p, &sz_k4); }
        for (int s = 0; s < 4; ++s) if (!real_c[s]) { snprintf(p, sizeof p, "%s/%s", argv[i], C512_NAMES[s]); real_c[s] = slurp_file(p, &sz_c[s]); }
    }
    CHECK(real_dp && real_en && real_k4 && real_c[0] && real_c[1] && real_c[2] && real_c[3], "missing real blobs");
    if (fails) return 1;

    /* Minimal valid headers in WORK_DIR for non-widek plane/big2d blobs */
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m16x32_inreg.bin", dsv41_kernels[K_GEMM_M1].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m2_kw4_plane.bin", dsv41_kernels[K_GEMM_M2].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m4_kw4_plane.bin", dsv41_kernels[K_GEMM_M4].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_m6_kw4_plane.bin", dsv41_kernels[K_GEMM_M6].lds, 216);
    write_hdr(dir, "k_dsv41_gemm_mxfp8_big2d.bin", PL_GEMM_BIG2D_LDS, 216);
    write_file(dir, "k_dsv41_gemm_mxfp8_m32x32_k4.bin", real_k4, sz_k4);
    for (int s = 0; s < 4; ++s) write_file(dir, C512_NAMES[s], real_c[s], sz_c[s]);

    /* 2. Negative engine_init guards: without gemm_plane */
    dsv41_kernels_use_widek_draft(1);
    refuse_init("widek_draft without gemm_plane", f_fused, argv + 1, "widek_draft requires gemm_plane");

    dsv41_engine_use_gemm_plane(1);
    dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
    dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1);

#ifdef FAKE_NO_CLUSTER
    refuse_init("widek_draft no cluster rt", f_fused, argv + 1, "widek_draft requires a runtime with cluster packets");
    free(real_dp); free(real_en); free(real_k4);
    for (int s = 0; s < 4; ++s) free(real_c[s]);
    printf("WIDEK_DRAFT_OLDRT_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#else
    char *only_work[2] = {argv[1], NULL};

    /* 3. Negative blob checks: missing, wrong LDS, 1-bit flip for BOTH new wide-K blobs */
    refuse_init("missing dproj_wk blob", f_fused, only_work, "missing k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin");
    write_file(dir, DPROJ_NAME, real_dp, sz_dp);
    refuse_init("missing eng_n224 blob", f_fused, only_work, "missing k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin");
    write_file(dir, ENG224_NAME, real_en, sz_en);

    write_hdr(dir, DPROJ_NAME, PL_WIDEK_DPROJ_LDS + 4, 216);
    refuse_init("dproj_wk wrong LDS", f_fused, only_work, "blob header differs");
    uint8_t *flip = malloc(sz_dp); memcpy(flip, real_dp, sz_dp); flip[512] ^= 1u;
    write_file(dir, DPROJ_NAME, flip, sz_dp); free(flip);
    refuse_init("dproj_wk 1-bit flip", f_fused, only_work, "wrong gemm dproj_wk image");
    write_file(dir, DPROJ_NAME, real_dp, sz_dp);

    write_hdr(dir, ENG224_NAME, PL_WIDEK_ENG_LDS + 4, 216);
    refuse_init("eng_n224 wrong LDS", f_fused, only_work, "blob header differs");
    flip = malloc(sz_en); memcpy(flip, real_en, sz_en); flip[512] ^= 1u;
    write_file(dir, ENG224_NAME, flip, sz_en); free(flip);
    refuse_init("eng_n224 1-bit flip", f_fused, only_work, "wrong engram n224 image");
    write_file(dir, ENG224_NAME, real_en, sz_en);

    /* 4. Zero new/enlarged arena buffers: Dsv41Arena is 100% byte-identical OFF vs ON */
    Dsv41Arena A0, A1;
    dsv41_kernels_use_widek_draft(0);
    CHECK(dsv41_arena_init(&A0, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena off");
    dsv41_kernels_use_widek_draft(1);
    CHECK(dsv41_arena_init(&A1, 1024u, dsv41_moe_tasks_bound(1024u)) == 0, "arena on");
    CHECK(memcmp(&A0, &A1, sizeof A0) == 0, "arena differs when DSV41_WIDEK_DRAFT=1");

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
        dsv41_kernels_use_widek_draft(0);
        CHECK(!dsv41_plan_step(&P0, M, fl) && !dsv41_append_draft(&P0, M, batch, (int)seed), "plan0 M=%u", M);
        CHECK(!dsv41_plan_check(&P0, &A0, &why), "check0 M=%u (%s)", M, why);
        uint32_t ub0 = 0, ub1 = 0;
        CHECK(!dsv41_kargs_build(&P0, &A0, &B, KB0, sizeof KB0, O0, G0, &ub0, &why), "kargs0 M=%u (%s)", M, why);
        dsv41_kernels_use_widek_draft(1);
        dsv41_kernels_use_widek_draft(0);
        CHECK(!dsv41_plan_step(&P1, M, fl) && !dsv41_append_draft(&P1, M, batch, (int)seed), "plan1 M=%u", M);
        CHECK(memcmp(&P0, &P1, sizeof P0) == 0, "OFF plan not byte-identical M=%u", M);
        CHECK(!dsv41_kargs_build(&P1, &A0, &B, KB1, sizeof KB1, O1, G1, &ub1, &why), "kargs1 M=%u (%s)", M, why);
        const uint64_t kbytes = dsv41_kargs_bytes(&P0);
        CHECK(memcmp(KB0, KB1, (size_t)kbytes) == 0 && memcmp(O0, O1, P0.n * 4u) == 0 && memcmp(G0, G1, P0.n * 4u) == 0,
              "OFF kargs/off/grid not byte-identical M=%u", M);
    }

    /* 6. Negative plan_check & kargs_build mutations for K_GEMM_DPROJ_WK & K_GEMM_ENG_N224 */
    dsv41_kernels_use_widek_draft(1);
    D_IN.batch = 32u;
    CHECK(!dsv41_plan_step(&P0, 192u, PL_FUSE_ZERO | PL_FUSE_EPI) && !dsv41_append_draft(&P0, 192u, 32u, 0), "mut plan");
    int idx_dp = -1, idx_en = -1;
    for (uint32_t i = 0; i < P0.n; ++i) {
        if (idx_dp < 0 && P0.l[i].kernel == K_GEMM_DPROJ_WK) idx_dp = (int)i;
        if (idx_en < 0 && P0.l[i].kernel == K_GEMM_ENG_N224) idx_en = (int)i;
    }
    CHECK(idx_dp >= 0 && idx_en >= 0, "found dp=%d en=%d", idx_dp, idx_en);
    if (idx_dp >= 0) {
        uint32_t ub = 0;
        Dsv41Plan Pm = P0; Pm.l[idx_dp].cluster = 4;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad dp cluster");
        Pm = P0; Pm.l[idx_dp].M = 96u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad dp M=96");
        Pm = P0; Pm.l[idx_dp].grid_wgs = 320u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad dp grid");
    }
    if (idx_en >= 0) {
        uint32_t ub = 0;
        Dsv41Plan Pm = P0; Pm.l[idx_en].cluster = 6;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad en cluster");
        Pm = P0; Pm.l[idx_en].M = 513u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad en M=513");
        Pm = P0; Pm.l[idx_en].M = 96u;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad en M=96");
        Pm = P0; Pm.l[idx_en].epi = 1;
        CHECK(dsv41_plan_check(&Pm, &A1, &why) != 0 && dsv41_kargs_build(&Pm, &A1, &B, KB0, sizeof KB0, O0, G0, &ub, &why) != 0, "bad en epi");
    }
    dsv41_kernels_use_widek_draft(0);

    free(real_dp); free(real_en); free(real_k4);
    for (int s = 0; s < 4; ++s) free(real_c[s]);

    /* 7. Full fake-KFD end-to-end sweeps: base OFF, base ON, new_set OFF (v1), new_set ON (v2) */
    run_sweep("base_OFF",    0, 0, argv + 2);
    run_sweep("base_ON",     0, 1, argv + 2);
    run_sweep("new_set_OFF", 1, 0, argv + 2);
    run_sweep("new_set_ON",  1, 1, argv + 2);

    printf("WIDEK_DRAFT_%s (fails=%d)\n", fails ? "FAIL" : "OK", fails);
    return fails ? 1 : 0;
#endif
}
