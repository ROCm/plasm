/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Native CPU unit test for DSV41_FUSE_MIXED (wide p2 build, vrows=384, seed-only 16-run cap).
 */
#define _POSIX_C_SOURCE 200809L
#include "dsv41_serve.h"
#include "dsv41_engine_text.h"
#include "dsv41_engine.h"
#include "dsv41_text.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CHECK(c, ...) do { if (!(c)) { fprintf(stderr, "FAIL %s:%d: ", __FILE__, __LINE__); fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); return 1; } } while (0)

typedef uint32_t U;
#define POOL 2048
#define MPR  128

static U g_lut[129280];
static Dsv41EngramSpec g_spec[2];
static float *g_rot, *g_rot_yarn;
static Dsv41Engine g_e;
static Dsv41EngineText g_x;
static Dsv41Serve g_sv;
static U g_bt_full[64][MPR], g_bt_swa[64][MPR];
static U g_out[32][64], g_nout[32], g_done[32];

static U truth(U q, U pos) { return 100u + (q * 131u + pos * 17u) % 60000u; }

static void on_emit(void *ctx, uint64_t req_id, U tok, int stop) {
    (void)ctx;
    U q = (U)(req_id - 1000u);
    if (q < 32u && g_nout[q] < 64u) g_out[q][g_nout[q]++] = tok;
    if (q < 32u && stop) g_done[q]++;
}

static int fake_device(void *ctx, Dsv41Engine *en, Dsv41EngineText *xx) {
    (void)ctx;
    const Dsv41TextBatch *t = &xx->t;
    for (int r = 0; r < en->n_rank; ++r) {
        U *top = dsv41_engine_buf(en, r, B_TOP_IDS);
        U *dk  = dsv41_engine_buf(en, r, B_DKEEP);
        U *dn  = dsv41_engine_buf(en, r, B_DNEXT);
        for (U j = 0; j < t->batch; ++j) {
            const Dsv41DraftRun *run = &t->wire.runs[j];
            const U slot = (U)(t->live[j] - g_sv.st);
            const U q = (U)(g_sv.reqs[slot].req_id - 1000u);
            const U p0 = t->before[j].position;
            if (xx->seed_head) top[j] = truth(q, p0 + run->width);
            else for (U h = 0; h < run->width; ++h) top[run->first + h] = truth(q, p0 + h + 1);
            if (j < t->verifies) {
                U keep = 1;
                while (keep < run->width && t->tokens[run->first + keep] == top[run->first + keep - 1]) keep++;
                dk[j] = keep;
                dn[6 * j] = top[run->first + keep - 1];
                for (U k = 1; k < 6; ++k) dn[6 * j + k] = truth(q, p0 + keep + k);
            }
        }
        *(U *)dsv41_engine_buf(en, r, B_LAMPORT_ERR) = 0;
        *(U *)dsv41_engine_buf(en, r, B_DERR) = 0;
    }
    return 0;
}

static void fill_binds(uint8_t *dummy) {
    static Dsv41WRef W[PL_LAYERS + 4][W_COUNT];
    static Dsv41IndexTile tiles[1 << 16];
    const uint64_t d = (uint64_t)(uintptr_t)dummy;
    for (int L = 0; L < PL_LAYERS + 4; ++L)
        for (int k = 0; k < W_COUNT; ++k) W[L][k] = (Dsv41WRef){d, d + 64, d + 128, d + 192};
    for (int r = 0; r < g_e.n_rank; ++r) {
        Dsv41Bind *b = &g_e.bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])W;
        for (int L = 0; L < PL_LAYERS; ++L) {
            Dsv41Pool *p = &b->pool[L];
            p->swa_kv = d; p->swa_sc = d; p->comp_kv = d; p->comp_sc = d; p->prev_v = d + 0x10000; p->prev_g = d + 0x20000;
        }
        for (int c = 0; c < 3; ++c) {
            b->csr[c].indptr_prefix = d; b->csr[c].indices_prefix = d; b->csr[c].indptr_extend = d; b->csr[c].indices_extend = d;
        }
        for (int c = 0; c < 2; ++c) { b->csa2[c].emit = d; b->csa2[c].tail = d; }
        for (int i = 0; i < B_COUNT; ++i) if (!g_e.arena.size[i]) b->ext[i] = d;
        void **wp = (void **)&g_x.d[r].weights;
        for (size_t i = 0; i < sizeof g_x.d[r].weights / sizeof(void *); ++i) wp[i] = dummy;
        for (int i = 0; i < 3; ++i) { g_x.d[r].kv[i] = d + 4096u * i; g_x.d[r].ks[i] = d + 4096u * i + 2048; }
        for (int l = 0; l < 2; ++l) { g_x.g[r].table_w[l] = d; g_x.g[r].table_s[l] = d; g_x.g[r].gw[l] = d; }
        Dsv41IndexSetup *in = &g_x.in[r];
        memset(in, 0, sizeof *in);
        in->pages = POOL; in->tiles = tiles; in->tile_count = 1 << 16; in->words = 1000000;
        in->candidates = (void *)0x500000000000ull; in->candidate_count = 1 << 20;
        for (int j = 0; j < 4; ++j) { in->index_k[j] = 0x330000000000ull + j * 0x100000000ull; in->index_ks[j] = in->index_k[j] + 0x80000000; }
        in->rot = g_rot_yarn; in->rot_rows = g_e.max_pos;
        if (!g_x.out[r]) g_x.out[r] = aligned_alloc(64, (sizeof(Dsv41IndexBound) + 63) & ~(size_t)63);
        memset(g_x.out[r], 0, sizeof(Dsv41IndexBound));
        if (!g_x.wire[r]) g_x.wire[r] = aligned_alloc(64, (sizeof(Dsv41TextWire) + 63) & ~(size_t)63);
    }
}

