// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#include "step1_synth.h"
#include "step1_synth_check.h"
#include <assert.h>
#include <stdio.h>
uint32_t dsv41_synthetic_len(uint32_t, uint64_t, uint64_t, uint32_t, uint32_t);
int main(void) {
    uint32_t sp[STEP1_BR_SPARAM_F32], base[STEP1_BR_SPARAM_F32];
    unsigned long sum=0;
    for (int o=0; o<2; o++) {
        step1_serve_fill_sparam_greedy(base,o);
        memcpy(sp,base,sizeof(sp));
        assert(!step1_sim_params(sp,0,0) && !memcmp(base,sp,sizeof(sp)) && sim_dry_count(sp,0)==-1);
        assert(!sp[7] && !sp[45] && !sp[46] && !sp[47]);
        for (unsigned al=100;al<=600;al++) for(unsigned k=1;k<=6;k++) {
            memcpy(sp,base,sizeof(sp));
            int rc=step1_sim_params(sp,al,k);
            if(k<al/100 || k>(al+99)/100) {assert(rc); continue;}
            assert(!rc && sim_dry_count(sp,al)+1==(int)k);
            for(unsigned i=0;i<STEP1_BR_SPARAM_F32;i++)
                if (i!=7 && (i<45 || i>47)) assert(sp[i]==base[i]);
        }
    }
    uint32_t p=1;
    for(unsigned i=0;i<1000000;i++) {
        unsigned k=dsv41_synthetic_len(351,77,i/512,p,6);
        step1_serve_fill_sparam_greedy(sp,i&1);
        assert(!step1_sim_params(sp,351,k));
        assert(sim_dry_count(sp,351)+1==(int)k);
        assert(sp[45]==0x53494d41 && sp[46]==2 && sp[47]==0x3f028f5c);
        sum+=k; p=(p+k)%1048500;
    }
    printf("Both output slots, off words zero, every hundredth + forced choice checked. 1000000 decisions, mean %.6f\n",sum/1e6);
    assert(sum>3508000 && sum<3512000);
}
