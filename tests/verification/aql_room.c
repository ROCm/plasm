// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// kfd_mgpu_room: its answer at every limit, and four threads that fill four queues after a grant.
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { GPUS, COUNT, FATAL, PROF, STAMP, STALLS };
enum { SIZE, RING, PTRS, BELL, WPTR, KICKED, CACHE, RECORD, Q_WRITE, Q_READ, CAP, HEAD };
extern uint8_t *const room_state[];
extern const uint32_t room_field[];
extern int kfd_mgpu_room(uint32_t n);
extern void kfd_mgpu_kick_all(void);
extern void kfd_mgpu_set_grid_yz(int y, int z);
extern void kfd_mgpu_set_cluster(int x, int y, int z);
extern void kfd_mgpu_enqueue(int gpu, void *desc, void *karg, uint32_t grid, uint32_t block, uint32_t lds);
extern void kfd_mgpu_enqueue_sys(int gpu, void *desc, void *karg, uint32_t grid, uint32_t block, uint32_t lds);
extern void kfd_mgpu_enqueue_nobar(int gpu, void *desc, void *karg, uint32_t grid, uint32_t block, uint32_t lds);

#define N 4
#define CHECK(c) do { if (!(c)) { printf("line %d: %s\n", __LINE__, #c); exit(1); } } while (0)
static _Alignas(4096) uint8_t ring[N][4096 * 64];
static _Alignas(4096) uint64_t queue[N][512];
static _Alignas(64) _Atomic uint64_t bell[N][8];
static _Alignas(64) uint32_t desc[16];
static uint32_t cap, head;

static uint64_t *ctx(int g, int f) { return (uint64_t *)(room_state[GPUS] + (size_t)g * room_field[SIZE] + room_field[f]); }
static uint32_t *flag(int f) { return (uint32_t *)room_state[f]; }
static _Atomic uint64_t *index_of(int g, int f) { return (_Atomic uint64_t *)((uint8_t *)queue[g] + room_field[f]); }

static void place(int g, uint64_t written, uint64_t read) {
    *ctx(g, RING) = (uintptr_t)ring[g];
    *ctx(g, PTRS) = (uintptr_t)queue[g];
    *ctx(g, BELL) = (uintptr_t)bell[g];
    *ctx(g, WPTR) = *ctx(g, KICKED) = written;
    *ctx(g, CACHE) = 0;
    *index_of(g, Q_WRITE) = written;
    *index_of(g, Q_READ) = read;
    bell[g][0] = written - 1;
}

// every GPU at `written`, one of them with `read`, the others empty
static int ask(int g, uint64_t written, uint64_t read, uint32_t n) {
    for (int k = 0; k < N; ++k) place(k, written, k == g ? read : written);
    const int rc = kfd_mgpu_room(n);
    for (int k = 0; k < N; ++k) {
        CHECK(*ctx(k, WPTR) == written && *ctx(k, KICKED) == written);
        CHECK(*index_of(k, Q_WRITE) == written && bell[k][0] == written - 1);
        if (rc) CHECK(*ctx(k, CACHE) == *index_of(k, Q_READ));
    }
    CHECK(!*flag(FATAL) || !rc);
    return rc;
}

// every verdict as "written read slots verdict" for the comparison with the Lean rule
static void table(void) {
    const uint32_t room = cap - head, sizes[] = {1, 2, 16, 650, room - 1, room, room + 1, cap, 1u << 28, UINT32_MAX};
    const uint64_t at[] = {0, 1, room, cap, 3 * (uint64_t)cap + 17, (1ull << 32) - 5, 1ull << 63,
                           -(uint64_t)cap, -(uint64_t)room, -(uint64_t)head - 1, -(uint64_t)head, -(uint64_t)1};
    const uint64_t behind[] = {0, 1, 15, 16, room - 650, room - 1, room, room + 1, cap, -(uint64_t)1};
    for (int g = 0; g < N; ++g)
        for (unsigned a = 0; a < sizeof at / sizeof *at; ++a)
            for (unsigned s = 0; s < sizeof sizes / sizeof *sizes; ++s)
                for (unsigned b = 0; b < sizeof behind / sizeof *behind; ++b) {
                    const uint64_t read = at[a] - behind[b];
                    printf("%llu %llu %u %d\n", (unsigned long long)at[a], (unsigned long long)read, sizes[s],
                           ask(g, at[a], read, sizes[s]));
                }
}

