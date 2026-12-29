// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Early tokens (DSV41_STEP1_EARLY_TOKENS=1): the target launch of a one-launch step writes the step's tokens to host
 * memory; the copy and the draft of the next step run behind it on the same queues. The server sends the tokens as soon
 * as all four ranks show the same complete result instead of after the draft. The launches do not change.
 */
#ifndef STEP1_EARLY_H
#define STEP1_EARLY_H
#include <stdint.h>
struct Dsv41Serve;
void dsv41_http_flush_req(void *ctx, uint64_t req_id);                    /* ctx: Dsv41Http */
void dsv41_serve_early_flush(void (*flush)(void *ctx, uint64_t req_id), void *ctx);
int  dsv41_serve_early_tokens(void *ctx, const int32_t *tok, uint32_t n);  /* ctx: Dsv41Serve; the bridge calls it once a step */
#endif
