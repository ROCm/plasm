// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* See step1_tp8.h. */
#define _GNU_SOURCE
#include "step1_tp8.h"

#include <dirent.h>
#include <immintrin.h>
#include <pthread.h>
#include <signal.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#include "dsv41_seg_copy.h"
#include "step1_fabric.h"
#include "step1_link.h"

extern char **environ;
#define RING 256u
#define LOOP_S 30.0                              /* an iteration of the main loop, an engine step: longer is a fault */
#define TEST_OFF (C1_STOP_OFF + (2u << 20))      /* a part of a receive buffer that no step uses */
enum { EV_SUBMIT = 1, EV_HANG_UP, EV_STOP };
enum { B_OPEN = 1, B_SHARE, B_MAPPED, B_TEST, B_READY, B_DRAIN_HASH, B_CHECK_HASH };
/* the status copy: segments in this order; the first N_SHORT in every step, all in a full one */
enum { G_STOP, G_EPOCH, G_MIDS, N_SHORT, G_LITE = N_SHORT, G_EX1, G_CNT, G_EXIT, N_FULL };
static const uint32_t seg_at[N_FULL] = {64, 128, 192, 1024, 2048, 3072, 4096}, seg_n[N_FULL] = {16, 16, 32, 1024, 1024, 512, 2048};
enum { D_SEG = 256, D_COUNT = 1024, D_TEST = 2048, D_BYTES = 4096, TARGET_AT = 6144, HOST_BYTES = 8192 };   /* device block: 4 arguments of 64 bytes, segments, counters, test words */
typedef struct Iter { struct Iter *next; uint64_t k; size_t n; uint8_t p[]; } Iter;
typedef struct { uint64_t epoch, in, out; } Sum;

static struct {
    int tray, load_only, check_only, has_link, opened, finished;
    char ip[64]; int port;
    char *text; size_t n_text, cap_text;
    double peer_s, step_s;
    uint64_t ack_steps, epoch0;
    /* fault */
    int fault, finishing;
    char why[320];
    pthread_mutex_t m;
    /* watchdog */
    pthread_t dog;
    uint64_t deadline;                           /* ns, 0: nothing to watch */
    const char *doing;
    /* device side */
    Step1Gpu4Ctx *g;
    Step1ServeBridge *b;
    Dsv41Engine *e;
    C1Outputs *outh[4];
    uint64_t recv[4];
    int sync_bad;                                /* a wait failed: the queues may not be empty */
    uint8_t *dev[4], *host[4];
    Dsv41Seg seg[4][N_FULL];
    uint64_t ticket; int n_seg, seg_ok;
    uint32_t ex1[4][C1_GROUPS];
    uint64_t launched;                           /* step and batch state that tray 1 has rung for */
    uint64_t rings, acked;
    /* the other tray's imports */
    int told, gone;                              /* told: it has our handles; gone: 1 it has dropped its imports, 2 it could not */
    volatile sig_atomic_t hold, release;
    /* iterations */
    uint64_t it, granted;
    int want_stop, asked;
    uint8_t *ev; size_t n_ev, cap_ev;
    uint64_t *gone_ids; size_t n_gone_ids, cap_gone_ids;   /* hang-ups that wait for a window */
    uint32_t *last_ids; uint32_t n_last;
    Iter *first, **last;
    Dsv41Serve *s;
    Dsv41ServeWait wait; void *wait_ctx;
    uint64_t engine_steps, engine_diff, windows, waited, wait_ns;
    uint64_t check_first, first_checks, first_diff, first_wait_ns;
    /* hashes */
    uint64_t h_in, h_step, h_prep, prep_hits;
    Sum mine[RING], theirs[RING];
    uint64_t compared;
} T = {.tray = -1, .check_first = 1, .m = PTHREAD_MUTEX_INITIALIZER, .peer_s = 1800, .step_s = 5, .ack_steps = 64, .epoch0 = 2};

static uint64_t now_ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec; }
__attribute__((format(printf, 3, 4))) static int fail(char *err, size_t cap, const char *f, ...) {
    va_list v; va_start(v, f); if (err && cap) vsnprintf(err, cap, f, v); va_end(v); return -1;
}
#define ULL(x) ((unsigned long long)(x))

/* Diagnostic only. TRACE=1 records CPU intervals and uses the normal full
 * status copy. TRACE=2 also repeats the exact same write-through dispatch
 * on the B steps of each ABBA block. Never remove a real write-through. */
typedef struct {
    uint64_t start, kick, gate, preview, peer, delivered, prepared, sync, end;
    uint32_t index, epoch, bank, hits, wt, ready, target, ex1, acc;
} StepClock;
static uint64_t trace;
static StepClock log_steps[4096], *sc;
static unsigned logged;

/* Diagnostic mode 3. Keep one request and its working set. Vary only the
 * time idle between completed steps. Never sleep with a GPU queue in flight. */
static unsigned trace_pause_ms(uint64_t next) {
    static const unsigned ms[6] = {0, 2, 12, 12, 2, 0};
    if (trace != 3 || next < 96 || next >= 4096 || next % 16) return 0;
    return ms[(next / 16) % 6];
}

unsigned step1_tp8_more_wt(void) {
    if (trace != 2 || T.b->steps_run < 64 || T.b->steps_run >= 4096) return 0;
    unsigned i = T.b->steps_run & 3;
    return i == 1 || i == 2 ? 4 : 0;
}
void step1_tp8_prepared(void) {
    if (!sc) return;
    sc->prepared = now_ns();
    for (int r = 0; r < 4; ++r)
        sc->ready += __atomic_load_n((uint64_t *)(void *)T.host[r], __ATOMIC_ACQUIRE) == T.ticket;
}
static void trace_end(void) {
    if (!sc) return;
    sc->end = now_ns();
    const uint32_t os = T.b->out_slot & 1u;
    sc->acc = 1u + T.b->rank[0].outh->verdict[os][0][0];
    for (int r = 0; r < 4; ++r) {
        const uint32_t *lite = (void *)(T.host[r] + seg_at[G_LITE]);
        const uint32_t *ex1 = (void *)(T.host[r] + seg_at[G_EX1]);
        const uint64_t *ex = (void *)(T.host[r] + seg_at[G_EXIT]);
        uint32_t first = lite[0];
        for (int j = 1; j < C1_GROUPS; ++j)
            if ((int32_t)(lite[j] - first) < 0) first = lite[j];
        for (int j = 0; j < C1_GROUPS; ++j) {
            const uint32_t span = (uint32_t)ex[j] - first;
            if (span > sc->target) sc->target = span;
            const uint32_t dt = ex1[j] - first;
            if (ex1[j] && dt <= span && dt > sc->ex1) sc->ex1 = dt;
        }
    }
    sc = NULL;
}
#include "step1_primer.h"

static void trace_print(void) {
    for (unsigned i = 0; i < logged; ++i) {
        const StepClock *c = &log_steps[i];
        if (!c->end) continue;
        fprintf(stderr, "TP8CLOCK %d %u %u %u %u %u %u %u %u %u %llu %llu %llu %llu %llu %llu %llu %llu %llu\n",
                T.tray, c->index, c->epoch, c->bank, c->hits, c->wt, c->ready, c->target, c->ex1, c->acc,
                ULL(c->start), ULL(c->kick), ULL(c->gate), ULL(c->preview), ULL(c->peer),
                ULL(c->delivered), ULL(c->prepared), ULL(c->sync), ULL(c->end));
    }
}

