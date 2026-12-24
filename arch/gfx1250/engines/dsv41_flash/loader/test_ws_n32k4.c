/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * n32k4 weight scales in the loader: allocations and bytes for every mask (headers only), then real scales of
 * layers 0 and 40 against the compact copy, and refusals. CPU only.  test_ws_n32k4 [MODEL_DIR] */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "dsv41_model_loader.h"
#include "dsv41_ws_n32k4.h"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { if (fails++ < 20) { printf("  FAIL " __VA_ARGS__); printf("\n"); } } } while (0)
static const struct { int wt; uint32_t G, N, Kp; } SH[4] = {{W_WQKV_A, 1, 1792, 5120}, {W_WQ_B, 1, 8192, 1280}, {W_WO_A, 2, 1024, 4096}, {W_WO_B, 1, 5120, 2048}};

static uint64_t live, next_va = 1ull << 32, dry;
static void *a_vram(void *c, int r, size_t n, uint64_t *va) {
    (void)c; (void)r; live += n;
    if (dry) { *va = next_va; next_va += (n + 4095) & ~4095ull; return NULL; }
    void *p = aligned_alloc(4096, (n + 4095) & ~(size_t)4095);
    if (p) memset(p, 0xEE, n);
    *va = (uint64_t)(uintptr_t)p; return p;
}
static void f_vram(void *c, int r, void *p, size_t n) { (void)c; (void)r; live -= n; free(p); }
static void *a_host(void *c, size_t n, uint64_t *va) { return a_vram(c, 0, n, va); }
static void f_host(void *c, void *p, size_t n) { f_vram(c, 0, p, n); }
static const Dsv41MemOps ops = {NULL, a_vram, f_vram, a_host, f_host, NULL, NULL};

static const uint8_t *at(uint64_t va) { return (const uint8_t *)(uintptr_t)va; }

