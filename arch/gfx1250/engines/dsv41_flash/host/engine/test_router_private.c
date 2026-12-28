// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// CPU only with fake_kfd. Verify image selection separately from launch geometry.
#include "dsv41_engine.c"
static Dsv41Engine e;
static Dsv41Plan base, trial;
int main(int argc,char **argv) {
    if (argc < 3) return 2;
    const char *why = "";
    int fast = strcmp(argv[1], "nofast") != 0;
    int on = strcmp(argv[1], "off") != 0;
    dsv41_kernels_use_router_fast(fast);
    dsv41_engine_use_router_fast(fast);
    dsv41_kernels_use_router_v3(1);
    dsv41_engine_use_router_v3(1);
    dsv41_kernels_use_router_bf16_tdm(1);
    dsv41_kernels_use_router_fast_private(on);
    int rc = dsv41_engine_init(&e, EN_RANKS, 96, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE,
                               1u << 17, (const char *const *)argv + 2, 1, &why);
    if (!on) return rc || e.router_fast_private.code[0] != 0;
    if (strcmp(argv[1],"ok")) {
        int ok = rc && strstr(why,"router_fast_private");
        printf("private %s %s %s\n",argv[1],why,ok ? "PASS" : "FAIL");
        return !ok;
    }
    if (rc) { printf("init error %s\n", why); return 1; }
    unsigned bad=0, used=0, refused=0;
    for (unsigned r=0; r<EN_RANKS; r++) bad += !e.router_fast_private.code[r];
    bad += e.router_fast_private.karg != 96 || e.router_fast_private.lds != 73744;
    for (unsigned m=1; m<=PL_MAX_M_BIG; m++) for (unsigned pre=0; pre<2; pre++) {
        unsigned f = PL_FUSE_ZERO | PL_FUSE_EPI |
            (m<=96 ? PL_FUSE_MOE | (pre ? PL_FUSE_SHARED : 0) : (pre ? PL_MID_PREFILL : 0));
        dsv41_kernels_use_router_fast_private(0);
        if (dsv41_plan_step(&base,m,f)) return 1;
        dsv41_kernels_use_router_fast_private(1);
        if (dsv41_plan_step(&trial,m,f) || base.n != trial.n || dsv41_plan_check(&trial,0,&why)) {
            printf("M=%u %s\n",m,why); return 1;
        }
        for (unsigned i=0; i<trial.n; i++) {
            Dsv41Launch *l=&trial.l[i], *a=&base.l[i];
            int want = l->kernel==K_ROUTER && l->layer<40 && (m==42 || m==96);
            bad += (ekern(&e,l)==&e.router_fast_private) != want;
            if (want) {
                used++;
                bad += l->block!=256 || l->grid_wgs!=(m==42 ? 72u : 144u) || l->lds!=73744 || l->cluster;
                bad += a->lds!=49592;
                Dsv41Launch x=*l;
                x.layer=40;
                bad += ekern(&e,&x)==&e.router_fast_private;
                l->lds=a->lds;
                refused += !!dsv41_plan_check(&trial,0,&why);
                l->lds=73744;
                a->lds=l->lds;
            }
            bad += memcmp(a,l,sizeof *l)!=0;
        }
    }
    printf("private used %u refused %u errors %u\n",used,refused,bad);
    return bad || used!=160 || refused!=160;
}
