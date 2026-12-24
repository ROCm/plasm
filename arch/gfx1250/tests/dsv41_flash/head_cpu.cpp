// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
#include "matrix_cpu.h"
#ifdef DS_HEAD96
#include "../../engines/dsv41_flash/kernels/k_dsv41_head96.cpp"
#elif defined(DS_HEAD64)
#include "../../engines/dsv41_flash/kernels/k_dsv41_head64.cpp"
#else
#include "../../engines/dsv41_flash/kernels/k_dsv41_head.cpp"
#endif
static HeadArgs record;
static void thread(){
    DS_HEAD_KERNEL(record);
    status[id]=done;
}
extern "C" void simulate_head(const HeadArgs *p,const U *groups,U count){
    record=*p;
    for(U j=0;j<count;j++)group(groups[j],8);
}
