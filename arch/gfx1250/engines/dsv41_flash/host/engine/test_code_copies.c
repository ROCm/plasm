/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU only. Check the executable allocations and both enqueue loops against
 * a direct layer % count calculation on every recorded rank and launch. */
#include "dsv41_engine.c"
#include "fake_kfd.h"
#include <assert.h>

static Dsv41Engine e;
static struct { void *addr; size_t bytes; } allocs[2048];
static unsigned nalloc;
static void record(void *addr, uint64_t bytes) {
    assert(nalloc < sizeof allocs / sizeof *allocs);
    allocs[nalloc].addr = addr;
    allocs[nalloc++].bytes = bytes;
}

static void fill_bind(Dsv41Engine *e, uint8_t *dummy) {
    static Dsv41WRef W[PL_LAYERS + 1][W_COUNT];
    const uint64_t d = (uint64_t)(uintptr_t)dummy;
    for (int L = 0; L <= PL_LAYERS; ++L)
        for (int k = 0; k < W_COUNT; ++k) W[L][k] = (Dsv41WRef){d, d + 64, d + 128, d + 192};
    for (int r = 0; r < e->n_rank; ++r) {
        Dsv41Bind *b = &e->bind[r];
        b->w = (const Dsv41WRef (*)[W_COUNT])W;
        for (int L = 0; L < PL_LAYERS; ++L) {
            Dsv41Pool *p = &b->pool[L];
            p->swa_kv = d; p->swa_sc = d; p->comp_kv = d; p->comp_sc = d; p->prev_v = d; p->prev_g = d;
        }
        for (int c = 0; c < 3; ++c) {
            b->csr[c].indptr_prefix = d; b->csr[c].indices_prefix = d;
            b->csr[c].indptr_extend = d; b->csr[c].indices_extend = d;
        }
        for (int c = 0; c < 2; ++c) { b->csa2[c].emit = d; b->csa2[c].tail = d; }
        for (int i = 0; i < B_COUNT; ++i) if (!e->arena.size[i]) b->ext[i] = d;
    }
}

static void images(const Dsv41EngineKernel *k) {
    static const uint8_t zeros[4096];
    const size_t stride = k->code_stride;
    assert(stride >= 8192 && !(stride % 4096));
    for (int r = 0; r < EN_RANKS; ++r) {
        const uint8_t *p = k->code[r];
        unsigned a = 0;
        while (a < nalloc && allocs[a].addr != p) ++a;
        assert(a < nalloc && allocs[a].bytes == stride * e.code_copies);
        for (unsigned j = 0; j < e.code_copies; ++j) {
            assert(!memcmp(p + j * stride, k->code[0], stride));
            assert(!memcmp(p + (j + 1) * stride - 4096, zeros, 4096));
        }
    }
}

static void step(unsigned m, unsigned count, int par) {
    const char *why = "";
    fake_n = 0;
    fake_mt = e.par_enqueue = par;
    assert(!dsv41_engine_threads(&e, par));
    assert(!dsv41_engine_step_range(&e, m, 0, PL_MAX_LAUNCH, &why));
    unsigned total = 0, used = 0, saw_gu = 0, saw_mono = 0;
    for (int r = 0; r < EN_RANKS; ++r) {
        unsigned at = 0;
        for (unsigned i = 0; i < e.plan[0].n; ++i) {
            const Dsv41Launch *l = e.plan[0].l + i;
            const Dsv41EngineKernel *k = ekern(&e, l);
            if (!e.grid[r][i] || !k->code[r]) continue;
            while (at < fake_n && fake_log[at].gpu != r) ++at;
            assert(at < fake_n);
            const FakeEnq *q = fake_log + at++;
            const unsigned slot = l->layer % count;
            assert(q->desc == (uint8_t *)k->code[r] + slot * k->code_stride);
            assert(q->karg == e.kargs[r] + e.off[r][i] && q->lds == k->lds);
            assert(q->block_x == (l->block | (l->cluster > 1 ? (uint32_t)l->cluster << 16 : 0u)));
            assert(q->grid_x == e.grid[r][i] * l->block);
            assert(!memcmp(q->desc, k->code[r], k->code_stride));
            used += slot != 0;
            saw_mono += l->kernel == K_MOE_MONO;
            saw_gu += k == &e.kern_gu_mid;
            ++total;
        }
    }
    assert(total == fake_n && total && !!used == (count > 1));
    assert(m == 6 ? saw_mono > 0 : saw_gu > 0);
    printf("M=%u par=%d checked %u packets, %u nonzero slots\n", m, par, total, used);
}

int main(int argc, char **argv) {
    assert(argc > 2);
    const char *why = "";
    const unsigned count = (unsigned)atoi(argv[1]);
    assert(!dsv41_engine_use_code_copies(argv[1]));
    dsv41_kernels_use_gu_sh_k4();
    dsv41_kernels_use_moe_mono(1);
    dsv41_engine_use_gu_tile(1);
    dsv41_engine_use_dn_tile(1);
    dsv41_kernels_use_router_fast(1);
    dsv41_engine_use_router_fast(1);
    dsv41_engine_use_seam_push(1);
    dsv41_kernels_use_seam_tg1(1);
    dsv41_kernels_use_seam_cluster(1);
    dsv41_kernels_use_seam_tg1_v2(1);
    dsv41_kernels_use_gu_mid(1);
    dsv41_engine_use_gu_mid(1);
    dsv41_kernels_use_gu_bn96(1);
    dsv41_engine_use_gu_bn96(1);
    dsv41_engine_use_dn_deep(1);
    fake_on_alloc = record;
    const unsigned flags = PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_FUSE_SHARED;
    if (dsv41_engine_init(&e, 4, 96, flags, 4096, (const char *const *)argv + 2, 1, &why)) {
        fprintf(stderr, "engine init failed: %s\n", why);
        return 1;
    }
    assert(e.code_copies == count);
    assert(!dsv41_engine_use_code_copies(NULL));   /* an initialized engine keeps its count */
    images(&e.kern[K_MOE_MONO]);
    images(&e.kern_gu_mid);
    images(&e.kern_gu_bn96);
    images(&e.kern_tg1[K_HC_SEAM]);
    static _Alignas(4096) uint8_t dummy[1 << 20];
    fill_bind(&e, dummy);
    for (int par = 0; par <= 1; ++par) {
        step(6, count, par);
        step(42, count, par);
    }
    printf("CODE_COPIES_OK count=%u bytes=%zu\n", count, e.code_bytes);
    dsv41_engine_fini(&e);
    return 0;
}