static void answers(void) {
    const uint32_t room = cap - head, sizes[] = {0, 1, 2, 650, room - 1, room};
    const uint64_t at[] = {cap, 3 * (uint64_t)cap + 17, (1ull << 32) - 5, 1ull << 63};
    for (int g = 0; g < N; ++g)
        for (unsigned a = 0; a < 4; ++a)
            for (unsigned s = 0; s < 6; ++s) {
                const uint32_t n = sizes[s];
                const uint64_t oldest = at[a] + n - room;   // the read index that leaves exactly n slots
                CHECK(ask(g, at[a], oldest, n) == 1);
                CHECK(ask(g, at[a], oldest - 1, n) == 0);
            }
    CHECK(ask(0, 0, 0, room) == 1 && ask(0, 0, 0, room + 1) == 0 && ask(0, 0, 0, UINT32_MAX) == 0);
    CHECK(ask(2, 100, 101, 1) == 0);                                       // read index ahead of the producer
    CHECK(ask(0, -(uint64_t)head - 9, -(uint64_t)head - 9, 9) == 1);       // last indices before the counter's end
    CHECK(ask(0, -(uint64_t)head - 9, -(uint64_t)head - 9, 10) == 0);
    CHECK(ask(0, -(uint64_t)5, -(uint64_t)5, 9) == 0);
    for (int f = FATAL; f <= STAMP; ++f) {
        *flag(f) = 1; CHECK(ask(0, 50, 50, 1) == 0); *flag(f) = 0;
    }
    for (int g = 0; g < N; ++g) {
        *(uint32_t *)ctx(g, RECORD) = 1; CHECK(ask(0, 50, 50, 1) == 0); *(uint32_t *)ctx(g, RECORD) = 0;
    }
    CHECK(ask(0, 50, 50, 1) == 1);
}

static pthread_barrier_t gate;
static uint32_t count;
static int laps;

static void fill(int g, uint32_t n) {
    for (uint32_t i = 0; i < n; ++i) {
        void *karg = (void *)(((uintptr_t)(g + 1) << 32) + 64 * i);
        (i == 0 ? kfd_mgpu_enqueue_sys : i & 1 ? kfd_mgpu_enqueue_nobar : kfd_mgpu_enqueue)(g, desc, karg, 1024, 256, 0);
    }
}
static void *worker(void *arg) {
    for (int k = 0; k < laps; ++k) {
        pthread_barrier_wait(&gate);
        fill((int)(intptr_t)arg, count);
        pthread_barrier_wait(&gate);
    }
    return NULL;
}

static void parallel(void) {
    const uint32_t sizes[] = {650, cap - head, 1, 2048};
    pthread_t th[N];
    laps = 400;
    for (int g = 0; g < N; ++g) place(g, 7, 7);
    pthread_barrier_init(&gate, NULL, N + 1);
    for (int g = 0; g < N; ++g) CHECK(!pthread_create(&th[g], NULL, worker, (void *)(intptr_t)g));
    const uint64_t stalls = *(uint64_t *)room_state[STALLS];
    uint64_t from = 7;
    for (int k = 0; k < laps; ++k) {
        count = sizes[k % 4];
        // as full as the grant allows: the oldest packets are still unread
        for (int g = 0; g < N; ++g) {
            const uint64_t slack = cap - head - count;
            *index_of(g, Q_READ) = from - (slack < from ? slack : from);
        }
        memset(ring, 0, sizeof ring);
        CHECK(kfd_mgpu_room(count) == 1);
        pthread_barrier_wait(&gate);
        pthread_barrier_wait(&gate);
        for (int g = 0; g < N; ++g) {
            CHECK(bell[g][0] == from - 1 && *index_of(g, Q_WRITE) == from);   // no thread kicked
            CHECK(*ctx(g, WPTR) == from + count);
            for (uint32_t i = 0; i < count; ++i) {
                uint64_t karg; uint16_t header;
                const uint8_t *p = ring[g] + ((from + i) % cap) * 64;
                memcpy(&header, p, 2); memcpy(&karg, p + 0x28, 8);
                CHECK((header & 0xff) == 2 && karg == ((uint64_t)(g + 1) << 32) + 64 * i);
            }
        }
        kfd_mgpu_kick_all();
        from += count;
        for (int g = 0; g < N; ++g) CHECK(bell[g][0] == from - 1 && *index_of(g, Q_WRITE) == from);
    }
    for (int g = 0; g < N; ++g) pthread_join(th[g], NULL);
    CHECK(*(uint64_t *)room_state[STALLS] == stalls && !*flag(FATAL));
}

// Why the grant is needed: on a full ring one enqueue publishes the unfinished work of another GPU.
static void *reader(void *arg) {
    (void)arg;
    while (bell[1][0] != 102) sched_yield();
    *index_of(0, Q_READ) += 1;
    return NULL;
}
static void refused(void) {
    pthread_t th;
    const uint64_t full = cap - head;
    place(0, full, 0); place(1, 100, 100); place(2, 5, 5); place(3, 5, 5);
    CHECK(kfd_mgpu_room(1) == 0);
    fill(1, 3);
    CHECK(bell[1][0] == 99);
    CHECK(!pthread_create(&th, NULL, reader, NULL));
    fill(0, 1);
    pthread_join(th, NULL);
    CHECK(bell[1][0] == 102 && *ctx(0, WPTR) == full + 1 && !*flag(FATAL));
}

int main(void) {
    cap = room_field[CAP]; head = room_field[HEAD];
    CHECK(cap * 64 == sizeof ring[0]);
    *flag(COUNT) = N;
    kfd_mgpu_set_grid_yz(1, 1);
    kfd_mgpu_set_cluster(1, 1, 1);
    table();
    answers();
    parallel();
    refused();
    puts("AQL_ROOM_OK");
    return 0;
}
