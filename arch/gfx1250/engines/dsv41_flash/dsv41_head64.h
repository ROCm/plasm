// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// 64-column LM head for up to 16 rows. Same arguments as Dsv41TopHead / Dsv41Head.
// Grid X = 505 groups of 256 threads.
#ifndef DSV41_HEAD64_H
#define DSV41_HEAD64_H
#include "dsv41_head.h"
enum { DSV41_HEAD64_GROUPS = 505, DSV41_HEAD64_ROWS = 16, DSV41_HEAD64_STEPS = 20 };
// Tiled weights: [505 groups][8 waves][20 steps][4 tiles][2 halves][32 lanes][8] BF16, as many
// elements as the row-major [32320,5120] shard. A wave reads one run of 80 KiB, 512 bytes per load.
static inline unsigned long long dsv41_head64_index(unsigned column, unsigned k) {
    const unsigned g=column/64, t=column%64/16, s=k/32, lane=column%16+k/16%2*16;
    return ((((((g*8ull+s%8)*20+s/8)*4+t)*2+k/8%2)*32+lane)*8)+k%8;
}
#endif
