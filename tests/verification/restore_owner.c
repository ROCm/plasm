// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#include "dsv41_offload.h"
#include "dsv41_serve.h"
#include <assert.h>

static int ready;

int dsv41_serve_submit_owned(Dsv41Serve *s, uint64_t id, uint32_t *tok, uint32_t len, uint32_t max_new,
                             uint32_t ignore_eos) {
    return ready ? 0 : -1;
}

static uint64_t pending(void *ctx) {
    return 0;
}

int main(void) {
    static OflRestore slots[OFL_MAX_DEFER];
    static OflOp op = {.ticket = 1};
    static Dsv41ServeOffload owner;
    static Dsv41Serve server;
    server.ofl = &owner;
    owner.eng.rs_cap = OFL_MAX_DEFER;
    owner.eng.restores = slots;
    owner.eng.ops = &op;
    owner.eng.copy_done = pending;
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i) slots[i].gen = 32767;

    // A deferred fallback still owns its record when the scheduler is full.
    owner.n_def = 1;
    owner.def[0].used = 1;
    owner.def[0].rid = -1;
    assert(dsv41_offload_tick(&server) == 1);
    assert(slots[0].gen == 32767);
    ready = 1;
    owner.eng.ops_count = 1;
    assert(dsv41_offload_tick(&server) == 1);
    assert(owner.n_def == 0 && slots[0].gen == 32767);

    // Even when the owner appears idle, every restore slot must be free.
    owner.eng.ops_count = 0;
    slots[OFL_MAX_DEFER - 1].state = 1;
    assert(dsv41_offload_tick(&server) == 0);
    assert(slots[0].gen == 32767);
    slots[OFL_MAX_DEFER - 1].state = 0;
    assert(dsv41_offload_tick(&server) == 0);
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i) assert(slots[i].gen == 0);
    return 0;
}
