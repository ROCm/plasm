// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#include <assert.h>
#include <stddef.h>
#include <stdint.h>

struct backend {
    const char *name;
    void *base;
    uint32_t slot, value, start, end;
    int (*clock)(unsigned, uint64_t *);
    uint32_t count, hz;
    void *bases;
};
extern int prof_init(unsigned);
extern int prof_backend_attach(const struct backend *);
extern void prof_host_begin(const char *);
extern void prof_host_end(const char *);
extern void prof_register_kernel(void *, const char *);
extern uint64_t *prof_dispatch_signal(unsigned, void *, unsigned, unsigned, unsigned, unsigned);
extern void prof_fini(void);
static uint64_t slots[16384][8];
static unsigned char code[4096] = {0xa5};
static int sample(unsigned q, uint64_t *out) {
    assert(q == 0);
    out[0] = 400;
    out[1] = 23;
    out[2] = 50;
    out[3] = 1000000000;
    return 0;
}
int main(void) {
    struct backend b = {"cpu-fixture", slots, 64, 8, 16, 24, sample, 1, 1000000000, NULL};
    assert(prof_init(1) == 1);
    assert(prof_backend_attach(&b) == 0);
    prof_register_kernel(code, "fixture");
    prof_host_begin("test");
    uint64_t *s = prof_dispatch_signal(0, code, 0, 256, 64, 17);
    assert(s == slots[0] && s[1] == 1);
    s[2] = 100;
    s[3] = 200;
    s[1] = 0;
    prof_host_end("test");
    prof_fini();
    return 0;
}
