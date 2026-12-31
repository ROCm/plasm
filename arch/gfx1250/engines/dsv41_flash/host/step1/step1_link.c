// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* See step1_link.h. */
#define _GNU_SOURCE
#include "step1_link.h"

#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <immintrin.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/eventfd.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

#define MAGIC 0x54503853u
#define BUSY_NS 20000000ull                   /* the thread keeps polling for so long after the last message, then it sleeps */
typedef struct { uint32_t magic, type; uint64_t key, n; } Head;
typedef struct Msg { struct Msg *next; int type; uint64_t key; size_t n; uint8_t p[]; } Msg;

static struct {
    Step1LinkOpt o;
    int fd, ev, up, end, sleeping, dead;      /* dead: no further send or receive */
    int fault, quiet;                         /* fault: the peer stopped, the stream still works; quiet: at the end, nothing is reported */
    pthread_t th;
    pthread_mutex_t m;
    pthread_cond_t c;
    uint8_t *out; size_t n_out, cap_out;      /* under m */
    uint64_t pushed;                          /* counts sends; the thread looks at it without the lock */
    Msg *first, **last;                       /* kept messages, under m */
    char why[256];
    uint64_t mo, bo, mi, bi;
} L = {.fd = -1, .ev = -1, .m = PTHREAD_MUTEX_INITIALIZER, .c = PTHREAD_COND_INITIALIZER};

static uint64_t now_ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec; }
__attribute__((format(printf, 3, 4))) static int fail(char *err, size_t cap, const char *f, ...) {
    va_list v; va_start(v, f); if (err && cap) vsnprintf(err, cap, f, v); va_end(v); return -1;
}

/* ---- setup, blocking with a limit */
static int xfer(int fd, void *p, size_t n, int out, uint64_t end) {
    uint8_t *b = p;
    while (n) {
        struct pollfd q = {fd, out ? POLLOUT : POLLIN, 0};
        const uint64_t t = now_ns();
        if (t >= end) return -1;
        const uint64_t ms = (end - t) / 1000000 + 1;
        const int k = poll(&q, 1, ms > 1000 ? 1000 : (int)ms);
        if (k < 0 && errno != EINTR) return -1;
        if (k <= 0) continue;
        const ssize_t r = out ? send(fd, b, n, MSG_NOSIGNAL | MSG_DONTWAIT) : recv(fd, b, n, MSG_DONTWAIT);
        if (!r && !out) return -1;
        if (r < 0) { if (errno == EAGAIN || errno == EINTR) continue; return -1; }
        b += r; n -= (size_t)r;
    }
    return 0;
}
static int hello_ok(int fd, const void *hello, size_t n, int tray, char *err, size_t cap) {
    const uint64_t end = now_ns() + 10000000000ull;
    Head h = {MAGIC, LK_HELLO, (uint64_t)tray, n}, g;
    uint8_t *b = malloc(n + 1);
    int rc = -1;
    if (!b) return fail(err, cap, "host memory");
    if (xfer(fd, &h, sizeof h, 1, end) || xfer(fd, (void *)(uintptr_t)hello, n, 1, end) || xfer(fd, &g, sizeof g, 0, end)) fail(err, cap, "the other side does not answer");
    else if (g.magic != MAGIC || g.type != LK_HELLO) fail(err, cap, "the other side is not a server of this kind");
    else if (g.key != (uint64_t)!tray) fail(err, cap, "both sides are tray %d", tray);
    else if (g.n != n) rc = fail(err, cap, "the settings of the two trays have another form (%llu and %zu bytes): not the same program", (unsigned long long)g.n, n) - 1;
    else if (xfer(fd, b, n, 0, end)) fail(err, cap, "the other side stopped in the greeting");
    else if (memcmp(b, hello, n)) {
        /* text: name the first line that differs */
        const char *x = hello, *y = (const char *)b;
        size_t i = 0, s = 0;
        while (i < n && x[i] == y[i]) { if (x[i] == '\n') s = i + 1; ++i; }
        size_t e = s, f = s;
        while (e < n && x[e] && x[e] != '\n') ++e;
        while (f < n && y[f] && y[f] != '\n') ++f;
        rc = fail(err, cap, "the trays differ: here \"%.*s\", there \"%.*s\"", (int)(e - s), x + s, (int)(f - s), y + s) - 1;
    } else rc = 0;
    free(b);
    return rc;
}