static int run_mixed_case(const char *bdir, uint8_t *dummy, int fuse_on, U *out_big, U *out_mixed, U *out_steps) {
    static U prompt[4][512];
    memset(g_out, 0, sizeof g_out);
    memset(g_nout, 0, sizeof g_nout);
    memset(g_done, 0, sizeof g_done);
    const char *why = NULL;
    const char *dirs[2] = {bdir, NULL};
    CHECK(dsv41_engine_init(&g_e, EN_RANKS, 1024, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_MID_PREFILL | PL_SEED_HEAD, 4096, dirs, 1, &why) == 0, "engine init: %s", why);
    fill_binds(dummy);
    dsv41_serve_big(1024);
    dsv41_serve_big_mixed(256);
    CHECK(dsv41_serve_wide_decode(64) == 0, "wide decode 64");
    dsv41_serve_fuse_mixed((U)fuse_on);
    const Dsv41TextConfig cfg = {g_lut, g_spec, g_rot, 4096, 0, 0};
    CHECK(dsv41_serve_init(&g_sv, &g_e, &g_x, &cfg, 64, MPR, POOL, &g_bt_full[0][0], &g_bt_swa[0][0], 129200, &why) == 0, "serve init: %s", why);
    g_sv.wait = fake_device; g_sv.emit = on_emit;
    for (U p = 0; p < 32; ++p) prompt[0][p] = truth(0, p);
    for (U p = 0; p < 400; ++p) prompt[1][p] = truth(1, p);
    CHECK(dsv41_serve_submit(&g_sv, 1000, prompt[0], 32, 20) >= 0, "submit 0");
    CHECK(dsv41_serve_iteration(&g_sv, &why) > 0, "iter 0: %s", why);
    CHECK(g_sv.reqs[0].state == SV_DECODING, "q0 not decoding");
    CHECK(dsv41_serve_submit(&g_sv, 1001, prompt[1], 400, 8) >= 0, "submit 1");
    uint64_t b0 = g_sv.big_steps, m0 = g_sv.mixed_steps, s0 = g_sv.steps;
    CHECK(dsv41_serve_iteration(&g_sv, &why) > 0, "mixed iter: %s", why);
    *out_big = (U)(g_sv.big_steps - b0);
    *out_mixed = (U)(g_sv.mixed_steps - m0);
    *out_steps = (U)(g_sv.steps - s0);
    CHECK(g_nout[1] == 0, "premature token emitted for non-final fused seed chunk: nout=%u", g_nout[1]);
    for (int it = 0; it < 200; ++it) {
        int rc = dsv41_serve_iteration(&g_sv, &why);
        CHECK(rc >= 0, "drain iter %d: %s", it, why);
        if (rc == 0) break;
    }
    CHECK(g_nout[0] == 20 && g_done[0] == 1, "q0 nout=%u done=%u", g_nout[0], g_done[0]);
    CHECK(g_nout[1] == 8 && g_done[1] == 1, "q1 nout=%u done=%u", g_nout[1], g_done[1]);
    for (U g = 0; g < 20; ++g) CHECK(g_out[0][g] == truth(0, 32 + g), "q0 mismatch at %u", g);
    for (U g = 0; g < 8; ++g) CHECK(g_out[1][g] == truth(1, 400 + g), "q1 mismatch at %u", g);
    dsv41_engine_fini(&g_e);
    return 0;
}

