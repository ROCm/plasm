// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// draft_weights.head64 on the real checkpoint (layer 0 + global weights): every element equals the row-major head
// at dsv41_head64_index(), and nothing is allocated without tile_head. CPU only.
#include "dsv41_model_loader.h"
#include "dsv41_head64.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static void *get(void *c, int r, size_t n, uint64_t *va) {
    (void)c; (void)r; void *p = 0;
    assert(!posix_memalign(&p, 256, n ? n : 256)); memset(p, 0xcc, n); *va = (uint64_t)(uintptr_t)p; return p;
}
static void put(void *c, int r, void *p, size_t n) { (void)c; (void)r; (void)n; free(p); }
static void *hget(void *c, size_t n, uint64_t *va) { return get(c, 0, n, va); }
static void hput(void *c, void *p, size_t n) { put(c, 0, p, n); }
int main(int argc, char **argv) {
    Dsv41MemOps mem = {.alloc_vram = get, .free_vram = put, .alloc_host = hget, .free_host = hput};
    for (int tile = 0; tile < 2; ++tile) {
        Dsv41LoadConfig cfg = {.model_dir = argc > 1 ? argv[1] : "/mnt/data/models/DeepSeek-V4.1-Flash", .layer_mask = 1,
                               .skip_engram_tables = 1, .max_m = 16, .max_ctx = 1024, .tile_head = tile};
        static Dsv41Model m; char err[512];
        if (dsv41_model_load(&cfg, &mem, &m, err, sizeof err)) { fprintf(stderr, "load: %s\n", err); return 1; }
        size_t bad = 0;
        for (int r = 0; r < 4; ++r) {
            const unsigned short *h = m.draft_weights[r].head, *t = m.draft_weights[r].head64;
            if (!tile) { assert(!t); continue; }
            assert(t && !((uintptr_t)t & 255));
            for (size_t row = 0; row < 32320; ++row)
                for (unsigned k = 0; k < 5120; ++k)
                    bad += h[row * 5120 + k] != t[row / 64 * 64 * 5120 + dsv41_head64_index((unsigned)(row % 64), k)];
        }
        if (bad) { fprintf(stderr, "HEAD64_LOAD_BAD %zu\n", bad); return 1; }
        dsv41_model_free(&m);
    }
    puts("HEAD64_LOAD_OK 4 ranks x 32320 x 5120");
}