/* ---- the thread */
static void lost(const char *why) {
    if (__atomic_exchange_n(&L.dead, 1, __ATOMIC_SEQ_CST)) return;
    pthread_mutex_lock(&L.m);
    if (!L.why[0]) snprintf(L.why, sizeof L.why, "%s", why);
    pthread_cond_broadcast(&L.c);
    pthread_mutex_unlock(&L.m);
    if (L.o.on_fault && !L.quiet) L.o.on_fault(L.o.ctx, why);
}
static void deliver(const Head *h, uint8_t *p) {
    if (h->type == LK_ALIVE) return;
    if (h->type == LK_FAULT) {
        char t[256];
        snprintf(t, sizeof t, "the other tray stopped: %.*s", (int)(h->n > 200 ? 200 : h->n), (const char *)p);
        pthread_mutex_lock(&L.m);
        const int again = L.fault || L.quiet;
        L.fault = 1;
        pthread_cond_broadcast(&L.c);
        pthread_mutex_unlock(&L.m);
        if (!again && L.o.on_fault) L.o.on_fault(L.o.ctx, t);
        return;
    }
    if (L.o.on_msg && L.o.on_msg(L.o.ctx, (int)h->type, h->key, p, (size_t)h->n)) return;
    Msg *m = malloc(sizeof *m + h->n);
    if (!m) { lost("no host memory for a message"); return; }
    *m = (Msg){.type = (int)h->type, .key = h->key, .n = (size_t)h->n};
    memcpy(m->p, p, h->n);
    pthread_mutex_lock(&L.m);
    *L.last = m; L.last = &m->next;
    pthread_cond_broadcast(&L.c);
    pthread_mutex_unlock(&L.m);
}
static void *run(void *arg) {
    (void)arg;
    uint8_t *in = NULL, *snd = NULL;
    size_t n_in = 0, cap_in = 1 << 16, n_snd = 0, at = 0, cap_snd = 0;
    uint64_t heard = now_ns(), said = heard, busy = heard, seen = 0;
    if (!(in = malloc(cap_in))) { lost("host memory"); return NULL; }
    while (!L.dead) {
        uint64_t t = now_ns();
        /* send */
        if (at == n_snd && __atomic_load_n(&L.pushed, __ATOMIC_ACQUIRE) != seen) {
            pthread_mutex_lock(&L.m);
            uint8_t *x = snd; const size_t cx = cap_snd;
            snd = L.out; n_snd = L.n_out; cap_snd = L.cap_out; at = 0;
            L.out = x; L.cap_out = cx; L.n_out = 0; seen = L.pushed;
            pthread_mutex_unlock(&L.m);
            busy = t;
        }
        if (at == n_snd && t - said > 300000000ull) {
            const Head h = {MAGIC, LK_ALIVE, 0, 0};
            if (cap_snd < sizeof h) { free(snd); snd = malloc(cap_snd = 4096); if (!snd) { lost("host memory"); break; } }
            memcpy(snd, &h, sizeof h); n_snd = sizeof h; at = 0;
        }
        while (at < n_snd) {
            const ssize_t r = send(L.fd, snd + at, n_snd - at, MSG_NOSIGNAL | MSG_DONTWAIT);
            if (r > 0) { at += (size_t)r; L.bo += (uint64_t)r; said = t; continue; }
            if (r < 0 && (errno == EAGAIN || errno == EINTR)) break;
            lost("the connection to the other tray broke");
            break;
        }
        /* receive */
        const ssize_t r = recv(L.fd, in + n_in, cap_in - n_in, MSG_DONTWAIT);
        if (r == 0) { lost("the other tray closed the connection"); break; }
        if (r < 0 && errno != EAGAIN && errno != EINTR) { lost("the connection to the other tray broke"); break; }
        if (r > 0) {
            heard = t; n_in += (size_t)r; L.bi += (uint64_t)r;
            size_t o = 0;
            while (n_in - o >= sizeof(Head)) {
                Head h;
                memcpy(&h, in + o, sizeof h);
                if (h.magic != MAGIC || !h.type || h.type >= LK_TYPES || h.n > STEP1_LINK_MAX) { lost("a damaged message from the other tray"); break; }
                if (n_in - o < sizeof h + h.n) {
                    if (cap_in < sizeof h + h.n) {
                        uint8_t *x = malloc(sizeof h + h.n);
                        if (!x) { lost("host memory"); break; }
                        memcpy(x, in + o, n_in - o); free(in); in = x; cap_in = sizeof h + h.n; n_in -= o; o = 0;
                    }
                    break;
                }
                if (h.type != LK_ALIVE) { busy = t; L.mi++; }
                deliver(&h, in + o + sizeof h);
                o += sizeof h + h.n;
            }
            if (o) { memmove(in, in + o, n_in - o); n_in -= o; }
            continue;
        }
        if ((double)(t - heard) * 1e-9 > L.o.silence_s) { lost("the other tray has been silent for too long"); break; }
        if (at == n_snd && L.end && __atomic_load_n(&L.pushed, __ATOMIC_ACQUIRE) == seen) break;
        if (t - busy < BUSY_NS) { for (int i = 0; i < 8; ++i) _mm_pause(); continue; }
        /* idle: sleep until a byte comes, a send, or the next sign of life */
        __atomic_store_n(&L.sleeping, 1, __ATOMIC_SEQ_CST);
        if (__atomic_load_n(&L.pushed, __ATOMIC_SEQ_CST) == seen || at < n_snd) {
            struct pollfd q[2] = {{L.fd, (short)(POLLIN | (at < n_snd ? POLLOUT : 0)), 0}, {L.ev, POLLIN, 0}};
            poll(q, 2, 100);
            uint64_t x;
            if (q[1].revents && read(L.ev, &x, 8) < 0) { }
        }
        __atomic_store_n(&L.sleeping, 0, __ATOMIC_SEQ_CST);
    }
    free(in); free(snd);
    return NULL;
}

