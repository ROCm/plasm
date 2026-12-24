// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#include "step1_mem.h"

#include <immintrin.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { uint8_t *p; size_t bytes, mapped; int rank, when; char name[44]; } Ent;
enum { MAX = 1 << 17 };
static struct { Ent *e; uint32_t n; int printed, when, full; const char *scope; pthread_mutex_t m; } T = {.m = PTHREAD_MUTEX_INITIALIZER};

static size_t pages(size_t n) { return (n + 4095) & ~(size_t)4095; }
size_t step1_mem_room(size_t n) { return pages(n) + STEP1_MEM_TAIL; }

static int on(void) {
    static int v = -1;
    if (v < 0) { const char *s = getenv("DSV41_STEP1"); v = s && !strcmp(s, "1"); }
    return v;
}
static void show(const Ent *e) {
    fprintf(stderr, "server: mem rank %d va 0x%llx bytes %zu mapped 0x%zx tail %zu %s\n", e->rank, (unsigned long long)(uintptr_t)e->p, e->bytes, e->mapped,
            e->when ? e->mapped - e->bytes : 0, e->name);
}
static Ent *find(const void *p) {
    for (uint32_t i = T.n; i-- > 0;) if (T.e[i].p == p) return &T.e[i];
    return NULL;
}
static Ent *enter(void *p, int rank, size_t bytes, size_t mapped, int when, const char *name) {   /* one entry an address: a second call replaces the first */
    if (!T.e && !(T.e = calloc(MAX, sizeof *T.e))) { T.full = 1; return NULL; }
    Ent *e = find(p);
    if (!e) { if (T.n == MAX) { T.full = 1; return NULL; } e = &T.e[T.n++]; }
    e->p = p; e->bytes = bytes; e->mapped = mapped; e->rank = rank; e->when = when;
    snprintf(e->name, sizeof e->name, "%s", name);
    return e;
}

void *step1_mem_add(void *p, int rank, size_t bytes, int when, const char *fmt, ...) {
    if (!p) return NULL;
    char nm[44];
    va_list v; va_start(v, fmt); vsnprintf(nm, sizeof nm, fmt, v); va_end(v);
    memset((uint8_t *)p + bytes, STEP1_MEM_FILL, step1_mem_room(bytes) - bytes);
    pthread_mutex_lock(&T.m);
    const Ent *e = enter(p, rank, bytes, step1_mem_room(bytes), when, nm);
    if (e && T.printed) show(e);
    pthread_mutex_unlock(&T.m);
    return e ? p : NULL;
}
void step1_mem_name(const void *p, const char *fmt, ...) {
    pthread_mutex_lock(&T.m);
    Ent *e = find(p);
    va_list v; va_start(v, fmt); if (e) vsnprintf(e->name, sizeof e->name, fmt, v); va_end(v);
    pthread_mutex_unlock(&T.m);
}
int step1_mem_exact(const void *p, size_t bytes, const char *fmt, ...) {
    pthread_mutex_lock(&T.m);
    Ent *e = find(p);
    va_list v; va_start(v, fmt); if (e) vsnprintf(e->name, sizeof e->name, fmt, v); va_end(v);
    const int ok = e && e->when && bytes <= e->bytes;
    if (ok) { memset(e->p + bytes, STEP1_MEM_FILL, e->bytes - bytes); e->bytes = bytes; }
    pthread_mutex_unlock(&T.m);
    return ok ? 0 : -1;
}
void step1_mem_scope(int when, const char *name) { T.when = when; T.scope = name; }

void step1_mem_print(void) {
    double sum[4] = {0}, tail = 0;
    uint32_t nt = 0;
    pthread_mutex_lock(&T.m);
    for (uint32_t i = 0; i < T.n; ++i) {
        const Ent *e = &T.e[i];
        show(e);
        if (e->rank >= 0 && e->rank < 4) sum[e->rank] += (double)e->mapped;
        if (e->when) { nt++; tail += (double)(e->mapped - e->bytes); }
    }
    T.printed = 1;
    fprintf(stderr, "server: mem table: %u allocations, GB per rank %.2f %.2f %.2f %.2f; %u with a tail of at least %u bytes (%.2f GB together), compared with the guards%s\n",
            T.n, sum[0] / 1e9, sum[1] / 1e9, sum[2] / 1e9, sum[3] / 1e9, nt, STEP1_MEM_TAIL, tail / 1e9, T.full ? "; TABLE FULL" : "");
    pthread_mutex_unlock(&T.m);
}

