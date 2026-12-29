// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#ifndef STEP1_SYNTH_H
#define STEP1_SYNTH_H
#include "step1_serve_bridge.h"
#include <stdint.h>
#include <string.h>

/* One active request (row 0), bonus at row 5. The sampler reads
 * its acceptance seed from row 0, independently of its three bonus words. A fixed seed
 * would always choose the same side of the fractional threshold. Let the
 * engine's dsv41_synthetic_len choose once from seed, request id and position.
 * For each fractional row these representative draws of the sampler
 * lie below .01 or above .99, covering every hundredth accepted by the CLI.
 * The zero-fraction case and 6.00 do not need a random decision. */
static inline int step1_sim_params(uint32_t *sp, uint32_t al, uint32_t forced) {
    if (!al) return forced ? -1 : 0;
    if (al < 100 || al > 600) return -1;
    const uint32_t base = al / 100, nf = base - 1, rem = al % 100;
    if (forced != base && (!rem || forced != base + 1)) return -1;
    const float fr = (float)rem / 100.0f;
    static const uint32_t low[5] = {784,272,818,300,691};
    static const uint32_t high[5] = {99,475,302,866,721};
    if (rem) sp[7] = forced > base ? low[nf] : high[nf];
    sp[5*8+5] = 0x53494d41u;
    sp[5*8+6] = nf;
    memcpy(&sp[5*8+7], &fr, sizeof(fr));
    return 0;
}
int step1_bridge_run(Step1ServeBridge *, Step1BridgeReq *, Step1BridgeResult *,
                     const char **, uint32_t al, uint32_t forced);
#endif