int step1_link_open(const Step1LinkOpt *o, const void *hello, size_t n, double limit_s, char *err, size_t cap) {
    if (L.up) return fail(err, cap, "the link is open already");
    struct sockaddr_in a = {.sin_family = AF_INET, .sin_port = htons((uint16_t)o->port)};
    if (inet_pton(AF_INET, o->ip, &a.sin_addr) != 1) return fail(err, cap, "%s is not an IPv4 address", o->ip);
    const uint64_t end = now_ns() + (uint64_t)(limit_s * 1e9);
    const int on = 1;
    char why[256] = "no answer";
    int fd = -1, rc = -1;
    if (o->tray == 0) {
        const int l = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
        setsockopt(l, SOL_SOCKET, SO_REUSEADDR, &on, sizeof on);
        if (l < 0 || bind(l, (struct sockaddr *)&a, sizeof a) || listen(l, 4)) { if (l >= 0) close(l); return fail(err, cap, "cannot listen on %s:%d: %s", o->ip, o->port, strerror(errno)); }
        while (rc == -1 && now_ns() < end) {   /* a stranger is sent away; a tray with other settings ends the start */
            struct pollfd q = {l, POLLIN, 0};
            if (poll(&q, 1, 200) <= 0) continue;
            if ((fd = accept4(l, NULL, NULL, SOCK_CLOEXEC)) < 0) continue;
            if ((rc = hello_ok(fd, hello, n, 0, why, sizeof why))) { close(fd); fd = -1; }
        }
        close(l);
    } else {
        while (rc == -1 && now_ns() < end) {
            fd = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
            if (fd < 0) return fail(err, cap, "socket: %s", strerror(errno));
            if (connect(fd, (struct sockaddr *)&a, sizeof a)) { snprintf(why, sizeof why, "%s", strerror(errno)); close(fd); fd = -1; usleep(200000); continue; }
            if ((rc = hello_ok(fd, hello, n, 1, why, sizeof why))) { close(fd); fd = -1; if (rc == -1) usleep(200000); }
        }
    }
    if (rc) return fail(err, cap, "no link to tray %d at %s:%d: %s", !o->tray, o->ip, o->port, why);
    setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &on, sizeof on);
    L.o = *o; L.fd = fd; L.end = L.dead = L.fault = L.quiet = 0; L.why[0] = 0; L.first = NULL; L.last = &L.first;
    L.ev = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
    if (L.ev < 0 || pthread_create(&L.th, NULL, run, NULL)) { close(fd); L.fd = -1; return fail(err, cap, "link thread"); }
    L.up = 1;
    return 0;
}

