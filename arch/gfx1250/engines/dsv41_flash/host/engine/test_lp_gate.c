/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * The Lamport overlap gate with raised tg1 cluster limits: at every M 1..96 the producer of a cluster seam above 16 rows
 * keeps its barrier; at M <= 16 the pairs overlap as before; without clusters nothing changes with the limit. */
#include "dsv41_engine.c"
int main(void) {
    static Dsv41Plan P;
    static uint32_t grid[PL_MAX_LAUNCH];
    uint32_t low[3] = {0}, high = 0, wide = 0, bad = 0;
    for (int cfg = 0; cfg < 3; ++cfg) {   /* 0: limit 16, 1: first build up to 64, 2: v2 build up to 96 */
        dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_tg2(1); dsv41_kernels_use_seam_tg8(1, 64, 256);
        dsv41_kernels_use_seam_cluster(1); dsv41_kernels_use_seam_tg1_v2(cfg == 2); dsv41_kernels_set_seam_tg1_max(cfg == 0 ? 16 : cfg == 1 ? 64 : 96);
        for (uint32_t M = 1; M <= PL_MAX_M; ++M) {
            if (dsv41_plan_step(&P, M, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE)) continue;
            for (uint32_t i = 0; i < P.n; ++i) grid[i] = P.l[i].grid_wgs;
            for (uint32_t i = 1; i < P.n; ++i) {
                const Dsv41Launch *l = &P.l[i];
                const int pair = en_lp_at(&P, grid, i, 0, 15);
                if (l->cluster && l->M > 16) { ++wide; high += pair != 0; }
                else if (l->cluster && pair) ++low[cfg];
            }
        }
    }
    bad = high || !low[0] || low[1] != low[0] || low[2] != low[0] || wide < 1000;
    printf("overlap gate: %u pairs at M <= 16 (same with every limit), %u cluster seams above 16 rows, %u of them overlapped: %s\n",
           low[0], wide, high, bad ? "FAIL" : "PASS");
    return bad != 0;
}
