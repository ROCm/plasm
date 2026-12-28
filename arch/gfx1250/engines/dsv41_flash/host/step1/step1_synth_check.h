// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Dry only. The acceptance rule of the sampler in the target kernel, evaluated separately
 * from the server-side choice of metadata. No model or device calls. */
#ifndef STEP1_SYNTH_CHECK_H
#define STEP1_SYNTH_CHECK_H
#include <stdint.h>
#include <string.h>
static inline int sim_dry_count(const uint32_t *sp, uint32_t al) {
    if (!al) return (sp[7] || sp[45] || sp[46] || sp[47]) ? -2 : -1;
    float fr;
    memcpy(&fr, &sp[47], sizeof(fr));
    if (sp[45]!=0x53494d41u || sp[46]!=al/100-1 || fr!=(float)(al%100)/100.f) return -2;
    int fs=5;
    for(int p=4;p>=0;--p) {
        uint32_t h=(0x40000000u*0x9e3779b1u)^((uint32_t)p*0x85ebca77u)^sp[7];
        h=(h^(h>>16))*0x7feb352du;
        h=(h^(h>>15))*0x846ca68bu;
        h^=h>>16;
        float u=((float)(h>>9)+.5f)*(1.f/8388608.f);
        float cp=(uint32_t)p<sp[46] ? 1.f : (uint32_t)p==sp[46] ? fr : 0.f;
        if (u>=cp) fs=p;
    }
    return fs;
}
#endif