/* ---- faults */
static void stop_words(void) {                   /* also from a signal handler. Stores only */
    const uint32_t v = 0x80000000u | (T.b ? T.b->step_epoch : 1u);
    /* host memory first: read at the start gate */
    for (int r = 0; r < 4; ++r) if (T.outh[r]) __atomic_store_n((uint32_t *)(void *)((uint8_t *)T.outh[r] + C1_OUTH_HOST_STOP_OFF), v, __ATOMIC_RELEASE);
    /* then the local STOP words: read by every wait inside a step, and by the draft at its start. A stop in the middle of a
     * target must reach the draft too, and the draft does not look at host memory */
    for (int r = 0; r < 4; ++r) if (T.recv[r]) __atomic_store_n((uint32_t *)(uintptr_t)(T.recv[r] + C1_STOP_OFF), v, __ATOMIC_RELEASE);
    _mm_sfence();
}
static int faulted(const char **why) { if (!__atomic_load_n(&T.fault, __ATOMIC_SEQ_CST)) return 0; if (why) *why = T.why; return 1; }
static void fault(const char *why, int tell) {
    pthread_mutex_lock(&T.m);
    const int again = T.fault || T.finishing;
    if (!again) { snprintf(T.why, sizeof T.why, "%s", why); __atomic_store_n(&T.fault, 1, __ATOMIC_SEQ_CST); }
    pthread_mutex_unlock(&T.m);
    if (again) return;
    if (tell) step1_link_fault(why);             /* first: a store to a dead device could block */
    stop_words();
    fprintf(stderr, "server: tray %d: FAULT: %s\n", T.tray, why);
}
void step1_tp8_fault(const char *why) { fault(why, 1); }
static void link_fault(void *c, const char *why) { (void)c; fault(why, 0); }

/* ---- the watchdog */
static void watch(double s, const char *what) {
    __atomic_store_n(&T.doing, what, __ATOMIC_RELAXED);
    __atomic_store_n(&T.deadline, s > 0 ? now_ns() + (uint64_t)(s * 1e9) : 0, __ATOMIC_RELEASE);
}
static void *dog_run(void *a) {
    (void)a;
    uint64_t said = 0;
    for (;;) {
        const struct timespec w = {0, 10000000};
        nanosleep(&w, NULL);
        if (__atomic_load_n(&T.finishing, __ATOMIC_ACQUIRE)) return NULL;
        const uint64_t d = __atomic_load_n(&T.deadline, __ATOMIC_ACQUIRE), t = now_ns();
        if (!d || t < d) continue;
        char why[200];
        snprintf(why, sizeof why, "the main thread is stuck in: %s", __atomic_load_n(&T.doing, __ATOMIC_RELAXED));
        if (!said) fault(why, 1);
        if (t - said > 60000000000ull) {
            said = t;
            fprintf(stderr, "server: tray %d: watchdog: %s. STOP words are set, the other tray knows. This process still holds its imports and its shared memory\n", T.tray, why);
        }
    }
}

/* ---- a crash, and the wait for the other tray at the end */
static void on_release(int s) { (void)s; if (T.hold) T.release = 1; }
static void on_crash(int sig) {                  /* the other tray must not wait for ranks that are gone, nor lose memory it still has mapped */
    step1_link_fault_raw();
    stop_words();
    if (T.told && T.gone != 1) {
        static const char m[] = "server: CRASHED: STOP words set, the other tray was told. This process holds its shared memory until that tray has dropped its imports, or SIGUSR1\n";
        if (write(2, m, sizeof m - 1) < 0) { }
        T.hold = 1;
        const struct timespec w = {0, 50000000};
        while (__atomic_load_n(&T.gone, __ATOMIC_ACQUIRE) != 1 && !T.release) nanosleep(&w, NULL);
    }
    signal(sig, SIG_DFL);
    raise(sig);
}
static int hold(int dropped) {                   /* 0: nobody has an import any more, -1: released by the operator */
    const uint64_t t0 = now_ns();
    uint64_t next = t0 + 5000000000ull;
    T.hold = 1;
#ifdef SV_DRY
    const char *lim = getenv("DSV41_DRY_HOLD_S");
    const uint64_t end = lim ? t0 + strtoull(lim, NULL, 10) * 1000000000ull : UINT64_MAX;
#endif
    while (__atomic_load_n(&T.gone, __ATOMIC_ACQUIRE) != 1 || !dropped) {
        if (T.release) { T.hold = 0; return -1; }
        const uint64_t t = now_ns();
#ifdef SV_DRY
        if (t > end) { fprintf(stderr, "server: tray %d: dry: the hold ends here\n", T.tray); T.hold = 0; return -1; }
#endif
        if (t >= next) {
            next = t + 30000000000ull;
            if (T.gone == 1) fprintf(stderr, "server: tray %d: HOLDING: the own imports are still mapped. Reboot both trays together, or send SIGUSR1 to process %d to end it\n", T.tray, (int)getpid());
            else fprintf(stderr, "server: tray %d: HOLDING the shared memory: tray %d %s. Look at tray %d: when its server process is gone or the machine is down, "
                            "send SIGUSR1 to process %d here. Do not kill this process with SIGKILL\n", T.tray, !T.tray,
                    T.gone == 2 ? "could not drop its imports" : "has not said that it dropped its imports", !T.tray, (int)getpid());
        }
        usleep(2000);
    }
    T.hold = 0;
    return 0;
}

/* ---- arguments */
int step1_tp8_arg(const char *n, const char *v) {
    if (!strcmp(n, "--run-tp8-tray")) { if (T.tray >= 0 || (strcmp(v, "0") && strcmp(v, "1"))) return -1; T.tray = v[0] - '0'; return 0; }
    if (!strcmp(n, "--check-only")) { if (strcmp(v, "0") && strcmp(v, "1")) return -1; T.check_only = v[0] - '0'; return 0; }
    if (!strcmp(n, "--tp8-stage")) { if (strcmp(v, "serve") && strcmp(v, "load")) return -1; T.load_only = v[0] == 'l'; return 0; }
    if (!strcmp(n, "--tp8-link")) {
        const char *c = strrchr(v, ':');
        char *e;
        if (!c || c == v || (size_t)(c - v) >= sizeof T.ip) return -1;
        snprintf(T.ip, sizeof T.ip, "%.*s", (int)(c - v), v);
        const long p = strtol(c + 1, &e, 10);
        if (*e || e == c + 1 || p < 1024 || p > 65535) return -1;
        T.port = (int)p; T.has_link = 1;
        return 0;
    }
    return 1;
}
static int env_num(const char *n, uint64_t *v, char *err, size_t cap) {
    const char *s = getenv(n);
    char *e;
    if (!s || !*s) return 0;
    *v = strtoull(s, &e, 10);
    return *s < '0' || *s > '9' || *e ? fail(err, cap, "%s=%s: want a number", n, s) : 0;
}
int step1_tp8_args_ok(char *err, size_t cap) {
    uint64_t p = 1800, st = 5;
    if (env_num("DSV41_TP8_TRACE", &trace, err, cap) || trace > 3)
        return fail(err, cap, "DSV41_TP8_TRACE must be 0, 1, 2 or 3");
    primer_mode = primer_parse(getenv("DSV41_TP8_PRIMER"));
    if (primer_mode < 0 || (primer_mode && trace != 1))
        return fail(err, cap, "DSV41_TP8_PRIMER needs none/repeat/real and DSV41_TP8_TRACE=1");
    if (env_num("DSV41_TP8_ACK_STEPS", &T.ack_steps, err, cap) || env_num("DSV41_TP8_EPOCH0", &T.epoch0, err, cap) ||
        env_num("DSV41_TP8_PEER_S", &p, err, cap) || env_num("DSV41_TP8_STEP_S", &st, err, cap)) return -1;
    if (env_num("DSV41_TP8_CHECK_FIRST", &T.check_first, err, cap) || T.check_first > 1)
        return fail(err, cap, "DSV41_TP8_CHECK_FIRST must be 0 or 1");
    if (T.epoch0 < 2 || T.epoch0 & 1 || T.epoch0 > 1ull << 30) return fail(err, cap, "DSV41_TP8_EPOCH0 must be even, 2 .. 2^30");
    if (!st || st > 60) return fail(err, cap, "DSV41_TP8_STEP_S must be 1 .. 60");
    T.peer_s = (double)p; T.step_s = (double)st;
    if (T.tray < 0 && T.check_only) T.tray = 0;
    if (T.tray < 0) return fail(err, cap, "this program opens 4 GPUs and memory of another tray: it starts only with --run-tp8-tray 0|1 (or --check-only 1)");
    if (!T.has_link && !T.check_only) return fail(err, cap, "needs --tp8-link IP:PORT, the address of tray 0");
    const char *s1 = getenv("DSV41_STEP1");
    if (!s1 || strcmp(s1, "1")) return fail(err, cap, "needs DSV41_STEP1=1: only the one-launch step uses the 8 GPUs");
    for (const char *const *q = (const char *const[]){"HIP_VISIBLE_DEVICES", "ROCR_VISIBLE_DEVICES", "GPU_DEVICE_ORDINAL", "CUDA_VISIBLE_DEVICES", NULL}; *q; ++q)
        if (getenv(*q)) return fail(err, cap, "%s is set: unset it, the ranks are the tray's GPUs 0 .. 3", *q);
    return 0;
}
int step1_tp8_tray(void) { return T.tray; }
int step1_tp8_check_only(void) { return T.check_only; }
int step1_tp8_load_only(void) { return T.load_only; }

