/* Copyright (C) 2026 Advanced Micro Devices, Inc. All rights reserved. */
/* SPDX-License-Identifier: MIT */
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "step1_gpu4.c"

static int g_enq_calls = 0;
static int g_enq_fail_at = -1;
static int g_kick_calls = 0;
static int g_sync_calls = 0;
static int g_sync_rc = 0;
static int g_fatal = 0;

static int fake_has_cluster(void *c) { (void)c; return 1; }
static int fake_is_fatal(void *c) { (void)c; return g_fatal; }
static int fake_enq_cluster(void *c, int gpu, void *desc, void *ka,
                            uint32_t gx, uint32_t bx, uint32_t lds) {
    (void)c; (void)gpu; (void)desc; (void)ka; (void)gx; (void)bx; (void)lds;
    g_enq_calls++;
    if (g_enq_fail_at > 0 && g_enq_calls == g_enq_fail_at) return -1;
    return 0;
}
static void fake_kick(void *c) { (void)c; g_kick_calls++; }
static int fake_sync(void *c) { (void)c; g_sync_calls++; return g_sync_rc; }
static int fake_ring(void *c) { (void)c; return 0; }

static void init_mock_ctx(Step1Gpu4Ctx *ctx, uint8_t outh_mem[4][4096], uint8_t ka_mem[4][2][128]) {
    memset(ctx, 0, sizeof(*ctx));
    memset(outh_mem, 0, 4u * 4096u);
    memset(ka_mem, 0, 4u * 2u * 128u);
    g_enq_calls = g_kick_calls = g_sync_calls = g_sync_rc = g_fatal = 0;
    g_enq_fail_at = -1;
    ctx->initialized = 1;
    ctx->allow_peer_gpu_writes = 1;
    ctx->check_guards_on_sync = 0;
    ctx->kfd.has_cluster_packets = fake_has_cluster;
    ctx->kfd.is_fatal = fake_is_fatal;
    ctx->kfd.enqueue_cluster = fake_enq_cluster;
    ctx->kfd.kick_all = fake_kick;
    ctx->kfd.sync_all = fake_sync;
    ctx->kfd.ring = fake_ring;
    for (int r = 0; r < (int)STEP1_GPU4_RANKS; ++r) {
        ctx->rk[r].gpu = r;
        ctx->rk[r].outh = (C1Outputs *)(void *)outh_mem[r];
        for (int p = 0; p < 2; ++p) {
            ctx->rk[r].karg_va[p] = ka_mem[r][p];
            ctx->rk[r].obj[p].desc_va = (void *)(uintptr_t)(0x10000ull + (uint64_t)(r * 2 + p) * 0x100ull);
            ctx->rk[r].obj[p].private_seg_fixed = 0u;
            ctx->rk[r].obj[p].kernarg_size = C1_ARG_BYTES;
            ctx->rk[r].obj[p].lds_bytes = C1_LDS;
            ctx->rk[r].obj[p].group_seg_fixed = 0u;
            ctx->rk[r].obj[p].grid_wgs = C1_GROUPS;
            ctx->rk[r].obj[p].block_x = C1_THREADS;
            ctx->rk[r].obj[p].cluster_x = C1_CLUSTER;
            ctx->rk[r].obj[p].max_flat_wg = C1_THREADS;
        }
    }
}

