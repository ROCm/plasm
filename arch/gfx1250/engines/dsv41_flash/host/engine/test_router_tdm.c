// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// CPU-only checks with fake_kfd.c. Compare the selected image and the complete planner output.
#include "dsv41_engine.c"
static Dsv41Engine e;
static Dsv41Plan A, B;
int main(int argc, char **argv) {
    if (argc < 3) return 2;
    const char *why = "";
    dsv41_kernels_use_router_v3(strcmp(argv[1], "noplanner") != 0);
    dsv41_engine_use_router_v3(strcmp(argv[1], "noengine") != 0);
    dsv41_kernels_use_router_bf16_tdm(1);
    const int rc = dsv41_engine_init(&e, EN_RANKS, 96, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE,
                                     1u << 17, (const char *const *)argv + 2, 1, &why);
    if (strcmp(argv[1], "ok")) {
        const int good = rc && strstr(why, "router BF16 TDM");
        printf("%s: rc %d (%s) %s\n", argv[1], rc, why, good ? "PASS" : "FAIL");
        return !good;
    }
    if (rc) { printf("init: %s\n", why); return 1; }
    unsigned bad = 0, count64 = 0, count128 = 0, base = 0, reject = 0;
    for (int g = 0; g < e.n_gpu; ++g)
        bad += !e.router_kt64.code[g] || !e.router_kt128.code[g] || !e.kern_big[K_ROUTER].code[g];
    bad += e.router_kt64.lds != PL_ROUTER_K64_LDS || e.router_kt128.lds != PL_ROUTER_K128_LDS ||
           e.router_kt64.karg != 96 || e.router_kt128.karg != 96;
    for (unsigned M = 1; M <= PL_MAX_M_BIG; ++M) for (unsigned pre = 0; pre < 2; ++pre) {
        const unsigned flags = PL_FUSE_ZERO | PL_FUSE_EPI |
            (M <= PL_MAX_M ? PL_FUSE_MOE | (pre ? PL_FUSE_SHARED : 0) : (pre ? PL_MID_PREFILL : 0));
        dsv41_kernels_use_router_bf16_tdm(0);
        if (dsv41_plan_step(&A, M, flags)) return 1;
        dsv41_kernels_use_router_bf16_tdm(1);
        if (dsv41_plan_step(&B, M, flags) || A.n != B.n || dsv41_plan_check(&B, 0, &why)) {
            printf("M %u: %s\n", M, why); return 1;
        }
        for (unsigned i = 0; i < B.n; ++i) {
            Dsv41Launch *l = &B.l[i], *a = &A.l[i];
            const int is_rt = l->kernel == K_ROUTER && l->layer < 40;
            const unsigned kt = !is_rt ? 0 : M == 384 ? 128 : M == 1024 ? 64 : 0;
            const Dsv41EngineKernel *k = ekern(&e, l);
            bad += kt != dsv41_launch_router_kt(l);
            if (kt) {
                const Dsv41EngineKernel *want = kt == 64 ? &e.router_kt64 : &e.router_kt128;
                bad += k != want || l->lds != want->lds || l->grid_wgs != M/32*12 || l->block != 256;
                count64 += kt == 64; count128 += kt == 128;
                Dsv41Launch copy = *l;
                copy.layer = 40;
                bad += dsv41_launch_router_kt(&copy) || ekern(&e, &copy) != &e.kern_big[K_ROUTER];
                l->lds = a->lds; reject += !!dsv41_plan_check(&B, 0, &why);
                ++l->grid_wgs; l->lds = copy.lds; reject += !!dsv41_plan_check(&B, 0, &why);
                --l->grid_wgs; l->lds = a->lds;
            } else {
                bad += k == &e.router_kt64 || k == &e.router_kt128;
                if (is_rt && M > PL_MAX_M) { ++base; bad += k != &e.kern_big[K_ROUTER]; }
            }
            bad += memcmp(l, a, sizeof *l) != 0;
        }
    }
    const int good = !bad && count64 == 80 && count128 == 80 && base == 74080 && reject == 320;
    printf("KT64 %u KT128 %u V3 %u refusals %u errors %u\n%s\n", count64, count128, base, reject, bad,
           good ? "ROUTER_TDM_OK" : "ROUTER_TDM_FAIL");
    return !good;
}