/* ---- settings */
__attribute__((format(printf, 1, 2))) static void add(const char *f, ...) {
    va_list v;
    for (;;) {
        va_start(v, f);
        const int n = vsnprintf(T.text ? T.text + T.n_text : NULL, T.cap_text - T.n_text, f, v);
        va_end(v);
        if (n < 0) return;
        if (T.n_text + (size_t)n + 1 <= T.cap_text) { T.n_text += (size_t)n; return; }
        T.cap_text = 2 * (T.n_text + (size_t)n + 1);
        T.text = realloc(T.text, T.cap_text);
        if (!T.text) abort();
    }
}
static int str_cmp(const void *a, const void *b) { return strcmp(*(char *const *)a, *(char *const *)b); }
static int file_sha(const char *p, char hex[65]) {
    struct stat st;
    FILE *f = fopen(p, "rb");
    uint8_t *b = NULL;
    const int ok = f && !fstat(fileno(f), &st) && (b = malloc((size_t)st.st_size + 1)) && fread(b, 1, (size_t)st.st_size, f) == (size_t)st.st_size;
    if (ok) step1_gpu4_sha256(b, (size_t)st.st_size, hex);
    if (f) fclose(f);
    free(b);
    return ok ? 0 : -1;
}
/* names, sizes and, if `data`, the contents of the files of a folder that end in `end` */
static int folder(const char *path, const char *end, int data, char hex[65]) {
    DIR *d = opendir(path);
    struct dirent *e;
    char *nm[4096], *all = NULL;
    size_t n = 0, na = 0;
    if (!d) return -1;
    while ((e = readdir(d)) && n < 4096) { const size_t l = strlen(e->d_name), m = strlen(end); if (l > m && !strcmp(e->d_name + l - m, end)) nm[n++] = strdup(e->d_name); }
    closedir(d);
    qsort(nm, n, sizeof *nm, str_cmp);
    FILE *o = open_memstream(&all, &na);
    int bad = !o || !n;
    for (size_t i = 0; i < n; ++i) {
        char p[1400], h[65] = "-";
        struct stat st = {0};
        snprintf(p, sizeof p, "%s/%s", path, nm[i]);
        if (stat(p, &st) || (data && file_sha(p, h))) bad = 1;
        if (o) fprintf(o, "%s %lld %s\n", nm[i], (long long)st.st_size, h);
        free(nm[i]);
    }
    if (o) fclose(o);
    if (!bad) step1_gpu4_sha256(all, na, hex);
    free(all);
    return bad ? -1 : 0;
}
int step1_tp8_settings(int argc, char **argv, const char *model, const char *const *blobs, const char *const *files, const char *set_sha, char *err, size_t cap) {
    static const char *const local_arg[] = {"--run-tp8-tray", "--tp8-link", "--port", "--model", "--blobs", "--lut", "--seg-blob", NULL};
    static const char *const local_env[] = {"DSV41_STEP1_SET=", "DSV41_STEP1_HI_", "DSV41_STEP1_LOG=", "DSV41_DRY_", "DSV41_HTTP_READ_BUDGET=", "DSV41_FIFO_SKIP=", NULL};
    char hex[65];
    T.n_text = 0;
    add("8 ranks, protocol 1\nobject set %s\n", set_sha);
    if (file_sha("/proc/self/exe", hex)) return fail(err, cap, "cannot read the program itself");
    add("program %s\n", hex);
    if (folder(model, ".safetensors", 0, hex)) return fail(err, cap, "model folder %s", model);
    add("weight files %s\n", hex);
    for (; *blobs; ++blobs) if (!folder(*blobs, ".bin", 1, hex)) add("kernels %s\n", hex);   /* the prefill kernels: others could round differently */
    for (; *files; ++files) { if (file_sha(*files, hex)) return fail(err, cap, "cannot read %s", *files); add("file %s\n", hex); }
    for (int i = 1; i < argc; ++i) {
        int skip = 0;
        for (const char *const *q = local_arg; *q; ++q) skip |= !strcmp(argv[i], *q);
        if (skip) { ++i; continue; }
        add("%s", argv[i]);
        if (i + 1 < argc && argv[i + 1][0] != '-') add(" %s", argv[++i]);
        add("\n");
    }
    char *ev[1024];
    int n = 0;
    for (char **q = environ; *q && n < 1024; ++q) {
        int skip = strncmp(*q, "DSV41_", 6) != 0;
        for (const char *const *l = local_env; *l; ++l) skip |= !strncmp(*q, *l, strlen(*l));
        if (!skip) ev[n++] = *q;
    }
    qsort(ev, (size_t)n, sizeof *ev, str_cmp);
    for (int i = 0; i < n; ++i) add("%s\n", ev[i]);
    return 0;
}

/* ---- the link */
static void compare(uint64_t i) {                /* under T.m, which it may give up at a difference */
    const Sum *a = &T.mine[i], *b = &T.theirs[i];
    if (!a->epoch || a->epoch != b->epoch) return;
    if (a->in == b->in && a->out == b->out) { T.compared++; return; }
    char w[240];
    snprintf(w, sizeof w, "step %llu: the trays had different %s (%016llx %016llx, there %016llx %016llx)", ULL(a->epoch), a->in != b->in ? "inputs" : "results",
             ULL(a->in), ULL(a->out), ULL(b->in), ULL(b->out));
    pthread_mutex_unlock(&T.m);
    fault(w, 1);
    pthread_mutex_lock(&T.m);
}
static int on_msg(void *c, int type, uint64_t key, const void *p, size_t n) {
    (void)c;
    if (type == LK_LAUNCHED) { __atomic_store_n(&T.launched, key, __ATOMIC_RELEASE); return 1; }
    if (type == LK_GRANT) { __atomic_store_n(&T.granted, key, __ATOMIC_RELEASE); return 1; }
    if (type == LK_ASK_STOP) { __atomic_store_n(&T.want_stop, 1, __ATOMIC_RELEASE); return 1; }
    if (type == LK_GONE) { __atomic_store_n(&T.gone, key == 1 ? 1 : 2, __ATOMIC_RELEASE); return 1; }
    if (type == LK_HASH && n == sizeof(Sum)) {
        pthread_mutex_lock(&T.m);
        const uint64_t i = key / 2 % RING;
        memcpy(&T.theirs[i], p, n);
        compare(i);
        pthread_mutex_unlock(&T.m);
        return 1;
    }
    if (type == LK_ITER) {
        Iter *x = malloc(sizeof *x + n);
        if (!x) { fault("host memory", 1); return 1; }
        x->next = NULL; x->k = key; x->n = n; if (n) memcpy(x->p, p, n);
        pthread_mutex_lock(&T.m);
        *T.last = x; T.last = &x->next;
        pthread_mutex_unlock(&T.m);
        __atomic_store_n(&T.granted, key, __ATOMIC_RELEASE);
        return 1;
    }
    return 0;
}
static void at_exit(void) {
    if (!T.opened || T.finished) return;
    fault("this tray ended before its time", 1);
    fflush(NULL);
    const int c = step1_tp8_finish(1);
    if (c == STEP1_TP8_UNCLEAN) _exit(c);
}

