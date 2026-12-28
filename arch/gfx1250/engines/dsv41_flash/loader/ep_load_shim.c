// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

/* Test shim for test_ep_experts.py: run the model loader with heap memory in place of VRAM and expose its buffers. */
#include <stdio.h>
#include <stdlib.h>
#include "dsv41_model_loader.h"
#define API __attribute__((visibility("default")))

static void *va_alloc(void *c, int rank, size_t n, uint64_t *va) {
    (void)rank;
    if (c) { static uint64_t next = 1ull << 40; *va = next; next += (n + 4095) & ~4095ull; return NULL; }  /* dry plan */
    void *p = aligned_alloc(4096, (n + 4095) & ~(size_t)4095);
    if (p) for (size_t i = 0; i < n; i += 4096) ((volatile uint8_t *)p)[i] = 0xEE;
    *va = (uint64_t)(uintptr_t)p;
    return p;
}
static void va_free(void *c, int rank, void *p, size_t n) { (void)c; (void)rank; (void)n; free(p); }

API void *ep_load(const char *dir, uint64_t mask, int ep, int dry, int tile, char *err, size_t cap) {
    static int dry_ctx;
    Dsv41Model *m = calloc(1, sizeof *m);
    Dsv41LoadConfig c = {.model_dir = dir, .layer_mask = mask, .dry_plan_only = dry, .skip_engram_tables = 1,
                         .skip_global_weights = !dry, .tile_moe_gu = tile, .tile_moe_dn = tile, .plane_gemm = 1};
#ifndef SHIM_TP4_ONLY
    c.ep_experts = ep;
#else
    (void)ep;
#endif
    Dsv41MemOps o = {.ctx = dry ? &dry_ctx : NULL, .alloc_vram = va_alloc, .free_vram = va_free};
    if (dsv41_model_load(&c, &o, m, err, cap)) { free(m); return NULL; }
    return m;
}
API uint64_t ep_field(const Dsv41Model *m, int rank, int layer, int wt, int f) {
    const Dsv41WRef *w = &m->w[rank][layer][wt];
    return f == 0 ? w->a : f == 1 ? w->b : f == 2 ? w->c : w->d;
}
API uint64_t ep_vram(const Dsv41Model *m, int rank) { return m->weight_vram_per_rank[rank]; }
API uint32_t ep_sizes(int layer, int wt, int ep, uint64_t out[4]) {
#ifndef SHIM_TP4_ONLY
    if (ep) return dsv41_model_ep_wref_fields(layer, (Dsv41Weight)wt, 1, out);
#else
    (void)ep;
#endif
    return dsv41_model_expected_wref_fields(layer, (Dsv41Weight)wt, 1, out);
}
API int ep_ids(int i) { return i == 0 ? W_MOE_GU : i == 1 ? W_MOE_DN : W_COUNT; }
API void ep_free(Dsv41Model *m) { dsv41_model_free(m); free(m); }