static int run_pure_seed_17_cap(const char *bdir, uint8_t *dummy) {
    static U prompt[20][32];
    memset(g_out, 0, sizeof g_out);
    memset(g_nout, 0, sizeof g_nout);
    memset(g_done, 0, sizeof g_done);
    const char *why = NULL;
    const char *dirs[2] = {bdir, NULL};
    CHECK(dsv41_engine_init(&g_e, EN_RANKS, 1024, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_MID_PREFILL | PL_SEED_HEAD, 4096, dirs, 1, &why) == 0, "engine init: %s", why);
    fill_binds(dummy);
    dsv41_serve_big(1024);
    dsv41_serve_big_mixed(0);
    CHECK(dsv41_serve_wide_decode(64) == 0, "wide decode 64");
    dsv41_serve_fuse_mixed(1);
    const Dsv41TextConfig cfg = {g_lut, g_spec, g_rot, 4096, 0, 0};
    CHECK(dsv41_serve_init(&g_sv, &g_e, &g_x, &cfg, 64, MPR, POOL, &g_bt_full[0][0], &g_bt_swa[0][0], 129200, &why) == 0, "serve init: %s", why);
    g_sv.wait = fake_device; g_sv.emit = on_emit;
    for (U q = 0; q < 17; ++q) {
        for (U p = 0; p < 16; ++p) prompt[q][p] = truth(q, p);
        CHECK(dsv41_serve_submit(&g_sv, 1000 + q, prompt[q], 16, 1) >= 0, "submit %u", q);
    }
    int rc = dsv41_serve_iteration(&g_sv, &why);
    CHECK(rc >= 2 && g_sv.big_steps >= 1, "pure-seed 17 runs MUST still split (seed-only 16 cap): rc=%d big_steps=%llu",
          rc, (unsigned long long)g_sv.big_steps);
    for (U q = 0; q < 17; ++q) CHECK(g_nout[q] == 1 && g_done[q] == 1 && g_out[q][0] == truth(q, 16), "seed17 q=%u bad", q);
    dsv41_engine_fini(&g_e);
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "usage: %s ENGRAM_LUT BLOB_DIR\n", argv[0]); return 2; }
    FILE *f = fopen(argv[1], "rb");
    CHECK(f && fread(g_lut, sizeof g_lut, 1, f) == 1, "read LUT");
    fclose(f);
    g_rot = malloc(4096ull * 64 * sizeof(float));
    g_rot_yarn = malloc(4096ull * 64 * sizeof(float));
    dsv41_rope_table(g_rot, 4096, 0);
    dsv41_rope_table(g_rot_yarn, 4096, 1);
    CHECK(dsv41_engram_init_spec(1, 2, g_spec) == 0 && dsv41_engram_init_spec(14, 2, g_spec + 1) == 0, "engram spec");
    uint8_t *dummy = aligned_alloc(4096, 1 << 20);
    memset(dummy, 0, 1 << 20);

    U b_off = 0, m_off = 0, s_off = 0, b_on = 0, m_on = 0, s_on = 0;
    CHECK(run_mixed_case(argv[2], dummy, 0, &b_off, &m_off, &s_off) == 0, "fuse=0 failed");
    CHECK(b_off == 1 && m_off == 0 && s_off == 2, "fuse=0 expected big=1 mixed=0 steps=2, got %u/%u/%u", b_off, m_off, s_off);
    CHECK(run_mixed_case(argv[2], dummy, 1, &b_on, &m_on, &s_on) == 0, "fuse=1 failed");
    CHECK(b_on == 0 && m_on == 1 && s_on == 1, "fuse=1 expected big=0 mixed=1 steps=1, got %u/%u/%u", b_on, m_on, s_on);
    CHECK(run_pure_seed_17_cap(argv[2], dummy) == 0, "pure seed 17 cap failed");
    printf("FUSE_ROWS_OK (fuse=0 splits big=1+ver=1; fuse=1 fuses 1 mixed step bit-exact; pure-seed 17-run cap preserved PASS)\n");
    return 0;
}