int step1_tp8_open(char *err, size_t cap) {
    Step1LinkOpt o = {.tray = T.tray, .port = T.port, .silence_s = 10, .on_fault = link_fault, .on_msg = on_msg};
    char why[600];
    memcpy(o.ip, T.ip, sizeof o.ip);
    T.last = &T.first;
    signal(SIGPIPE, SIG_IGN);
    signal(SIGUSR1, on_release);
    fprintf(stderr, "server: tray %d: %s %s:%d\n", T.tray, T.tray ? "connecting to" : "waiting for tray 1 at", T.ip, T.port);
    if (step1_link_open(&o, T.text, T.n_text, T.peer_s, why, sizeof why)) return fail(err, cap, "%s", why);
    T.opened = 1;
    atexit(at_exit);
    if (pthread_create(&T.dog, NULL, dog_run, NULL)) return fail(err, cap, "watchdog thread");
    for (const int *q = (const int[]){SIGSEGV, SIGBUS, SIGILL, SIGFPE, SIGABRT, 0}; *q; ++q) signal(*q, on_crash);
    if (step1_link_barrier(B_OPEN, NULL, NULL, 0, 30)) return fail(err, cap, "the other tray left after the greeting");
    fprintf(stderr, "server: tray %d: linked, same program, settings and objects\n", T.tray);
    return 0;
}

/* ---- memory of the other tray */
void *step1_tp8_alloc(void *c, int gpu, size_t n) { (void)c; return step1_fabric_alloc(gpu, n); }

int step1_tp8_share(void *c, const int map[4], const uint64_t recv[4], uint64_t peer[4][4], char *err, size_t cap) {
    (void)c;
    Step1FabricShare mine[4], other[4];
    const char *w = "it did not get so far";
    memset(mine, 0, sizeof mine);
    /* from here on only kernels write to receive buffers, and the STOP words at a fault */
    for (int r = 0; r < 4; ++r) if (step1_fabric_export((const void *)(uintptr_t)recv[r], &mine[r], err, cap)) return -1;
    memcpy(T.recv, recv, sizeof T.recv);
    T.told = 1;
    if (step1_link_barrier(B_SHARE, mine, other, sizeof mine, T.peer_s)) { faulted(&w); return fail(err, cap, "no handles from the other tray: %s", w); }
    for (int r = 0; r < 4; ++r) for (int p = 0; p < 4; ++p) {
        if (other[p].offset + C1_RECV_BYTES > other[p].bytes) return fail(err, cap, "the other tray's receive buffer %d is too small", p);
        if (step1_fabric_import(map[r], &other[p], &peer[r][p], err, cap)) return -1;
    }
    if (step1_link_barrier(B_MAPPED, NULL, NULL, 0, 300)) { faulted(&w); return fail(err, cap, "the other tray did not map our memory: %s", w); }
    fprintf(stderr, "server: tray %d: 4 receive buffers shared, %d imports of the other tray's buffers (4 on each GPU)\n", T.tray, step1_fabric_imports());
    return 0;
}

/* ---- the copy launch: segments on the device, one ticket in host memory */
static int queue_copy(int r, int slot, uint32_t n, uint64_t ticket) {
    uint8_t *d = T.dev[r];
    const Dsv41SegCopyArgs a = {(const Dsv41Seg *)(void *)(d + D_SEG + slot * 256), (uint32_t *)(void *)(d + D_COUNT + slot * 64), (uint64_t *)(void *)(T.host[r] + (slot == 2 ? TARGET_AT : 0)), ticket, n, 0};
    memcpy(d + slot * 64, &a, sizeof a);
    _mm_sfence();
    const int gpu = T.g->rk[r].gpu;
    return T.g->kfd.enqueue_sys(T.g->kfd_ctx, gpu, T.e->rb_code[gpu], d + slot * 64, n * 256, 256, 0);
}
static int copies_done(uint64_t ticket) {        /* after the queues are empty the tickets are there; no wait without an end */
    const uint64_t end = now_ns() + 100000000ull;
    for (int r = 0; r < 4; ++r) while (__atomic_load_n((uint64_t *)(void *)T.host[r], __ATOMIC_ACQUIRE) != ticket) { if (now_ns() > end) return -1; _mm_pause(); }
    return 0;
}
int step1_tp8_attach(Step1Gpu4Ctx *g, Step1ServeBridge *b, Dsv41Serve *s, char *err, size_t cap) {
    if (!s->e || !s->e->rb_stage[0] || !s->e->rb_code[0]) return fail(err, cap, "needs --readback 1: results come to the host by copy launches only");
    for (int r = 0; r < 4; ++r) if (b->rank[r].recv_va != T.recv[r]) return fail(err, cap, "receive buffer %d is not the shared one", r);
    T.g = g; T.b = b; T.s = s; T.e = s->e;
    b->step_epoch = (uint32_t)T.epoch0;
    for (int r = 0; r < 4; ++r) {
        const Step1BridgeRank *k = &b->rank[r];
        if (!(T.dev[r] = g->kfd.alloc_vram_coarse(g->kfd_ctx, g->rk[r].gpu, D_BYTES)) || !(T.host[r] = g->kfd.alloc_host_coherent(g->kfd_ctx, HOST_BYTES))) return fail(err, cap, "memory for the status copy");
        memset(T.dev[r], 0, D_BYTES); memset(T.host[r], 0, HOST_BYTES);
        const uint64_t src[N_FULL] = {k->recv_va + C1_STOP_OFF, k->tpep_va, k->mids_va, k->recv_va + C1_LITE_OFF, k->recv_va + C1_EX1_STAMP_OFF, k->cnt_va + (40 + 3) * 512, k->tcom_va + STEP1_BR_TCOM_EXIT_OFF};
        for (int i = 0; i < N_FULL; ++i) {
            if (src[i] & 15) return fail(err, cap, "a status word of rank %d is not on 16 bytes", r);
            T.seg[r][i] = (Dsv41Seg){src[i], (uint64_t)(uintptr_t)(T.host[r] + seg_at[i]), seg_n[i], 0};
        }
        memcpy(T.dev[r] + D_SEG, T.seg[r], sizeof T.seg[r]);
        if (b->early_tokens) {
            Dsv41Seg target[2] = {T.seg[r][G_STOP], T.seg[r][G_EPOCH]};
            for (int i = 0; i < 2; i++) target[i].dst += TARGET_AT;
            memcpy(T.dev[r] + D_SEG + 2 * 256, target, sizeof target);
        }
        T.outh[r] = k->outh;
    }
    return primer_setup(g,err,cap);
}
/* Every GPU writes one line into every receive buffer, of both trays, then every tray copies its own buffers' lines to the host. */
static int links_test(char *err, size_t cap) {
    const char *w = "it did not get so far";
    const int rank0 = T.tray * 4;
    for (int stage = 0; stage < 2; ++stage) {
        const uint64_t ticket = ++T.ticket;
        for (int r = 0; r < 4; ++r) {
            Dsv41Seg sg[8];
            uint32_t line[16];
            for (int i = 0; i < 16; ++i) line[i] = 0x54500000u + (uint32_t)(rank0 + r) * 256u + (uint32_t)i;
            memcpy(T.dev[r] + D_TEST, line, sizeof line);
            for (int p = 0; p < 8; ++p) {
                const uint64_t to = p / 4 == T.tray ? T.recv[p % 4] : T.g->peer_recv[r][p % 4];
                sg[p] = stage ? (Dsv41Seg){T.recv[r] + TEST_OFF + 64u * (uint32_t)p, (uint64_t)(uintptr_t)(T.host[r] + 1024 + 64 * p), 64, 0}
                              : (Dsv41Seg){(uint64_t)(uintptr_t)(T.dev[r] + D_TEST), to + TEST_OFF + 64u * (uint32_t)(rank0 + r), 64, 0};
            }
            memcpy(T.dev[r] + D_SEG + 256, sg, sizeof sg);
            if (queue_copy(r, 1, 8, ticket)) return fail(err, cap, "links test: packet of rank %d", rank0 + r);
        }
        T.g->kfd.kick_all(T.g->kfd_ctx);
        watch(LOOP_S, "links test");
        const int rc = T.g->kfd.sync_all(T.g->kfd_ctx);
        watch(0, "start");
        if (rc || copies_done(ticket)) { T.sync_bad = rc != 0; return fail(err, cap, "links test: the copy launch did not end"); }
        if (!stage && step1_link_barrier(B_TEST, NULL, NULL, 0, 120)) { faulted(&w); return fail(err, cap, "links test on the other tray: %s", w); }
    }
    for (int r = 0; r < 4; ++r) for (int p = 0; p < 8; ++p) for (int i = 0; i < 16; ++i)
        if (((uint32_t *)(void *)(T.host[r] + 1024 + 64 * p))[i] != 0x54500000u + (uint32_t)p * 256u + (uint32_t)i) return fail(err, cap, "links test: rank %d's line did not arrive at rank %d", p, rank0 + r);
    memset(T.host[0] + 1024, 0, 512);
    fprintf(stderr, "server: tray %d: links test: a line from each of the 8 GPUs arrived at each of the 4 local ones\n", T.tray);
    return 0;
}