int step1_link_send(int type, uint64_t key, const void *p, size_t n) {
    if (!L.up || L.dead || n > STEP1_LINK_MAX) return -1;
    const Head h = {MAGIC, (uint32_t)type, key, n};
    pthread_mutex_lock(&L.m);
    if (L.n_out + sizeof h + n > L.cap_out) {
        size_t c = L.cap_out ? L.cap_out : 1 << 16;
        while (c < L.n_out + sizeof h + n) c *= 2;
        uint8_t *x = realloc(L.out, c);
        if (!x) { pthread_mutex_unlock(&L.m); return -1; }
        L.out = x; L.cap_out = c;
    }
    memcpy(L.out + L.n_out, &h, sizeof h);
    if (n) memcpy(L.out + L.n_out + sizeof h, p, n);
    L.n_out += sizeof h + n; L.mo++;
    __atomic_add_fetch(&L.pushed, 1, __ATOMIC_SEQ_CST);
    pthread_mutex_unlock(&L.m);
    if (__atomic_load_n(&L.sleeping, __ATOMIC_SEQ_CST)) { const uint64_t one = 1; if (write(L.ev, &one, 8) < 0) { } }
    return 0;
}

long step1_link_take(int type, uint64_t key, void *p, size_t cap, double limit_s) {
    const uint64_t end = now_ns() + (uint64_t)(limit_s * 1e9);
    long rc = -1;
    if (!L.up) return -1;
    pthread_mutex_lock(&L.m);
    for (;;) {
        Msg **q = &L.first;
        while (*q && (*q)->type != type) q = &(*q)->next;
        if (*q) {   /* also after a fault: what came before it counts */
            Msg *m = *q;
            if (m->key == key && m->n <= cap) { if (m->n) memcpy(p, m->p, m->n); rc = (long)m->n; }
            *q = m->next;
            if (L.last == &m->next) L.last = q;
            free(m);
            break;
        }
        if (L.dead || (L.fault && !L.quiet)) break;
        const uint64_t t = now_ns();
        if (t >= end) break;
        struct timespec w;
        clock_gettime(CLOCK_REALTIME, &w);
        w.tv_nsec += 50000000; if (w.tv_nsec >= 1000000000) { w.tv_nsec -= 1000000000; w.tv_sec++; }
        pthread_cond_timedwait(&L.c, &L.m, &w);
    }
    pthread_mutex_unlock(&L.m);
    return rc;
}

int step1_link_barrier(uint64_t key, const void *mine, void *other, size_t n, double limit_s) {
    if (step1_link_send(LK_BARRIER, key, mine, n)) return -1;
    return step1_link_take(LK_BARRIER, key, other, n, limit_s) == (long)n ? 0 : -1;
}
int step1_link_alive(void) { return L.up && !L.dead && !L.fault; }
int step1_link_ending(void) { L.quiet = 1; return L.up && !L.dead ? 0 : -1; }
void step1_link_fault(const char *why) { step1_link_send(LK_FAULT, 0, why, strlen(why)); }
void step1_link_fault_raw(void) {
    static const struct { Head h; char t[16]; } m = {{MAGIC, LK_FAULT, 0, 16}, "it got a signal"};
    if (L.fd >= 0 && send(L.fd, &m, sizeof m, MSG_NOSIGNAL | MSG_DONTWAIT) < 0) { }
}
void step1_link_close(void) {
    if (!L.up) return;
    L.end = 1;
    const uint64_t one = 1;
    if (write(L.ev, &one, 8) < 0) { }
    pthread_join(L.th, NULL);
    shutdown(L.fd, SHUT_RDWR); close(L.fd); close(L.ev);
    L.fd = L.ev = -1; L.up = 0;
    while (L.first) { Msg *m = L.first; L.first = m->next; free(m); }
    free(L.out); L.out = NULL; L.cap_out = L.n_out = 0;
}
void step1_link_stats(uint64_t *mo, uint64_t *bo, uint64_t *mi, uint64_t *bi) { *mo = L.mo; *bo = L.bo; *mi = L.mi; *bi = L.bi; }