__attribute__((target("avx512f"))) size_t step1_mem_first_bad(const uint8_t *p, size_t n) {
    size_t i = 0;
    const __m512i want = _mm512_set1_epi8((char)STEP1_MEM_FILL);
    for (; i < n && ((uintptr_t)(p + i) & 63); ++i) if (p[i] != STEP1_MEM_FILL) return i;
    for (; i + 64 <= n; i += 64)
        if (_mm512_cmpneq_epi32_mask(_mm512_stream_load_si512((void *)(uintptr_t)(p + i)), want)) break;
    for (; i < n; ++i) if (p[i] != STEP1_MEM_FILL) return i;
    return n;
}

__attribute__((target("avx512f"))) void step1_mem_put(void *dst, const void *src, size_t n) {
    uint8_t *d = dst;
    const uint8_t *s = src;
    size_t k = -(uintptr_t)d & 63;
    if (k > n) k = n;
    memcpy(d, s, k); d += k; s += k; n -= k;
    for (; n >= 64; n -= 64, d += 64, s += 64) _mm512_stream_si512((void *)d, _mm512_loadu_si512(s));
    memcpy(d, s, n);
    _mm_sfence();
}

int step1_mem_check(int when, char *err, size_t cap) {
    int bad = 0;
    uint32_t first = UINT32_MAX;
    size_t at = 0;
    _mm_mfence();
    #pragma omp parallel for schedule(dynamic, 8) reduction(+: bad)
    for (uint32_t i = 0; i < T.n; ++i) {
        const Ent *e = &T.e[i];
        if (e->when < when) continue;
        const size_t n = e->mapped - e->bytes, k = step1_mem_first_bad(e->p + e->bytes, n);
        if (k == n) continue;
        bad++;
        #pragma omp critical
        if (i < first) { first = i; at = k; }
    }
    if (T.full) { snprintf(err, cap, "the table of allocations is full"); return bad + 1; }
    if (bad) snprintf(err, cap, "rank %d: %s (%zu bytes): the tail changed at +%zu behind its end; %d tails changed", T.e[first].rank, T.e[first].name, T.e[first].bytes, at, bad);
    return bad;
}

/* ---- every allocation through the runtime (link with --wrap) */
void *__real_kfd_mgpu_alloc_vram(int, uint64_t, uint32_t);
void *__real_kfd_mgpu_alloc_vram_p2p(int, uint64_t);
void *__real_kfd_mgpu_alloc_shared(uint64_t);
void *__wrap_kfd_mgpu_alloc_vram(int gpu, uint64_t n, uint32_t flags);
void *__wrap_kfd_mgpu_alloc_vram_p2p(int gpu, uint64_t n);
void *__wrap_kfd_mgpu_alloc_shared(uint64_t n);

static void *note(void *p, int gpu, size_t n, const char *what) {
    if (!p || !on()) return p;
    pthread_mutex_lock(&T.m);
    char nm[44];
    snprintf(nm, sizeof nm, "%s", T.scope ? T.scope : what);
    const Ent *e = enter(p, gpu, n, pages(n), 0, nm);
    if (e && T.printed) show(e);
    pthread_mutex_unlock(&T.m);
    return p;
}
void *__wrap_kfd_mgpu_alloc_vram(int gpu, uint64_t n, uint32_t flags) {
    if (on() && T.when) return step1_mem_add(__real_kfd_mgpu_alloc_vram(gpu, step1_mem_room(n), flags), gpu, n, T.when, "%s", T.scope);
    return note(__real_kfd_mgpu_alloc_vram(gpu, n, flags), gpu, n, flags == 0xF0000001u ? "engine code" : "engine");
}
void *__wrap_kfd_mgpu_alloc_vram_p2p(int gpu, uint64_t n) { return note(__real_kfd_mgpu_alloc_vram_p2p(gpu, n), gpu, n, "engine arena, all GPUs"); }
void *__wrap_kfd_mgpu_alloc_shared(uint64_t n) { return note(__real_kfd_mgpu_alloc_shared(n), -1, n, "host, all GPUs"); }