/* Behind write-through and before the draft, capture the target's STOP and
 * epoch with the same ordered system-scope copy used for final status.
 * Slot 2 has separate args, counter, ticket and payload. No CPU reads of recv. */
int step1_tp8_target_copy(int r) {
    if (faulted(NULL)) return -1;
    return queue_copy(r, 2, 2, (uint64_t)T.b->step_epoch + 1u);
}

typedef struct {
    uint64_t inputs;
    int32_t count, tok[6];
    uint32_t bank;
} Early;

static int host_stopped(void) {
    for (int r = 0; r < 4; r++)
        if (__atomic_load_n((uint32_t *)(void *)((uint8_t *)T.outh[r] + C1_OUTH_HOST_STOP_OFF), __ATOMIC_ACQUIRE)) return 1;
    return faulted(NULL);
}

/* Diagnostic only. On a missed preview keep the local cause until the exchange completes. */
enum { EARLY_READY = -1, PREVIEW_TIMEOUT = -2, PREVIEW_PENDING = -3 };
static int target_result(uint64_t epoch, uint64_t limit_ns, int32_t tok[6], int *late) {
    const uint64_t start = now_ns();
    if (!T.b->early_tokens) {
        /* No extra packet in prep-only mode. Speculate into inactive
         * memory only. Normal end-of-step checks still gate every token. */
        int n;
        while (!(n = step1_bridge_preview(T.b, tok))) {
            if (faulted(NULL)) return -1;
            if (now_ns() - start >= limit_ns) { *late = PREVIEW_TIMEOUT; return 0; }
            _mm_pause();
        }
        return n;
    }
    for (int r = 0; r < 4; ++r) {
        uint8_t *p = T.host[r] + TARGET_AT;
        while (__atomic_load_n((uint64_t *)(void *)p, __ATOMIC_ACQUIRE) != epoch + 1) {
            if (faulted(NULL)) return -1;
            if (now_ns() - start >= limit_ns) { *late = r; return 0; }
            _mm_pause();
        }
        if (*(uint32_t *)(void *)(p + 64) || *(uint32_t *)(void *)(p + 128) != (uint32_t)(epoch + 1)) return -1;
    }
    if (host_stopped()) return -1;
    const int n = step1_bridge_preview(T.b, tok);
    if (!n) *late = PREVIEW_PENDING;
    return n;
}

/* Both trays must take the same fallback path on a late ticket. The
 * exchange also checks the current inputs and all accepted tokens before
 * tray 0 can flush to HTTP. Only the serving threads touch the bridge. */
void step1_tp8_early_wait(uint64_t limit_ns) {
    Step1ServeBridge *b = T.b;
    const uint64_t e = b->step_epoch;
    Early mine = {.inputs = T.h_step, .bank = b->cur_bank}, peer;
    if ((!b->early_tokens && !b->overlap_prep) || !b->early_armed) { step1_tp8_fault("early tokens not armed"); return; }
    b->early_armed = 0;
    int late = EARLY_READY;
    mine.count = target_result(e, limit_ns, mine.tok, &late);
    if (sc) sc->preview = now_ns();
    if (mine.count < 0) { step1_tp8_fault("invalid early target result or STOP"); return; }
#ifdef SV_DRY
    if (T.tray && getenv("DSV41_DRY_TP8_EARLY_SKEW")) mine.tok[0] ^= 1;
    if (T.tray && getenv("DSV41_DRY_TP8_EARLY_MISS")) mine.count = 0;
#endif
    if (step1_link_send(LK_EARLY, e, &mine, sizeof mine) ||
        step1_link_take(LK_EARLY, e, &peer, sizeof peer, T.step_s) != (long)sizeof peer) {
        step1_tp8_fault("early target exchange failed"); return;
    }
    if (sc) sc->peer = now_ns();
    if (host_stopped() || peer.count < 0 || peer.count > 6 || mine.inputs != peer.inputs || mine.bank != peer.bank) {
        step1_tp8_fault("early target input mismatch or STOP"); return;
    }
    if (!mine.count || !peer.count) {
        b->early_missed++;
        fprintf(stderr, "server: early miss tray=%d step=%llu epoch=%llu bank=%u local=%s rank=%d peer_missed=%d\n",
                (int)T.tray, (unsigned long long)b->steps_run + 1, (unsigned long long)e, mine.bank,
                late >= 0 ? "ticket_timeout" : late == PREVIEW_PENDING ? "preview_pending" :
                late == PREVIEW_TIMEOUT ? "preview_timeout" : mine.count ? "ready" : "injected",
                late >= 0 ? late : -1, !peer.count);
        return;
    }
    const size_t bytes = (size_t)mine.count * sizeof(int32_t);
    if (mine.count != peer.count || memcmp(mine.tok, peer.tok, bytes)) {
        step1_tp8_fault("early target tokens differ between trays"); return;
    }
    memcpy(b->early_tok, mine.tok, bytes);
    b->early_n = (uint32_t)mine.count;
    if (!b->early_tokens) return;
    if (b->early_tokens(b->early_ctx, b->early_tok, b->early_n)) {
        b->early_n = 0;
        step1_tp8_fault("early token delivery failed"); return;
    }
    if (sc) sc->delivered = now_ns();
    b->early_steps++;
}

static uint64_t mix(uint64_t h, const void *p, size_t n);

