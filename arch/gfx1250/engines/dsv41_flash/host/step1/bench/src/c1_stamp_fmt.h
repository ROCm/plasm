/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* Shared binary stamp record format for 1-GPU loopback and 8-rank TP8 stamp runs. */
#ifndef C1_STAMP_FMT_H
#define C1_STAMP_FMT_H
#include <stdint.h>

#define C1_STAMP_MAGIC   0x504D5453u /* "STMP" */
#define C1_STAMP_VERSION 1u

typedef struct {
    uint32_t magic;
    uint32_t version;
    uint32_t rank;
    uint32_t round;
    uint32_t arm;        /* 0 = control, 1 = stamped (or plan arm index in 8-rank) */
    uint32_t rot;
    uint32_t has_draft;
    uint32_t n_sites;    /* 32 */
    double   gpu_us;
    double   draft_us;
    double   wall_us;
    char     label[48];
    uint32_t lite[256];       /* recv + C1_LITE_OFF (hardware CTA entry clock) */
    uint64_t exit64[256];     /* tcom + 32*8 (logical CTA target exit clock) */
    uint32_t stamps[32][256]; /* recv + C1_STAMP_OFF (30 sites x 256 logical CTAs) */
} C1StampRec;

#endif