int main(void) {
    static uint8_t outh_mem[4][4096];
    static uint8_t ka_mem[4][2][128];
    Step1Gpu4Ctx ctx;
    C1Args args;
    memset(&args, 0, sizeof(args));

    /* 1. Standalone draft rejected and latches terminal stop */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    assert(gpu4_enqueue_step(&ctx, 0, &args, 1) == -1);
    assert(g_enq_calls == 0 && ctx.stop_latched == 1);

    /* 2. Duplicate target rejected and latches terminal stop */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    assert(gpu4_enqueue_step(&ctx, 0, &args, 0) == 0);
    assert(gpu4_enqueue_step(&ctx, 0, &args, 0) == -1);
    assert(ctx.stop_latched == 1 && gpu4_kick_and_sync(&ctx) == -1 && g_kick_calls == 0);

    /* 3. Duplicate draft on rank 0 rejected and latches terminal stop */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    for (int r = 0; r < 4; ++r) assert(gpu4_enqueue_step(&ctx, r, &args, 0) == 0);
    assert(gpu4_enqueue_step(&ctx, 0, &args, 1) == 0);
    assert(gpu4_enqueue_step(&ctx, 0, &args, 1) == -1);
    assert(ctx.stop_latched == 1 && gpu4_kick_and_sync(&ctx) == -1 && g_kick_calls == 0);

    /* 4. Partial draft batch (rank 0 has target+draft, ranks 1..3 target-only) rejected at kick */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    for (int r = 0; r < 4; ++r) assert(gpu4_enqueue_step(&ctx, r, &args, 0) == 0);
    assert(gpu4_enqueue_step(&ctx, 0, &args, 1) == 0);
    assert(gpu4_kick_and_sync(&ctx) == -1);
    assert(g_kick_calls == 0 && ctx.stop_latched == 1);

    /* 5. Partial target batch (ranks 0..2 only) rejected at kick */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    for (int r = 0; r < 3; ++r) assert(gpu4_enqueue_step(&ctx, r, &args, 0) == 0);
    assert(gpu4_kick_and_sync(&ctx) == -1);
    assert(g_kick_calls == 0 && ctx.stop_latched == 1);

    /* 6. Enqueue failure on rank 2 latches terminal no-kick */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    g_enq_fail_at = 3;
    assert(gpu4_enqueue_step(&ctx, 0, &args, 0) == 0);
    assert(gpu4_enqueue_step(&ctx, 1, &args, 0) == 0);
    assert(gpu4_enqueue_step(&ctx, 2, &args, 0) == -1);
    assert(ctx.stop_latched == 1 && gpu4_kick_and_sync(&ctx) == -1 && g_kick_calls == 0);

    /* A target without its draft cannot join the other tray. */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    for (int r = 0; r < 4; ++r) assert(gpu4_enqueue_step(&ctx, r, &args, 0) == 0);
    assert(gpu4_kick_and_sync(&ctx) == -1 && ctx.stop_latched);
    assert(!g_kick_calls && !g_sync_calls);
    init_mock_ctx(&ctx, outh_mem, ka_mem);

    /* 8. Valid uniform target+draft (state 2 across all 4) succeeds and resets states */
    for (int r = 0; r < 4; ++r) {
        assert(gpu4_enqueue_step(&ctx, r, &args, 0) == 0);
        assert(gpu4_enqueue_step(&ctx, r, &args, 1) == 0);
    }
    assert(gpu4_kick_and_sync(&ctx) == 0);
    assert(g_enq_calls == 8 && g_kick_calls == 1 && g_sync_calls == 1);
    /* Next batch without target again rejects standalone draft */
    assert(gpu4_enqueue_step(&ctx, 1, &args, 1) == -1 && ctx.stop_latched == 1);

    /* 9. Host STOP pre-enqueue & pre-kick both reject and latch stop */
    init_mock_ctx(&ctx, outh_mem, ka_mem);
    *(uint32_t *)(outh_mem[2] + C1_OUTH_HOST_STOP_OFF) = 0x80000001u;
    assert(gpu4_enqueue_step(&ctx, 2, &args, 0) == -1 && ctx.stop_latched == 1);

    init_mock_ctx(&ctx, outh_mem, ka_mem);
    for (int r = 0; r < 4; ++r) assert(gpu4_enqueue_step(&ctx, r, &args, 0) == 0);
    for (int r = 0; r < 4; ++r) assert(gpu4_enqueue_step(&ctx, r, &args, 1) == 0);
    *(uint32_t *)(outh_mem[0] + C1_OUTH_HOST_STOP_OFF) = 0x80000002u;
    assert(gpu4_kick_and_sync(&ctx) == -1 && g_kick_calls == 0 && ctx.stop_latched == 1);

    printf("PASS test_stop_host_guards v2 (standalone draft, dup target, dup draft, partial draft, partial target, enqueue fail no-kick, reject target-only, uniform target+draft, host STOP pre-enqueue & pre-kick)\n");
    return 0;
}