/* ---- one step */
int step1_tp8_before(int full) {
    if (faulted(NULL)) return -1;
    /* Freeze the inputs before after_kick can upload another bank. A
     * preparation belongs to the step consuming it, and only on a hit. */
    T.h_step = T.h_in;
    T.h_in = 0;
    if (T.prep_hits != T.b->overlap_hits) {
        T.prep_hits = T.b->overlap_hits;
        T.h_step = mix(T.h_step, &T.h_prep, sizeof T.h_prep);
    }
    T.h_prep = 0;
    sc = NULL;
    if (trace && logged < sizeof log_steps / sizeof log_steps[0]) {
        full = 1;
        sc = &log_steps[logged++];
        sc->index = T.b->steps_run;
        sc->epoch = T.b->step_epoch;
        sc->bank = T.b->cur_bank;
        sc->hits = T.b->overlap_hits;
        sc->wt = 1 + step1_tp8_more_wt();
    }
    T.n_seg = full ? N_FULL : N_SHORT; T.seg_ok = 0;
    /* The bridge can alternate banks. Refresh only the banked part of
     * the full status descriptor, after the previous queue drain. */
    if (full) for (int r = 0; r < 4; ++r) {
        const Step1BankVAs *k = &T.b->rank[r].bank[T.b->cur_bank];
        if (T.seg[r][G_EXIT].src != k->tcom_va + STEP1_BR_TCOM_EXIT_OFF) {
            T.seg[r][G_CNT].src = k->cnt_va + 43 * 512;
            T.seg[r][G_EXIT].src = k->tcom_va + STEP1_BR_TCOM_EXIT_OFF;
            memcpy(T.dev[r] + D_SEG + G_CNT * sizeof(Dsv41Seg), &T.seg[r][G_CNT], 2 * sizeof(Dsv41Seg));
        }
    }
    ++T.ticket;
    for (int r = 0; r < 4; ++r) if (queue_copy(r, 0, (uint32_t)T.n_seg, T.ticket)) { step1_tp8_fault("packet of the status copy"); return -1; }
    watch(T.step_s, "a decode step");
    if (sc) sc->start = now_ns();
    return 0;
}
int step1_tp8_ring(void *c) {
    if (sc) sc->kick = now_ns();
    (void)c;
    const uint64_t e = T.b->step_epoch, key = e << 8 | T.g->enqueue_state[0];
    if (T.tray) {
        int bad = step1_link_send(LK_LAUNCHED, key, NULL, 0) || faulted(NULL);
        if (sc) sc->gate = now_ns();  /* tray 1: ACK queued, not tray 0's gate */
        return bad ? -1 : 0;
    }
    if (T.rings++ < T.ack_steps) {
        uint64_t k;
        while ((k = __atomic_load_n(&T.launched, __ATOMIC_ACQUIRE)) >> 8 != e) { if (faulted(NULL)) return -1; _mm_pause(); }   /* the watchdog ends it */
        if (k != key) { step1_tp8_fault("the trays launched different batches (target alone, or target and draft)"); return -1; }
        T.acked++;
    }
    if (faulted(NULL)) return -1;
    __atomic_store_n((uint64_t *)(void *)((uint8_t *)T.outh[0] + C1_OUTH_GATE_ARM_OFF), c1_gate_word((uint32_t)e), __ATOMIC_RELEASE);
    _mm_sfence();
    if (sc) sc->gate = now_ns();
    return 0;
}
int step1_tp8_get(int r, void *dst, uint64_t va, size_t n) {
    for (int i = 0; i < N_FULL; ++i) if (va >= T.seg[r][i].src && va + n <= T.seg[r][i].src + seg_n[i]) {
        if (!T.seg_ok || i >= T.n_seg) return -1;
        memcpy(dst, T.host[r] + seg_at[i] + (va - T.seg[r][i].src), n);
        return 0;
    }
    return va + n > T.recv[r] && va < T.recv[r] + C1_RECV_BYTES ? -1 : 1;
}
int step1_tp8_synced(int rc) {
    if (sc) sc->sync = now_ns();
    watch(LOOP_S, "the main loop");
    if (rc) {   /* a launch that was refused has not reached the device: only a failed wait leaves the queues in doubt */
        if (T.g->wait_failed) T.sync_bad = 1;
        step1_tp8_fault(T.g->wait_failed ? "the wait for a decode step failed or timed out" : "a decode step was refused or failed a check");
        return -1;
    }
    if (copies_done(T.ticket)) { step1_tp8_fault("the status copy left no ticket"); return -1; }
    T.seg_ok = 1;
    char w[200] = "";
    for (int r = 0; r < 4; ++r) {
        const uint32_t stop = *(uint32_t *)(void *)(T.host[r] + seg_at[G_STOP]), host = *(volatile uint32_t *)(void *)((uint8_t *)T.outh[r] + C1_OUTH_HOST_STOP_OFF);
        if (stop) snprintf(w, sizeof w, "local rank %d stopped inside the step (STOP word %08x)", r, stop);
        else if (host && !faulted(NULL)) snprintf(w, sizeof w, "local rank %d: host STOP without its local copy", r);
        if (w[0]) break;
    }
    if (w[0]) { step1_tp8_fault(w); return -1; }
    if (faulted(NULL)) return -1;
    if (T.n_seg != N_FULL) return 0;
    for (int r = 0; r < 4 && !w[0]; ++r) {
        const uint32_t *e1 = (const uint32_t *)(void *)(T.host[r] + seg_at[G_EX1]);
        const int32_t *c = (const int32_t *)(void *)(T.host[r] + seg_at[G_CNT]);
        int n = 0, mk = 0;
        for (int i = 0; i < C1_GROUPS; ++i) n += e1[i] != 0 && e1[i] != T.ex1[r][i];   /* a clock value: another one in every step */
        memcpy(T.ex1[r], e1, sizeof T.ex1[r]);
        while (mk < 5 && c[192 / 4 + 4 * mk] == C1_GROUPS) ++mk;
        if (n != C1_EX1_STAMPS) snprintf(w, sizeof w, "local rank %d: %d first-exchange stamps, want %d", r, n, C1_EX1_STAMPS);
        else if (c[416 / 4] != 1 || mk != 5) snprintf(w, sizeof w, "local rank %d: the draft did not end (counter %d, %d of 5 stages)", r, c[416 / 4], mk);
        else if (memcmp(T.host[r] + seg_at[G_MIDS], T.host[0] + seg_at[G_MIDS], 20)) snprintf(w, sizeof w, "local ranks 0 and %d have different draft tokens", r);
    }
    if (w[0]) { step1_tp8_fault(w); return -1; }
    return 0;
}
static uint64_t mix(uint64_t h, const void *p, size_t n) {
    const uint8_t *b = p;
    h ^= n * 0x9e3779b97f4a7c15ull;
    while (n) {
        const size_t k = n < 8 ? n : 8;
        uint64_t v = 0;
        memcpy(&v, b, k);
        h = (h ^ v) * 0xff51afd7ed558ccdull; h ^= h >> 32;
        b += k; n -= k;
    }
    return h;
}
void step1_tp8_hash_in(const void *p, size_t n) { T.h_in = mix(T.h_in, p, n); }
void step1_tp8_hash_out(const void *p, size_t n) {
    const uint32_t e = T.b->step_epoch;
    Sum s = {e, mix(T.h_step, &e, 4), mix(0, p, n)};
    T.h_prep = T.h_in;
    T.h_in = 0;
#ifdef SV_DRY
    const char *lie = getenv("DSV41_DRY_TP8_LIE");
    s.out ^= lie && T.b->steps_run + 1 == strtoull(lie, NULL, 10);
    if (T.tray && getenv("DSV41_DRY_TP8_PREP_SKEW")) T.h_prep ^= 1;
    const char *drop = getenv("DSV41_DRY_TP8_DROP_HASH");
    if (!drop || T.b->steps_run + 1 != strtoull(drop, NULL, 10))
#endif
    {
        if (step1_link_send(LK_HASH, e, &s, sizeof s)) { fault("cannot send a step hash", 1); return; }
    }
    pthread_mutex_lock(&T.m);
    T.mine[e / 2 % RING] = s;
    compare(e / 2 % RING);
    pthread_mutex_unlock(&T.m);
    trace_end();
    if (trace == 3) {
        const unsigned ms = trace_pause_ms(T.b->steps_run + 1);
        if (ms) {
            const struct timespec delay = {0, (long)ms * 1000000L};
            (void)nanosleep(&delay, NULL);
        }
    }
}

