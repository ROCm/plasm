// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// Compile the server shutdown path. The linker discards unused device entry points.
#define main unused_server_entry
#include "dsv41_server_main.c"
#undef main
#include <assert.h>
#include <stdlib.h>
#include <stdio.h>

static int ready, renewed;
static unsigned transfers, renewals;

extern int32_t __real_kv_offload_renew_ids(OflEngine *e);
extern uint32_t ofl_next_epoch;  // exposed only by the test linker

// Observe the compiled adapter at the renewal boundary, then call the assembly.
int32_t __wrap_kv_offload_renew_ids(OflEngine *e) {
    Dsv41ServeOffload *o = (Dsv41ServeOffload *)e;  // eng is the first member
    assert(!o->n_def && !e->ops_count);
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i)
        assert(!o->def[i].used && !o->def[i].tok && o->def[i].rid <= 0);
    ++renewals;
    renewed = __real_kv_offload_renew_ids(e);
    return renewed;
}

int dsv41_serve_submit_owned(Dsv41Serve *s, uint64_t id, uint32_t *tok, uint32_t len, uint32_t max_new,
                             uint32_t ignore_eos) {
    if (!ready) return -1;
    if (tok) {
        assert(id == transfers && len == 16 && *tok == 42 + id);
        ++transfers;
        free(tok);
    }
    return 0;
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
    e->rid_epoch = 5;
    e->rs_cap = 3;
    e->restores = calloc(3, sizeof *e->restores);
    assert(e->ops && e->restores);
    for (unsigned i = 0; i < 3; ++i) {
        OflDeferred *d = &o.def[i];
        d->used = 1;
        d->rid = (5LL << 32) | (1 << 16) | i;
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

// A cancellation tick can retire copies but cannot allocate a new ID.
// Observe generations before the tick and occupancy after polling. Renewal
// advances the epoch only when every generation can be reset.
static int trace_tick(Dsv41Serve *s) {
    Dsv41ServeOffload *o = s->ofl;
    OflEngine *e = &o->eng;
    unsigned epoch = e->rid_epoch;
    unsigned before[OFL_MAX_DEFER];
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i) before[i] = e->restores[i].gen;
    renewed = 0;
    int busy = dsv41_offload_tick(s);
    printf("%u %u %d %u %u", o->n_def, e->ops_count, renewed, epoch, e->rid_epoch);
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i)
        printf(" %u", 2 * before[i] + (e->restores[i].state != 0));
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i) printf(" %u", e->restores[i].gen);
    putchar('\n');
    return busy;
}

// All 64 generations are exhausted. Retire cancelled copies one ticket at
// a time. After each completion the scheduler refuses once before accepting.
static void tick_cancelled(void) {
    ofl_next_epoch = 8;  // all synthetic deferred handles use epoch 7
    static OflRestore slots[OFL_MAX_DEFER];
    static OflOp ops[OFL_MAX_DEFER];
    static Dsv41ServeOffload o;
    Dsv41Serve s = {.ofl = &o};
    o.n_def = OFL_MAX_DEFER;
    o.eng = (OflEngine){.rid_epoch = 7, .rs_cap = OFL_MAX_DEFER, .restores = slots, .ops = ops,
                       .ops_count = OFL_MAX_DEFER, .ops_cap = OFL_MAX_DEFER, .copy_done = done};
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i) {
        OflDeferred *d = &o.def[i];
        *d = (OflDeferred){.req_id = i, .tok = calloc(16, sizeof *d->tok), .len = 16, .used = 1,
                           .rid = (7LL << 32) | (32767 << 16) | i};
        assert(d->tok);
        *d->tok = 42 + i;
        slots[i] = (OflRestore){.state = 3, .gen = 32767, .pending = 1, .last_node = UINT32_MAX, .tokens = d->tok};
        ops[i] = (OflOp){.ticket = i + 1, .kind = 2, .rid = i};
    }
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i) {
        completed = i + 1;
        ready = 0;
        assert(trace_tick(&s) == 1);
        assert(!renewals && transfers == i && o.n_def == OFL_MAX_DEFER - i);
        assert(o.eng.ops_count == OFL_MAX_DEFER - i - 1);
        for (unsigned j = 0; j < OFL_MAX_DEFER; ++j) {
            OflDeferred *d = &o.def[j];
            assert(slots[j].gen == 32767 && slots[j].state == (j <= i ? 0 : 3));
            if (j < i) {
                assert(!d->used && !d->tok);
            } else {
                assert(d->used && d->tok == slots[j].tokens && *d->tok == 42 + j);
                assert(d->rid == (j == i ? -1 : (7LL << 32) | (32767 << 16) | (int)j));
            }
        }
        ready = 1;
        int last = i + 1 == OFL_MAX_DEFER;
        assert(trace_tick(&s) == !last);
        assert(renewals == (unsigned)last && transfers == i + 1);
    }
    assert(!o.n_def && !o.eng.ops_count && o.eng.rid_epoch == 8);
    for (unsigned i = 0; i < OFL_MAX_DEFER; ++i) assert(!slots[i].gen);
}

int main(int argc, char **argv) {
    shutdown_active();
    shutdown_unowned(argc > 1);
    tick_cancelled();
    ready = 0;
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