int main(int argc, char **argv) {
    char err[512] = "";
    Dsv41LoadConfig c;
    memset(&c, 0, sizeof c);
    c.model_dir = argc > 1 ? argv[1] : "/mnt/data/models/DeepSeek-V4.1-Flash";
    c.max_m = PL_MAX_M; c.max_ctx = 65536; c.dry_plan_only = 1; c.plane_gemm = 1; c.skip_header_verify = 1;
    static Dsv41Model m, z;
    dry = 1;
    uint64_t base = 0;
    size_t base_n = 0;
    for (int mask = 0; mask <= WS_N32K4_MASK; ++mask) {
        c.ws_n32k4 = mask;
        if (dsv41_model_load(&c, &ops, &m, err, sizeof err)) { printf("load mask %d: %s\nWS_N32K4_LOADER_FAIL\n", mask, err); return 1; }
        uint64_t want = 0, layers = 0, holes = 0;
        for (int r = 0; r < 4; ++r) for (int L = 0; L < (int)DSV41_MODEL_LAYERS; ++L) for (int s = 0; s < 4; ++s) {
            const int on = ((mask >> s) & 1) && m.w[r][L][SH[s].wt].b;
            holes += (m.ws_n32k4[r][L][s] != 0) != on;
            if (on && !r) { want += (uint64_t)SH[s].G * SH[s].N * SH[s].Kp / 32; ++layers; }
        }
        if (!mask) { base = m.weight_vram_per_rank[0]; base_n = m.n_allocs; }
        CHECK(!holes && m.ws_n32k4_vram_per_rank == want && m.n_allocs == base_n + 4 * layers, "mask %d: %llu holes, %llu bytes, want %llu", mask,
              (unsigned long long)holes, (unsigned long long)m.ws_n32k4_vram_per_rank, (unsigned long long)want);
        for (int r = 0; r < 4; ++r) CHECK(m.weight_vram_per_rank[r] == base + want, "mask %d rank %d: ledger", mask, r);
        printf("mask %-2d: %3llu copies, %8llu bytes per rank (compact weights %.3f GB)\n", mask, (unsigned long long)layers, (unsigned long long)want, base / 1e9);
        dsv41_model_free(&m);
        CHECK(!live, "mask %d: %llu bytes leaked", mask, (unsigned long long)live);
    }
    static const struct { int mask, plane; } bad[] = {{16, 1}, {-1, 1}, {1, 0}};
    for (int i = 0; i < 3; ++i) {
        c.ws_n32k4 = bad[i].mask; c.plane_gemm = bad[i].plane; err[0] = 0;
        CHECK(dsv41_model_load(&c, &ops, &m, err, sizeof err) < 0 && !live, "mask %d plane %d accepted", bad[i].mask, bad[i].plane);
        printf("refused: mask %d plane %d (%s)\n", bad[i].mask, bad[i].plane, err);
    }
    /* real scales */
    dry = 0;
    c.dry_plan_only = 0; c.skip_header_verify = 0; c.plane_gemm = 1; c.layer_mask = 1ull | 1ull << 40;
    c.skip_engram_tables = 1; c.skip_global_weights = 1; c.max_ctx = 0;
    c.ws_n32k4 = 0;
    if (dsv41_model_load(&c, &ops, &z, err, sizeof err)) { printf("load: %s\nWS_N32K4_LOADER_FAIL\n", err); return 1; }
    c.ws_n32k4 = WS_N32K4_MASK;
    if (dsv41_model_load(&c, &ops, &m, err, sizeof err)) { printf("load: %s\nWS_N32K4_LOADER_FAIL\n", err); return 1; }
    static const int Ls[2] = {0, 40};
    for (int l = 0; l < 2; ++l) for (int s = 0; s < 4; ++s) {
        const int L = Ls[l];
        const uint32_t G = SH[s].G, N = SH[s].N, Kp = SH[s].Kp, cs = G * (N / 32) * (Kp / 32);
        uint64_t miss = 0;
        int distinct = 0;
        for (int r = 0; r < 4; ++r) {
            const uint8_t *b = at(m.w[r][L][SH[s].wt].b), *e = at(m.ws_n32k4[r][L][s]);
            CHECK(!memcmp(b, at(z.w[r][L][SH[s].wt].b), cs) && !memcmp(at(m.w[r][L][SH[s].wt].a), at(z.w[r][L][SH[s].wt].a), (size_t)G * N * Kp),
                  "layer %d weight %d rank %d: compact weights changed", L, SH[s].wt, r);
            for (uint32_t g = 0; g < G; ++g) for (uint32_t n = 0; n < N; ++n) for (uint32_t k = 0; k < Kp; k += 32)
                miss += e[(size_t)g * (N / 32) * Kp + (size_t)(n / 32) * Kp + k / 128 * 128 + n % 32 * 4 + k % 128 / 32] !=
                        b[(size_t)g * (N / 32) * (Kp / 32) + (n / 32) * (Kp / 32) + k / 32];
            for (uint32_t i = 1; i < cs; ++i) distinct |= b[i] != b[0];
            if (G == 2) CHECK(memcmp(b, b + cs / 2, cs / 2), "layer %d: the two groups have equal scales, stride not tested", L);
        }
        CHECK(!miss && distinct, "layer %d weight %d: %llu wrong bytes, distinct %d", L, SH[s].wt, (unsigned long long)miss, distinct);
        printf("layer %-2d weight %d, 4 ranks: %u compact -> %u n32k4 bytes, every byte %s\n", L, SH[s].wt, cs, cs * 32, miss ? "FAIL" : "PASS");
    }
    dsv41_model_free(&m); dsv41_model_free(&z);
    CHECK(!live, "%llu bytes leaked", (unsigned long long)live);
    printf(fails ? "WS_N32K4_LOADER_FAIL (%d)\n" : "WS_N32K4_LOADER_OK\n", fails);
    return fails != 0;
}