/* results of an engine step (prefill, seed): tray 1 continues with those of tray 0. They are in host memory (--readback 1) */
static int shared_wait(void *c, Dsv41Engine *e, Dsv41EngineText *x) {
    (void)c;
    watch(LOOP_S, "an engine step");
    /* Engine q0 readback is already submitted. The existing wait appends
     * its barrier, kicks and drains q0 and q1, even on a partial enqueue. */
    const uint32_t prompt = primer_mode ? primer_prompt(T.s, &x->t) : 0;
    struct PrimerEvent *p = NULL;
    int bad_packet = 0;
    if (prompt) {
        const size_t i = primer_count++;
        if (i < sizeof primer_events/sizeof *primer_events) {
            p = primer_events+i;
            p->step = T.b->steps_run;
            p->prompt = prompt;
            p->start = now_ns();
        }
        bad_packet = primer_packets(T.g);
        if (p) p->queued = now_ns();
    }
    const int rc = T.wait ? T.wait(T.wait_ctx, e, x) : 0;
    if (p) p->done = now_ns();
    if (!rc && bad_packet) { step1_tp8_fault("primer enqueue"); return -1; }
    const uint64_t key = ++T.engine_steps;
    if (rc) { T.sync_bad = 1; step1_tp8_fault("an engine step failed, or its wait timed out"); return rc; }
    const Dsv41TextBatch *t = &x->t;
    static const int buf[4] = {B_TOP_IDS, B_DKEEP, B_DNEXT, B_DCONF};
    const uint32_t v = t->seed ? 0 : t->verifies;
    size_t n[4] = {t->no_logits ? 0 : 4ull * t->rows, 4ull * v, 24ull * v, 20ull * v}, all = 0;
    for (int i = 0; i < 4; ++i) { if (n[i] > e->arena.size[buf[i]]) n[i] = e->arena.size[buf[i]]; all += n[i]; }
#ifdef SV_DRY
    if (T.tray && getenv("DSV41_DRY_TP8_SKEW") && n[0]) for (int r = 0; r < 4; ++r) ((uint32_t *)(uintptr_t)dsv41_engine_result(e, r, B_TOP_IDS))[x->seed_head ? 0 : t->rows - 1] ^= 1;
#endif
    /* LK_RESULT normally travels only 0 -> 1. On a prompt end also send
     * the run-end IDs 1 -> 0, before either side waits. The same engine
     * key covers compact seed heads and mixed batches (verifies first).
     * Mid-prefill chunks without logits never need a reverse message. */
    const uint32_t kr = t->keep_runs ? t->keep_runs : t->batch;
    const uint32_t count = T.check_first && !t->no_logits && kr > v ? kr - v : 0;
    uint32_t mine[DSV41_MAX_RUNS], peer[DSV41_MAX_RUNS];
    const size_t bytes = sizeof mine[0] * count;
    if (count) {
        const uint32_t *ids = dsv41_engine_result(e, 0, B_TOP_IDS);
        if (kr > DSV41_MAX_RUNS || !ids) { step1_tp8_fault("bad first token batch"); return -1; }
        for (uint32_t j = v; j < kr; ++j) {
            const uint32_t w = x->seed_head ? j : t->wire.runs[j].first + t->wire.runs[j].width - 1;
            if (w >= n[0] / sizeof *ids) { step1_tp8_fault("bad first token row"); return -1; }
            mine[j - v] = ids[w];
        }
        if (T.tray && step1_link_send(LK_RESULT, key, mine, bytes)) {
            step1_tp8_fault("cannot send first tokens to tray 0"); return -1;
        }
    }
    uint8_t *b = malloc(all + 1), *q = b;
    if (!b) return -1;
    if (!T.tray) {
        for (int i = 0; i < 4; q += n[i++]) if (n[i]) memcpy(q, dsv41_engine_result(e, 0, buf[i]), n[i]);
        const int bad = step1_link_send(LK_RESULT, key, b, all);
        free(b);
        if (bad) step1_tp8_fault("cannot send to the other tray");
        if (!bad && count) {
            const uint64_t start = now_ns();
            if (step1_link_take(LK_RESULT, key, peer, bytes, LOOP_S) != (long)bytes) {
                step1_tp8_fault("no first tokens from tray 1"); return -1;
            }
            T.first_wait_ns += now_ns() - start;
            /* The two prefill reductions can round differently. Tray 0
             * remains authoritative and tray 1 installs its result below. */
            for (uint32_t j = 0; j < count; ++j) T.first_diff += mine[j] != peer[j];
            T.first_checks += count;
        }
        return bad;
    }
    if (step1_link_take(LK_RESULT, key, b, all, LOOP_S) != (long)all) { free(b); step1_tp8_fault("no result of an engine step from tray 0"); return -1; }
    int diff = 0;
    for (int i = 0; i < 4; q += n[i++]) {
        if (!n[i]) continue;
        const uint32_t *own = dsv41_engine_result(e, 0, buf[i]), *his = (const uint32_t *)(void *)q;
        if (i == 0 && t->seed) {                 /* a seed step uses one row of each run; the others may hold anything */
            for (uint32_t j = 0; j < kr; ++j) { const uint32_t w = x->seed_head ? j : t->wire.runs[j].first + t->wire.runs[j].width - 1; diff |= own[w] != his[w]; }
        } else if (i < 3) diff |= memcmp(own, his, n[i]) != 0;
        for (int r = 0; r < 4; ++r) memcpy((void *)(uintptr_t)dsv41_engine_result(e, r, buf[i]), q, n[i]);
    }
    if (diff && T.engine_diff++ < 8) fprintf(stderr, "server: tray 1: engine step %llu gave another token than on tray 0: taking that of tray 0\n", ULL(key));
    free(b);
    return 0;
}

int step1_tp8_ready(char *err, size_t cap) {
    const char *w = "it did not get so far";
    T.wait = T.s->wait; T.wait_ctx = T.s->wait_ctx;
    T.s->wait = shared_wait; T.s->wait_ctx = NULL;
    if (links_test(err, cap)) return -1;
    if (step1_link_barrier(B_READY, NULL, NULL, 0, T.peer_s)) { faulted(&w); return fail(err, cap, "the other tray is not ready: %s", w); }
    fprintf(stderr, "server: tray %d: both trays are ready\n", T.tray);
    return 0;
}

/* ---- iterations */
static void event(uint32_t kind, const void *h, size_t nh, const void *p, size_t n) {
    const size_t want = T.n_ev + 8 + nh + n;
    if (want > T.cap_ev) { T.cap_ev = 2 * want; T.ev = realloc(T.ev, T.cap_ev); if (!T.ev) abort(); }
    const uint32_t k[2] = {kind, (uint32_t)(nh + n)};
    memcpy(T.ev + T.n_ev, k, 8);
    if (nh) memcpy(T.ev + T.n_ev + 8, h, nh);
    if (n) memcpy(T.ev + T.n_ev + 8 + nh, p, n);
    T.n_ev = want;
}
typedef struct { uint64_t id; uint32_t n, max_new, flags, again; int32_t slot, pad; } Submit;
static void keep_ids(const void *ids, uint32_t n) {
    free(T.last_ids);
    if (!(T.last_ids = malloc(4ull * n + 4))) abort();
    memcpy(T.last_ids, ids, 4ull * n); T.n_last = n;
}

int step1_tp8_window(void) {
    ++T.it;
    watch(LOOP_S, "the main loop");
    const int w = T.it > T.granted || faulted(NULL);
    T.windows += (uint64_t)w;
    return w;
}
int step1_tp8_submit(Dsv41Serve *s, uint64_t id, const uint32_t *ids, uint32_t n, uint32_t max_new, uint32_t flags) {
    const int slot = dsv41_serve_submit_ex(s, id, ids, n, max_new, flags);
    /* a queued request is submitted again in every iteration: its prompt travels once */
    const Submit h = {id, n, max_new, flags, T.last_ids && n == T.n_last && !memcmp(T.last_ids, ids, 4ull * n), slot, 0};
    event(EV_SUBMIT, &h, sizeof h, ids, h.again ? 0 : 4ull * n);
    if (!h.again) keep_ids(ids, n);
    return slot;
}
static void hang_up(Dsv41Serve *s, uint64_t id) {   /* ends the request with its next token; by id, it may be gone */
    for (uint32_t sl = 0; sl < s->max_reqs; ++sl) if (s->tok[sl] && s->reqs[sl].req_id == id) { s->max_new[sl] = s->emitted[sl] + 1; break; }
}
int step1_tp8_hang_up(uint64_t id) {
    if (T.n_gone_ids == T.cap_gone_ids) { T.cap_gone_ids = 2 * T.cap_gone_ids + 16; T.gone_ids = realloc(T.gone_ids, T.cap_gone_ids * 8); if (!T.gone_ids) abort(); }
    T.gone_ids[T.n_gone_ids++] = id;
    return 0;
}
void step1_tp8_want_stop(void) {
    if (!T.tray) { __atomic_store_n(&T.want_stop, 1, __ATOMIC_RELEASE); return; }
    if (!T.asked) { T.asked = 1; step1_link_send(LK_ASK_STOP, 0, NULL, 0); }
}
int step1_tp8_go(int window, int pending, const char **why) {
    if (faulted(why)) return -1;
    const int stop = __atomic_load_n(&T.want_stop, __ATOMIC_ACQUIRE);
    if (window) {
        for (size_t i = 0; i < T.n_gone_ids; ++i) { hang_up(T.s, T.gone_ids[i]); event(EV_HANG_UP, &T.gone_ids[i], 8, NULL, 0); }
        T.n_gone_ids = 0;
        if (stop) event(EV_STOP, NULL, 0, NULL, 0);
        const int bad = step1_link_send(LK_ITER, T.it, T.ev, T.n_ev);
        T.n_ev = 0;
        T.granted = T.it;
        if (bad) { step1_tp8_fault("cannot send to the other tray"); faulted(why); return -1; }
        if (stop) return 1;
    }
    const uint32_t *sc = (const uint32_t *)T.s->sched;   /* Scheduler.n_active, n_waiting */
    if ((sc[16] || sc[17]) && !pending && !stop && !T.n_gone_ids) {
        T.granted = T.it + 1;
        step1_link_send(LK_GRANT, T.granted, NULL, 0);
    }
    return 0;
}

