// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// Compile the server shutdown path. The linker discards unused device entry points.
#define main unused_server_entry
#include "dsv41_server_main.c"
#undef main
#include <assert.h>
#include <stdlib.h>

static int ready;

int dsv41_serve_submit_owned(Dsv41Serve *s, uint64_t id, uint32_t *tok, uint32_t len, uint32_t max_new,
                             uint32_t ignore_eos) {
    return ready ? 0 : -1;
}

static uint64_t pending(void *ctx) {
    return 0;
}

static uint64_t completed;
static int drain_error, drains, polls;

static uint64_t done(void *ctx) {
    ++polls;
    return completed;
}

static uint32_t kick(void *ctx) {
    ++drains;
    return 0;
}

static int drain(void *ctx) {
    Dsv41ServeOffload *o = ctx;
    assert(o->eng.restores[0].state == 3 && o->eng.restores[1].state == 3);
    assert(o->eng.restores[2].state == 0);
    kick(ctx);
    return drain_error;
}

static void shutdown_active(void) {
    Dsv41ServeOffload o = {0};
    o.kick = kick;
    o.kick_ctx = &o;
    o.drain = drain;
    o.n_def = 3;
    OflEngine *e = &o.eng;
    e->copy_done = done;
    e->ops_count = e->ops_cap = 2;
    e->ops = calloc(2, sizeof *e->ops);
    e->rs_cap = 3;
    e->restores = calloc(3, sizeof *e->restores);
    assert(e->ops && e->restores);
    for (unsigned i = 0; i < 3; ++i) {
        OflDeferred *d = &o.def[i];
        d->used = 1;
        d->rid = (1 << 16) | i;
        d->tok = calloc(16, sizeof *d->tok);
        assert(d->tok);
        *d->tok = 42 + i;
        e->restores[i] = (OflRestore){.state = i == 0 ? 1 : i == 1 ? 3 : 2,
            .gen = 1, .pending = i < 2, .last_node = UINT32_MAX, .tokens = d->tok};
        if (i < 2) e->ops[i] = (OflOp){.ticket = i + 1, .kind = 2, .rid = i};
    }
    drain_error = -1;
    assert(dsv41_serve_offload_fini(&o) == -1);
    assert(e->ops_count == 2 && drains == 1 && polls == 0);
    drain_error = 0;
    assert(dsv41_serve_offload_fini(&o) == -1);
    assert(e->ops_count == 2 && drains == 2 && polls == 1);
    for (unsigned i = 0; i < 3; ++i)
        assert(o.def[i].used && e->restores[i].tokens == o.def[i].tok && *o.def[i].tok == 42 + i);
    o.drain = NULL;
    completed = 1;
    assert(dsv41_serve_offload_fini(&o) == -1);
    assert(e->ops_count == 1 && e->restores[0].state == 0 && e->restores[1].state == 3);
    assert(*o.def[1].tok == 43);
    completed = 2;
    assert(dsv41_serve_offload_fini(&o) == 0);
    assert(drains == 4 && polls == 3 && !e->restores && !e->ops && !o.n_def);
    assert(dsv41_serve_offload_fini(&o) == 0);
}

static int drained(void *ctx) {
    kick(ctx);
    return 0;
}

static void shutdown_unowned(int server_exit) {
    Dsv41ServeOffload o = {0};
    Dsv41Serve s = {.ofl = &o};
    o.kick = kick;
    o.kick_ctx = &o;
    o.drain = drained;
    OflEngine *e = &o.eng;
    e->copy_done = done;
    e->ops_cap = e->rs_cap = 2;
    e->ops = calloc(2, sizeof *e->ops);
    e->restores = calloc(2, sizeof *e->restores);
    assert(e->ops && e->restores);

    // No deferred request names this slot, but teardown still has to check it.
    e->restores[1].state = 1;
    assert(dsv41_serve_offload_fini(&o) == -1);
    assert(e->restores && e->ops);
    e->restores[1].state = 0;

    // A drain result alone cannot retire a pending demotion.
    completed = 6;
    drains = polls = 0;
    e->ops_count = 1;
    e->ops[0] = (OflOp){.ticket = 7, .kind = 1};
    if (server_exit) {
        stop_offload(&s);
        abort();
    }
    assert(dsv41_serve_offload_fini(&o) == -1);
    assert(e->ops && e->restores && e->ops_count == 1 && polls == 1 && drains == 1);
    // Withdraw the synthetic record, then exercise the empty shutdown path.
    e->ops_count = 0;
    stop_offload(&s);
    assert(!s.ofl && !e->ops && !e->restores);
}

int main(int argc, char **argv) {
    shutdown_active();
    shutdown_unowned(argc > 1);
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