static int repeat(Dsv41Serve *s, const Iter *x) {   /* -1: the schedulers differ, 1: stop */
    size_t o = 0;
    int stop = 0;
    while (o + 8 <= x->n) {
        uint32_t k[2];
        memcpy(k, x->p + o, 8);
        const uint8_t *p = x->p + o + 8;
        if (k[1] > x->n - o - 8) return -1;
        if (k[0] == EV_SUBMIT) {
            Submit h;
            if (k[1] < sizeof h) return -1;
            memcpy(&h, p, sizeof h);
            if (h.again ? !T.last_ids || h.n != T.n_last : k[1] != sizeof h + 4ull * h.n) return -1;
            if (!h.again) keep_ids(p + sizeof h, h.n);
            const int slot = dsv41_serve_submit_ex(s, h.id, T.last_ids, h.n, h.max_new, h.flags);
            if (slot != h.slot) { fprintf(stderr, "server: tray 1: request %llu got slot %d, on tray 0 %d\n", ULL(h.id), slot, h.slot); return -1; }
        } else if (k[0] == EV_HANG_UP && k[1] == 8) {
            uint64_t id;
            memcpy(&id, p, 8);
            hang_up(s, id);
        } else if (k[0] == EV_STOP) stop = 1;
        else return -1;
        o += 8 + k[1];
    }
    return o == x->n ? stop : -1;
}
int step1_tp8_follow(Dsv41Serve *s, const char **why) {
    ++T.it;
    if (__atomic_load_n(&T.granted, __ATOMIC_ACQUIRE) < T.it) {
        const uint64_t t0 = now_ns();
        const uint32_t *sc = (const uint32_t *)s->sched;
        const int busy = sc[16] || sc[17];
        watch(LOOP_S, "waiting for tray 0's main loop");   /* tray 0 goes round again and again (its poll has a short limit), or its own watchdog speaks */
        while (__atomic_load_n(&T.granted, __ATOMIC_ACQUIRE) < T.it) {
            if (faulted(why)) return -1;
            if (now_ns() - t0 < (busy ? 5000000u : 50000u)) { for (int i = 0; i < 16; ++i) _mm_pause(); } else usleep(50);
        }
        if (busy) { T.waited++; T.wait_ns += now_ns() - t0; }
    }
    watch(LOOP_S, "the main loop");
    if (faulted(why)) return -1;
    Iter *x = NULL;
    pthread_mutex_lock(&T.m);
    if (T.first && T.first->k <= T.it) { x = T.first; T.first = x->next; if (!T.first) T.last = &T.first; }
    pthread_mutex_unlock(&T.m);
    if (x) {
        T.windows++;
        const int k = x->k == T.it ? repeat(s, x) : -1;
        free(x);
        if (k < 0) { step1_tp8_fault("the two schedulers are not in the same state"); faulted(why); return -1; }
        if (k) return 1;
    }
    return dsv41_serve_iteration(s, why) < 0 ? -1 : 0;
}

/* ---- the end */
/* The link processes messages in order. The first barrier follows the peer's last hash.
 * Keep faults live until both trays have confirmed their comparison counts. Never hold
 * T.m while waiting for the link thread, which also takes it in compare(). */
static void finish_hashes(void) {
    const uint64_t steps = T.b->steps_run;
    uint64_t peer = 0;
    watch(LOOP_S, "the final step hash checks");
    if (step1_link_barrier(B_DRAIN_HASH, &steps, &peer, sizeof steps, 5.0) || faulted(NULL)) {
        fault("cannot drain the final step hashes", 1);
        return;
    }
    pthread_mutex_lock(&T.m);
    const uint64_t checked = T.compared;
    pthread_mutex_unlock(&T.m);
    if (peer != steps || checked != steps) {
        char msg[192];
        snprintf(msg, sizeof msg, "incomplete step hashes: compared %llu, local steps %llu, peer steps %llu",
                 ULL(checked), ULL(steps), ULL(peer));
        fault(msg, 1);
        return;
    }
    if (step1_link_barrier(B_CHECK_HASH, &checked, &peer, sizeof checked, 5.0) || peer != steps)
        fault("the other tray did not confirm all step hashes", 1);
}

int step1_tp8_finish(int rc) {
    if (!T.opened || T.finished) return rc;
    if (rc) fault("this tray ended with an error", 1);
    if (!rc && !T.load_only && T.b && !faulted(NULL)) finish_hashes();
    T.finished = 1;
    pthread_mutex_lock(&T.m);
    const uint64_t checked = T.compared;
    __atomic_store_n(&T.finishing, 1, __ATOMIC_SEQ_CST);
    pthread_mutex_unlock(&T.m);
    if (T.dog) pthread_join(T.dog, NULL);
    if (T.fault) rc = 1;
    const int link = step1_link_ending() == 0;
    if (T.it) {
        uint64_t mo, bo, mi, bi;
        step1_link_stats(&mo, &bo, &mi, &bi);
        if (T.check_first && !T.tray)
            fprintf(stderr, "server: %llu first tokens compared, %llu first tokens different, %.3f ms total wait before the first token\n",
                    ULL(T.first_checks), ULL(T.first_diff), (double)T.first_wait_ns / 1e6);
        fprintf(stderr, "server: tray %d: %llu iterations, %llu with a look at the sockets; %llu launches waited for tray 1; %llu step hashes compared, %s; %llu engine steps, %llu gave another token than on tray 0\n",
                T.tray, ULL(T.it), ULL(T.windows), ULL(T.acked), ULL(checked), T.fault ? "see the fault" : "all equal", ULL(T.engine_steps), ULL(T.engine_diff));
        fprintf(stderr, "server: tray %d: link: %llu messages out (%.1f KB), %llu in (%.1f KB)", T.tray, ULL(mo), (double)bo / 1e3, ULL(mi), (double)bi / 1e3);
        if (T.tray) fprintf(stderr, "; %llu busy iterations waited for tray 0, %.1f us each", ULL(T.waited), T.waited ? (double)T.wait_ns / 1e3 / (double)T.waited : 0.0);
        fputc('\n', stderr);
    }
    /* our imports: no launch of ours may use them any more. A wait that failed may have left one */
    const int dropped = !T.sync_bad && step1_fabric_drop_imports() == 0 && step1_fabric_imports() == 0;
    step1_link_send(LK_GONE, dropped ? 1 : 2, NULL, 0);
    if (!dropped) fprintf(stderr, "server: tray %d: %d IMPORTS STAY MAPPED: %s\n", T.tray, step1_fabric_imports(), T.sync_bad ? "a wait for the device failed, a launch may still use them" : "the driver refused");
    /* our shared memory: only when the other tray has dropped its imports */
    const int peer_gone = (!T.told && dropped) || hold(dropped) == 0;
    const int freed = dropped && step1_fabric_free_owned() == 0 && step1_fabric_owned() == 0;
    step1_link_close();
    primer_print(T.tray);
    trace_print();
    if (dropped && peer_gone && freed) fprintf(stderr, "server: tray %d: shared memory taken apart in order\n", T.tray);
    else {
        fprintf(stderr, "server: tray %d: NOT TAKEN APART IN ORDER (link %s at the end; imports left here: %d, own shared buffers left here: %d; the other tray's imports: %s). "
                "Do not start again. Reboot both trays together\n", T.tray, link ? "up" : "lost", step1_fabric_imports(), step1_fabric_owned(), !T.told || T.gone == 1 ? "gone" : "UNKNOWN, released by hand");
        rc = STEP1_TP8_UNCLEAN;
    }
    return rc;
}
