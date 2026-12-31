/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* Native 2-tray 8-GPU TP8 harness for the one-launch step (gfx1250, 2 trays x 4 GPUs).
 * Tray 0 owns global ranks 0..3 (local GPUs 0..3); Tray 1 owns global ranks 4..7 (local GPUs 0..3).
 * The receive buffers (recv0..recv7) use UALink HIP fabric memory (hipMemAllocationTypeUncached
 * + hipMemHandleTypeFabric). Each remote rank handle is imported once per local importing GPU with
 * 1 access descriptor (hipMemSetAccess(..., &ad[g], 1)), giving each local GPU its own 8-rank VA
 * table recv_va[g][0..7] wired into both args.recv[0..3] and ATAB[recv0..recv7].
 *
 * Ordered release on ALL exit paths (normal, local error, peer error, signal/timeout, c1_die hook):
 *   notify peer over TCP -> stop launches -> wait for local GPUs ->
 *   importers unmap + free VA + release -> TCP barrier ->
 *   owners unmap + free VA + release -> TCP barrier -> normal return (never _exit with live imports).
 *
 * Plan file line formats:
 *   LABEL NL SCRATCH MODE PREFIX
 *   + LABEL ND SCRATCH MODE PREFIX   (optional draft launched right after its target)
 * where PREFIX resolves to PREFIX_r0.hsaco .. PREFIX_r7.hsaco.
 */
#include "c1_tab.h"
#include "c1_stamp_fmt.h"
#include <hip/hip_runtime_api.h>
#include <arpa/inet.h>
#include <errno.h>
#include <math.h>
#include <netinet/tcp.h>
#include <setjmp.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

enum {
    MAXOBJ = 64, MAXRUN = 4096, NGPU_LOCAL = 4, NRANK = 8,
    META_CNT = 416 / 4, MARKOV_CNT = 192 / 4, PLOG_ROUTE = 26624,
    LITE_OFF = C1_LITE_OFF, EX1_OFF = C1_EX1_STAMP_OFF, EXIT_OFF = 32 * 8,
    NOWN_EX1 = 160,
    VR_TP8 = 16160
};
#define SLOW 0.150   /* s: first-launch retry threshold */
#define TP8_MAGIC 0x54503833u /* TP83: gated start + draft queued behind target */

typedef struct Obj {
    char label[48], prefix[1024], mode[32];
    int nl, nd, ps, isdraft, cut;
    unsigned scratch;
    Step1Kernel k[NGPU_LOCAL];
    int runs, timed, retried, changed;
    double t[MAXRUN], w[MAXRUN], d[MAXRUN], sk[MAXRUN];
    uint64_t sum[NRANK];
    struct Obj *draft;
} Obj;

static Obj obj[MAXOBJ], dobj[MAXOBJ];
static int nobj;
static int g_tray = -1;
static volatile sig_atomic_t g_stop_sig = 0;
static sigjmp_buf g_err_jmp;
static volatile sig_atomic_t g_err_jmp_active = 0;

static void on_stop_signal(int sig) {
    /* Defer termination until the fabric imports have been released. */
    g_stop_sig = sig;
}

static void on_c1_die(void) {
    if (g_err_jmp_active) {
        g_err_jmp_active = 0;
        siglongjmp(g_err_jmp, 1);
    }
}

static void install_signal_handlers(void) {
    struct sigaction sa;
    memset(&sa, 0, sizeof sa);
    sa.sa_handler = on_stop_signal;
    sigemptyset(&sa.sa_mask);
    /* Explicitly NO SA_RESTART so blocking TCP calls return EINTR immediately. */
    sa.sa_flags = 0;
    (void)sigaction(SIGALRM, &sa, NULL);
    (void)sigaction(SIGINT, &sa, NULL);
    (void)sigaction(SIGTERM, &sa, NULL);
}

static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec + 1e-9 * (double)t.tv_nsec;
}

static void log_hip(const char *phase, int tray, int gpu, int peer, const char *op, int rc, const char *detail) {
    if (detail && detail[0])
        fprintf(stderr, "[tray%d gpu%d peer%d] %s %s rc=%d (%s)\n", tray, gpu, peer, phase, op, rc, detail);
    else if (rc >= 0)
        fprintf(stderr, "[tray%d gpu%d peer%d] %s %s rc=%d\n", tray, gpu, peer, phase, op, rc);
    else
        fprintf(stderr, "[tray%d gpu%d peer%d] %s %s\n", tray, gpu, peer, phase, op);
    fflush(stderr);
}

static uint64_t mix(uint64_t h, const void *p, size_t n) {
    const uint8_t *b = (const uint8_t *)p;
    uint64_t w;
    for (; n >= 8; n -= 8, b += 8) {
        memcpy(&w, b, 8);
        h = (h ^ w) * 0x9E3779B97F4A7C15ull;
        h ^= h >> 29;
    }
    while (n--) h = (h ^ *b++) * 1099511628211ull;
    return h;
}

/* ---- Non-fatal TCP helpers (return 0 on success, -1 on error/stop; never exit) ---- */
static int tcp_send_try(int fd, const void *buf, size_t len, int ignore_stop) {
    if (fd < 0) return -1;
    const uint8_t *p = (const uint8_t *)buf;
    size_t sent = 0;
    while (sent < len) {
        if (!ignore_stop && g_stop_sig) return -1;
        ssize_t n = send(fd, p + sent, len - sent, MSG_NOSIGNAL);
        if (n < 0 && errno == EINTR) {
            if (!ignore_stop && g_stop_sig) return -1;
            continue;
        }
        if (n <= 0) return -1;
        sent += (size_t)n;
    }
    return 0;
}

static int tcp_recv_try(int fd, void *buf, size_t len, int ignore_stop) {
    if (fd < 0) return -1;
    uint8_t *p = (uint8_t *)buf;
    size_t got = 0;
    while (got < len) {
        if (!ignore_stop && g_stop_sig) return -1;
        ssize_t n = recv(fd, p + got, len - got, 0);
        if (n < 0 && errno == EINTR) {
            if (!ignore_stop && g_stop_sig) return -1;
            continue;
        }
        if (n <= 0) return -1;
        got += (size_t)n;
    }
    return 0;
}

static int tcp_exchange_try(int fd, const void *tx, void *rx, size_t len, int ignore_stop) {
    if (g_tray == 0) {
        if (tcp_send_try(fd, tx, len, ignore_stop) != 0) return -1;
        if (tcp_recv_try(fd, rx, len, ignore_stop) != 0) return -1;
    } else {
        if (tcp_recv_try(fd, rx, len, ignore_stop) != 0) return -1;
        if (tcp_send_try(fd, tx, len, ignore_stop) != 0) return -1;
    }
    return 0;
}

static int tcp_barrier_try(int fd, uint32_t seq, int ignore_stop) {
    uint32_t tx = 0xB8000000u ^ (seq * 2u) ^ (uint32_t)(g_tray & 1);
    uint32_t rx = 0;
    if (tcp_exchange_try(fd, &tx, &rx, sizeof tx, ignore_stop) != 0) return -1;
    if (rx != (tx ^ 1u)) {
        fprintf(stderr, "C1_FAIL tray%d TCP barrier mismatch at seq=0x%x (got 0x%08x want 0x%08x)\n",
                g_tray, seq, rx, tx ^ 1u);
        fflush(stderr);
        return -1;
    }
    return 0;
}

static int tcp_connect_pair(int tray, const char *ip_a, const char *ip_b, int port) {
    struct sockaddr_in sa[2];
    memset(sa, 0, sizeof sa);
    if (port < 1024 || port > 65535) {
        fprintf(stderr, "C1_FAIL bad port %d\n", port);
        return -1;
    }
    const char *ips[2] = {ip_a, ip_b};
    for (int i = 0; i < 2; i++) {
        sa[i].sin_family = AF_INET;
        sa[i].sin_port = htons(i == 0 ? (uint16_t)port : 0);
        if (inet_pton(AF_INET, ips[i], &sa[i].sin_addr) != 1 || !sa[i].sin_addr.s_addr) {
            fprintf(stderr, "C1_FAIL bad IPv4 address %s\n", ips[i]);
            return -1;
        }
    }
    int one = 1, fd = -1;
    if (tray == 0) {
        int lfd = socket(AF_INET, SOCK_STREAM, 0);
        if (lfd < 0) { fprintf(stderr, "C1_FAIL socket: %s\n", strerror(errno)); return -1; }
        if (setsockopt(lfd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one)) {
            fprintf(stderr, "C1_FAIL SO_REUSEADDR: %s\n", strerror(errno)); close(lfd); return -1;
        }
        struct timeval tv = {.tv_sec = 45, .tv_usec = 0};
        (void)setsockopt(lfd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
        if (bind(lfd, (struct sockaddr *)&sa[0], sizeof sa[0])) {
            fprintf(stderr, "C1_FAIL bind %s:%d: %s\n", ip_a, port, strerror(errno)); close(lfd); return -1;
        }
        if (listen(lfd, 1)) { fprintf(stderr, "C1_FAIL listen: %s\n", strerror(errno)); close(lfd); return -1; }
        struct sockaddr_in peer;
        socklen_t plen = sizeof peer;
        fd = accept(lfd, (struct sockaddr *)&peer, &plen);
        close(lfd);
        if (fd < 0) { fprintf(stderr, "C1_FAIL accept timeout/error: %s\n", strerror(errno)); return -1; }
        if (peer.sin_addr.s_addr != sa[1].sin_addr.s_addr) {
            close(fd);
            fprintf(stderr, "C1_FAIL unexpected peer IP (expected %s)\n", ip_b);
            return -1;
        }
    } else {
        for (int tries = 0; tries < 300; tries++) {
            if (g_stop_sig) return -1;
            fd = socket(AF_INET, SOCK_STREAM, 0);
            if (fd < 0) { fprintf(stderr, "C1_FAIL socket: %s\n", strerror(errno)); return -1; }
            if (setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one)) {
                fprintf(stderr, "C1_FAIL SO_REUSEADDR: %s\n", strerror(errno)); close(fd); return -1;
            }
            if (bind(fd, (struct sockaddr *)&sa[1], sizeof sa[1])) {
                fprintf(stderr, "C1_FAIL bind %s: %s\n", ip_b, strerror(errno)); close(fd); return -1;
            }
            if (connect(fd, (struct sockaddr *)&sa[0], sizeof sa[0]) == 0) break;
            int e = errno;
            close(fd);
            fd = -1;
            if (e != ECONNREFUSED && e != ETIMEDOUT && e != EAGAIN && e != EINTR) {
                fprintf(stderr, "C1_FAIL connect %s:%d: %s\n", ip_a, port, strerror(e));
                return -1;
            }
            usleep(100000);
        }
        if (fd < 0) { fprintf(stderr, "C1_FAIL connect %s:%d timed out after 30 s\n", ip_a, port); return -1; }
    }
    if (setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one)) {
        fprintf(stderr, "C1_FAIL TCP_NODELAY: %s\n", strerror(errno));
        close(fd);
        return -1;
    }
    struct timeval tv = {.tv_sec = 60, .tv_usec = 0};
    (void)setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
    (void)setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);
    return fd;
}

/* ---- Fabric receive buffer management ---- */
_Static_assert(sizeof(hipMemFabricHandle_t) == 64, "hipMemFabricHandle_t must be 64 bytes");

typedef struct {
    int32_t  err;
    uint32_t pad;
    uint64_t alloc_sz[NGPU_LOCAL];
    uint8_t  tok[NGPU_LOCAL][64];
} FabExportBatch;

typedef enum {
    DRY_FAULT_NONE = 0,
    DRY_FAULT_LOCAL_CREATE = 1,
    DRY_FAULT_REM_IMPORT = 2,
    DRY_FAULT_REM_ACCESS = 3,
    DRY_FAULT_MIDRUN_STOP = 4,
    DRY_FAULT_UNMAP_TRANSIENT = 5,
    DRY_FAULT_UNMAP_PERSIST = 6,
    DRY_FAULT_PEER_LOST = 7
} DryFaultMode;

typedef struct {
    int      dry_mock;
    int      tray;
    int      fault_mode;
    int      fault_tray;
    int      fault_gpu;
    int      fault_peer;
    int      fault_fired;
    int      gpus_active;

    /* Owned local handles/VAs (4 per tray) */
    int      has_local_h[NGPU_LOCAL];
    int      has_local_va[NGPU_LOCAL];
    int      has_local_map[NGPU_LOCAL];
    void    *va_local[NGPU_LOCAL];
    size_t   sz_local[NGPU_LOCAL];
    size_t   align_local[NGPU_LOCAL];
    hipMemGenericAllocationHandle_t h_local[NGPU_LOCAL];

    /* Imported remote handles/VAs: 16 per tray (4 local GPUs x 4 remote ranks), 1 descriptor each */
    int      has_rem_h[NGPU_LOCAL][NGPU_LOCAL];
    int      has_rem_va[NGPU_LOCAL][NGPU_LOCAL];
    int      has_rem_map[NGPU_LOCAL][NGPU_LOCAL];
    void    *va_rem[NGPU_LOCAL][NGPU_LOCAL];
    size_t   sz_rem[NGPU_LOCAL][NGPU_LOCAL];
    hipMemGenericAllocationHandle_t h_rem[NGPU_LOCAL][NGPU_LOCAL];

    /* Per-GPU own 8-rank address table (past leading C1_GUARD) */
    uint64_t recv_va[NGPU_LOCAL][NRANK];

    /* Teardown verification counters (used in --dry) */
    int      rem_unmap_cnt, rem_free_cnt, rem_rel_cnt;
    int      loc_unmap_cnt, loc_free_cnt, loc_rel_cnt;
    int      drained_ok, both_drained_ok;
    int      imports_gone_ok, both_imports_gone_ok;
    int      owners_gone_ok, both_owners_gone_ok;
    int      order_violation;
    int      owners_released_started;
} FabState;

/* Thin wrapper around HIP VMM calls so --dry exercises the EXACT SAME ledger and teardown logic. */
static hipError_t vmm_set_device(FabState *fb, int g) {
    if (fb->dry_mock) return hipSuccess;
    return hipSetDevice(g);
}

static hipError_t vmm_device_sync(FabState *fb, int g) {
    (void)g;
    if (fb->dry_mock) return hipSuccess;
    return hipDeviceSynchronize();
}

static hipError_t vmm_get_gran(FabState *fb, size_t *gran, const hipMemAllocationProp *prop) {
    if (fb->dry_mock) {
        *gran = 2u << 20;
        return hipSuccess;
    }
    hipError_t he = hipMemGetAllocationGranularity(gran, prop, hipMemAllocationGranularityRecommended);
    if (he != hipSuccess || *gran == 0) {
        (void)hipGetLastError();
        he = hipMemGetAllocationGranularity(gran, prop, hipMemAllocationGranularityMinimum);
    }
    return he;
}

static hipError_t vmm_create(FabState *fb, int g, hipMemGenericAllocationHandle_t *h, size_t sz, const hipMemAllocationProp *prop) {
    if (fb->dry_mock) {
        if (fb->fault_mode == DRY_FAULT_LOCAL_CREATE && fb->tray == fb->fault_tray && g == fb->fault_gpu)
            return hipErrorOutOfMemory;
        *h = (hipMemGenericAllocationHandle_t)(uintptr_t)(0x1000u + (unsigned)fb->tray * 16u + (unsigned)g);
        return hipSuccess;
    }
    return hipMemCreate(h, sz, prop, 0);
}

static hipError_t vmm_export(FabState *fb, int g, hipMemFabricHandle_t *fh, hipMemGenericAllocationHandle_t h) {
    if (fb->dry_mock) {
        (void)h;
        memset(fh, 0, sizeof *fh);
        uint8_t *b = (uint8_t *)fh;
        b[0] = (uint8_t)(fb->tray * NGPU_LOCAL + g);
        b[1] = 0xFA;
        return hipSuccess;
    }
    return hipMemExportToShareableHandle(fh, h, hipMemHandleTypeFabric, 0);
}

static hipError_t vmm_import(FabState *fb, int g, int peer_idx, hipMemGenericAllocationHandle_t *h, hipMemFabricHandle_t *fh) {
    if (fb->dry_mock) {
        if (fb->fault_mode == DRY_FAULT_REM_IMPORT && fb->tray == fb->fault_tray && g == fb->fault_gpu && peer_idx == fb->fault_peer)
            return hipErrorInvalidValue;
        const uint8_t *b = (const uint8_t *)fh;
        if (b[1] != 0xFA || b[0] != (uint8_t)((1 - fb->tray) * NGPU_LOCAL + peer_idx))
            return hipErrorInvalidHandle;
        *h = (hipMemGenericAllocationHandle_t)(uintptr_t)(0x2000u + (unsigned)fb->tray * 64u + (unsigned)g * 8u + (unsigned)peer_idx);
        return hipSuccess;
    }
    return hipMemImportFromShareableHandle(h, (void *)fh, hipMemHandleTypeFabric);
}

static hipError_t vmm_addr_reserve(FabState *fb, void **va, size_t sz, size_t alignment) {
    if (fb->dry_mock) {
        (void)sz; (void)alignment;
        if (posix_memalign(va, 4096, 16384) != 0) return hipErrorOutOfMemory;
        memset(*va, 0, 16384);
        return hipSuccess;
    }
    return hipMemAddressReserve(va, sz, alignment, NULL, 0);
}

static hipError_t vmm_memset(FabState *fb, void *va, int v, size_t sz) {
    if (fb->dry_mock) { (void)va; (void)v; (void)sz; return hipSuccess; }
    return hipMemset(va, v, sz);
}

static hipError_t vmm_map(FabState *fb, void *va, size_t sz, hipMemGenericAllocationHandle_t h) {
    if (fb->dry_mock) { (void)va; (void)sz; (void)h; return hipSuccess; }
    return hipMemMap(va, sz, 0, h, 0);
}

static hipError_t vmm_set_access(FabState *fb, int is_rem, int g, int peer_idx, void *va, size_t sz, const hipMemAccessDesc *ad, size_t cnt) {
    if (fb->dry_mock) {
        (void)va; (void)sz; (void)ad; (void)cnt;
        if (is_rem && cnt != 1) return hipErrorInvalidValue;
        if (is_rem && fb->fault_mode == DRY_FAULT_REM_ACCESS && fb->tray == fb->fault_tray && g == fb->fault_gpu && peer_idx == fb->fault_peer)
            return hipErrorInvalidValue;
        return hipSuccess;
    }
    return hipMemSetAccess(va, sz, ad, cnt);
}

static hipError_t vmm_unmap(FabState *fb, int is_rem, int g, int peer_idx, void *va, size_t sz) {
    if (fb->dry_mock) {
        (void)va; (void)sz;
        if (is_rem && fb->tray == fb->fault_tray && g == fb->fault_gpu && peer_idx == fb->fault_peer) {
            if (fb->fault_mode == DRY_FAULT_UNMAP_TRANSIENT && !fb->fault_fired) {
                fb->fault_fired = 1;
                return hipErrorUnknown;
            }
            if (fb->fault_mode == DRY_FAULT_UNMAP_PERSIST) {
                fb->fault_fired = 1;
                return hipErrorUnknown;
            }
        }
        return hipSuccess;
    }
    return hipMemUnmap(va, sz);
}

static hipError_t vmm_addr_free(FabState *fb, void *va, size_t sz) {
    if (fb->dry_mock) { (void)sz; free(va); return hipSuccess; }
    return hipMemAddressFree(va, sz);
}

static hipError_t vmm_release(FabState *fb, hipMemGenericAllocationHandle_t h) {
    if (fb->dry_mock) { (void)h; return hipSuccess; }
    return hipMemRelease(h);
}

static const char *vmm_err_str(FabState *fb, hipError_t he) {
    if (fb->dry_mock) return (he == hipSuccess) ? "mockSuccess" : "mockError";
    return hipGetErrorString(he);
}

static int tcp_teardown_resync(int fd, int tray) {
    if (fd < 0) return -1;
    struct timeval tv = {.tv_sec = 10, .tv_usec = 0};
    (void)setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
    (void)setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);

    /* Prefix with 384 bytes of 0xA5 (> max message size 296 B) followed by an exact 8-byte
     * peer-unique sentinel. If the peer was blocked in any tcp_recv_try(<=296 B), the 0xA5
     * prefix immediately unblocks it with a non-zero/invalid status so it enters teardown and
     * scans right up to the end of the 8-byte sentinel, leaving 0 trailing bytes on the wire. */
    const uint64_t tx_tag = 0xD3ADFA88C1543210ULL ^ (uint64_t)(tray & 1);
    const uint64_t want_tag = 0xD3ADFA88C1543210ULL ^ (uint64_t)((1 - tray) & 1);
    uint8_t frame[384 + 8], want_bytes[8];
    memset(frame, 0xA5, 384);
    memcpy(frame + 384, &tx_tag, 8);
    memcpy(want_bytes, &want_tag, 8);

    if (tcp_send_try(fd, frame, sizeof frame, 1) != 0) return -1;

    uint8_t win[8] = {0};
    size_t have = 0;
    for (size_t scanned = 0; scanned < 16384; scanned++) {
        uint8_t b = 0;
        if (tcp_recv_try(fd, &b, 1, 1) != 0) return -1;
        if (have < 8) {
            win[have++] = b;
        } else {
            memmove(win, win + 1, 7);
            win[7] = b;
        }
        if (have == 8 && memcmp(win, want_bytes, 8) == 0) return 0;
    }
    return -1;
}

static int fab_drain_once(FabState *fb) {
    if (!fb->gpus_active) return 1;
    int ok = 1;
    for (int g = 0; g < NGPU_LOCAL; g++) {
        log_hip("BEFORE", fb->tray, g, -1, "hipSetDevice+hipDeviceSynchronize", -1, NULL);
        hipError_t he = vmm_set_device(fb, g);
        if (he == hipSuccess) he = vmm_device_sync(fb, g);
        log_hip("AFTER ", fb->tray, g, -1, "hipSetDevice+hipDeviceSynchronize", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) ok = 0;
    }
    return ok;
}

static int fab_drop_imports_once(FabState *fb) {
    const int tray = fb->tray;
    const int other_base = (1 - tray) * NGPU_LOCAL;
    int ok = 1;
    for (int g = 0; g < NGPU_LOCAL; g++) {
        for (int k = 0; k < NGPU_LOCAL; k++) {
            int peer = other_base + k;
            if (!fb->has_rem_map[g][k] && !fb->has_rem_va[g][k] && !fb->has_rem_h[g][k]) continue;
            if (fb->owners_released_started) fb->order_violation = 1;
            hipError_t he = vmm_set_device(fb, g);
            if (he != hipSuccess) {
                log_hip("AFTER ", tray, g, peer, "hipSetDevice(rem_drop)", (int)he, vmm_err_str(fb, he));
                ok = 0;
                continue;
            }
            if (fb->has_rem_map[g][k]) {
                log_hip("BEFORE", tray, g, peer, "hipMemUnmap(rem)", -1, NULL);
                he = vmm_unmap(fb, 1, g, k, fb->va_rem[g][k], fb->sz_rem[g][k]);
                log_hip("AFTER ", tray, g, peer, "hipMemUnmap(rem)", (int)he, vmm_err_str(fb, he));
                if (he != hipSuccess) { ok = 0; continue; }
                fb->has_rem_map[g][k] = 0;
                fb->rem_unmap_cnt++;
            }
            if (fb->has_rem_va[g][k]) {
                log_hip("BEFORE", tray, g, peer, "hipMemAddressFree(rem)", -1, NULL);
                he = vmm_addr_free(fb, fb->va_rem[g][k], fb->sz_rem[g][k]);
                log_hip("AFTER ", tray, g, peer, "hipMemAddressFree(rem)", (int)he, vmm_err_str(fb, he));
                if (he != hipSuccess) { ok = 0; continue; }
                fb->va_rem[g][k] = NULL;
                fb->has_rem_va[g][k] = 0;
                fb->rem_free_cnt++;
            }
            if (fb->has_rem_h[g][k]) {
                log_hip("BEFORE", tray, g, peer, "hipMemRelease(rem)", -1, NULL);
                he = vmm_release(fb, fb->h_rem[g][k]);
                log_hip("AFTER ", tray, g, peer, "hipMemRelease(rem)", (int)he, vmm_err_str(fb, he));
                if (he != hipSuccess) { ok = 0; continue; }
                fb->has_rem_h[g][k] = 0;
                fb->rem_rel_cnt++;
            }
        }
    }
    return ok;
}

static int fab_drop_owners_once(FabState *fb) {
    const int tray = fb->tray;
    const int local_base = tray * NGPU_LOCAL;
    int ok = 1;
    for (int g = 0; g < NGPU_LOCAL; g++) {
        int self = local_base + g;
        if (!fb->has_local_map[g] && !fb->has_local_va[g] && !fb->has_local_h[g]) continue;
        hipError_t he = vmm_set_device(fb, g);
        if (he != hipSuccess) {
            log_hip("AFTER ", tray, g, self, "hipSetDevice(local_drop)", (int)he, vmm_err_str(fb, he));
            ok = 0;
            continue;
        }
        if (fb->has_local_map[g]) {
            log_hip("BEFORE", tray, g, self, "hipMemUnmap(local)", -1, NULL);
            he = vmm_unmap(fb, 0, g, self, fb->va_local[g], fb->sz_local[g]);
            log_hip("AFTER ", tray, g, self, "hipMemUnmap(local)", (int)he, vmm_err_str(fb, he));
            if (he != hipSuccess) { ok = 0; continue; }
            fb->has_local_map[g] = 0;
            fb->loc_unmap_cnt++;
        }
        if (fb->has_local_va[g]) {
            log_hip("BEFORE", tray, g, self, "hipMemAddressFree(local)", -1, NULL);
            he = vmm_addr_free(fb, fb->va_local[g], fb->sz_local[g]);
            log_hip("AFTER ", tray, g, self, "hipMemAddressFree(local)", (int)he, vmm_err_str(fb, he));
            if (he != hipSuccess) { ok = 0; continue; }
            fb->va_local[g] = NULL;
            fb->has_local_va[g] = 0;
            fb->loc_free_cnt++;
        }
        if (fb->has_local_h[g]) {
            log_hip("BEFORE", tray, g, self, "hipMemRelease(local)", -1, NULL);
            he = vmm_release(fb, fb->h_local[g]);
            log_hip("AFTER ", tray, g, self, "hipMemRelease(local)", (int)he, vmm_err_str(fb, he));
            if (he != hipSuccess) { ok = 0; continue; }
            fb->has_local_h[g] = 0;
            fb->loc_rel_cnt++;
        }
    }
    return ok;
}

static int tcp_phase_vote(int fd, uint32_t seq, int local_ok, int *both_ok) {
    *both_ok = 0;
    if (fd < 0) return -1;
    uint32_t tx[2] = { 0xC8000000u ^ (seq * 2u) ^ (uint32_t)(g_tray & 1), (uint32_t)(local_ok ? 1 : 0) };
    uint32_t rx[2] = { 0, 0 };
    if (tcp_exchange_try(fd, tx, rx, sizeof tx, 1) != 0) return -1;
    if (rx[0] != (tx[0] ^ 1u)) return -1;
    *both_ok = (local_ok && rx[1] == 1u) ? 1 : 0;
    return 0;
}

/* Full ordered release (returns 1 iff both sides confirmed drained, imports gone, and owners gone):
 *   1) Tell peer over TCP and resynchronize stream boundary (even on asymmetric abort)
 *   2) Drain local GPUs (2 passes), exchange Drained vote (0xF001)
 *   3) Drop live imports in two passes, clearing each bit on hipSuccess, exchange ImportsGone vote (0xF002)
 *   4) After both votes pass, release owned handles in two passes and exchange OwnersGone (0xF003).
 */
static int fab_teardown(FabState *fb, int tcp_fd, int local_err) {
    const int tray = fb->tray;
    fprintf(stderr, "[tray%d] teardown BEGIN (local_err=%d stop_sig=%d gpus_active=%d)\n",
            tray, local_err, (int)g_stop_sig, fb->gpus_active);
    fflush(stderr);

    int chan_ok = 0;
    if (tcp_fd >= 0) {
        int rrc = tcp_teardown_resync(tcp_fd, tray);
        chan_ok = (rrc == 0);
        fprintf(stderr, "[tray%d] teardown peer resync rc=%d\n", tray, rrc);
        fflush(stderr);
    }

    int drained = fab_drain_once(fb) || fab_drain_once(fb);
    fb->drained_ok = drained;
    int both_drained = 0;
    if (chan_ok && tcp_phase_vote(tcp_fd, 0xF001u, drained, &both_drained) != 0) chan_ok = 0;
    fb->both_drained_ok = both_drained;

    /* Phase 1: Importers release FIRST (even if control channel dropped, release our idle imports). */
    int imports_gone = drained && (fab_drop_imports_once(fb) || fab_drop_imports_once(fb));
    fb->imports_gone_ok = imports_gone;
    int both_imports_gone = 0;
    if (fb->dry_mock && fb->fault_mode == DRY_FAULT_PEER_LOST && tray == fb->fault_tray && tcp_fd >= 0) {
        shutdown(tcp_fd, SHUT_RDWR);
        chan_ok = 0;
    }
    if (chan_ok && tcp_phase_vote(tcp_fd, 0xF002u, imports_gone, &both_imports_gone) != 0) chan_ok = 0;
    fb->both_imports_gone_ok = both_imports_gone;
    fprintf(stderr, "[tray%d] teardown post_imports drained=%d both_drained=%d imports_gone=%d both_imports_gone=%d\n",
            tray, drained, both_drained, imports_gone, both_imports_gone);
    fflush(stderr);

    /* Owner release requires both trays to confirm drain and removal of all imports. */
    int owners_gone = 0;
    if (both_drained && both_imports_gone) {
        fb->owners_released_started = 1;
        owners_gone = fab_drop_owners_once(fb) || fab_drop_owners_once(fb);
    } else {
        fprintf(stderr, "C1_FAIL [tray%d] cleanup incomplete or peer ack missing: skipping owner drop to preserve peer order\n", tray);
        fflush(stderr);
    }
    fb->owners_gone_ok = owners_gone;

    int both_owners_gone = 0;
    if (chan_ok && tcp_phase_vote(tcp_fd, 0xF003u, owners_gone, &both_owners_gone) != 0) chan_ok = 0;
    fb->both_owners_gone_ok = both_owners_gone;

    int cleanup_ok = (both_drained && both_imports_gone && both_owners_gone) ? 1 : 0;
    fprintf(stderr, "[tray%d] teardown COMPLETE cleanup_ok=%d (rem=%d/%d/%d loc=%d/%d/%d)\n",
            tray, cleanup_ok, fb->rem_unmap_cnt, fb->rem_free_cnt, fb->rem_rel_cnt,
            fb->loc_unmap_cnt, fb->loc_free_cnt, fb->loc_rel_cnt);
    fflush(stderr);
    return cleanup_ok;
}

/* Returns 0 on full 8-rank fabric ready, non-zero on any error (caller runs fab_teardown on either result). */
static int fab_init(FabState *fb, int tcp_fd) {
    const int tray = fb->tray;
    const int local_base = tray * NGPU_LOCAL;
    const int other_base = (1 - tray) * NGPU_LOCAL;
    const size_t body = (C1_RECV_BYTES + 4095u) & ~(size_t)4095u;
    const size_t need = body + 2u * C1_GUARD;

    hipMemAccessDesc ad[NGPU_LOCAL];
    memset(ad, 0, sizeof ad);
    for (int g = 0; g < NGPU_LOCAL; g++) {
        ad[g].location.type = hipMemLocationTypeDevice;
        ad[g].location.id = g;
        ad[g].flags = hipMemAccessFlagsProtReadWrite;
    }

    FabExportBatch tx, rx;
    memset(&tx, 0, sizeof tx);
    memset(&rx, 0, sizeof rx);

    /* Step 1: Allocate, map locally (all 4 local GPUs), and export 4 local fabric recv buffers. */
    for (int g = 0; g < NGPU_LOCAL; g++) {
        int self = local_base + g;
        if (g_stop_sig) { tx.err = 100; break; }

        log_hip("BEFORE", tray, g, self, "hipSetDevice(local)", -1, NULL);
        hipError_t he = vmm_set_device(fb, g);
        log_hip("AFTER ", tray, g, self, "hipSetDevice(local)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { tx.err = 1; break; }

        hipMemAllocationProp prop;
        memset(&prop, 0, sizeof prop);
        prop.type = (hipMemAllocationType)0x40000000;   /* hipMemAllocationTypeUncached */
        prop.requestedHandleTypes = hipMemHandleTypeFabric;
        prop.location.type = hipMemLocationTypeDevice;
        prop.location.id = g;

        size_t gran = 0;
        log_hip("BEFORE", tray, g, self, "hipMemGetAllocationGranularity(Recommended)", -1, NULL);
        he = vmm_get_gran(fb, &gran, &prop);
        log_hip("AFTER ", tray, g, self, "hipMemGetAllocationGranularity(Recommended)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess || gran == 0 || (gran & (gran - 1u)) != 0) { tx.err = 2; break; }

        size_t unit = (gran < (2u << 20)) ? (2u << 20) : gran;
        size_t alloc_sz = ((need + unit - 1u) / unit) * unit;
        fb->align_local[g] = unit;
        log_hip("BEFORE", tray, g, self, "hipMemCreate(Uncached|Fabric)", -1, NULL);
        he = vmm_create(fb, g, &fb->h_local[g], alloc_sz, &prop);
        log_hip("AFTER ", tray, g, self, "hipMemCreate(Uncached|Fabric)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { tx.err = 3; break; }
        fb->has_local_h[g] = 1;
        fb->sz_local[g] = alloc_sz;

        log_hip("BEFORE", tray, g, self, "hipMemAddressReserve(local)", -1, NULL);
        he = vmm_addr_reserve(fb, &fb->va_local[g], alloc_sz, unit);
        log_hip("AFTER ", tray, g, self, "hipMemAddressReserve(local)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { tx.err = 4; break; }
        fb->has_local_va[g] = 1;

        log_hip("BEFORE", tray, g, self, "hipMemMap(local)", -1, NULL);
        he = vmm_map(fb, fb->va_local[g], alloc_sz, fb->h_local[g]);
        log_hip("AFTER ", tray, g, self, "hipMemMap(local)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { tx.err = 5; break; }
        fb->has_local_map[g] = 1;

        log_hip("BEFORE", tray, g, self, "hipMemSetAccess(local,count=4)", -1, NULL);
        he = vmm_set_access(fb, 0, g, self, fb->va_local[g], alloc_sz, ad, NGPU_LOCAL);
        log_hip("AFTER ", tray, g, self, "hipMemSetAccess(local,count=4)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { tx.err = 6; break; }

        /* Match ergo_fabric_peers.py: zero + sync local buffer BEFORE exporting handle. */
        log_hip("BEFORE", tray, g, self, "hipMemset+hipDeviceSynchronize(local)", -1, NULL);
        he = vmm_memset(fb, fb->va_local[g], 0, alloc_sz);
        if (he == hipSuccess) he = vmm_device_sync(fb, g);
        log_hip("AFTER ", tray, g, self, "hipMemset+hipDeviceSynchronize(local)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { tx.err = 8; break; }

        hipMemFabricHandle_t fh;
        memset(&fh, 0, sizeof fh);
        log_hip("BEFORE", tray, g, self, "hipMemExportToShareableHandle", -1, NULL);
        he = vmm_export(fb, g, &fh, fb->h_local[g]);
        log_hip("AFTER ", tray, g, self, "hipMemExportToShareableHandle", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { tx.err = 7; break; }

        tx.alloc_sz[g] = (uint64_t)alloc_sz;
        memcpy(tx.tok[g], &fh, sizeof fh);
        fprintf(stderr, "[tray%d rank %d gpu %d] fabric recv local=%p sz=%zu (gran=%zu align=%zu need=%zu)\n",
                tray, self, g, fb->va_local[g], alloc_sz, gran, unit, need);
        fflush(stderr);
    }

    if (tcp_exchange_try(tcp_fd, &tx, &rx, sizeof tx, 0) != 0) {
        fprintf(stderr, "C1_FAIL tray%d TCP exchange of fabric handles failed\n", tray);
        fflush(stderr);
        return -1;
    }
    if (tx.err != 0 || rx.err != 0) {
        fprintf(stderr, "C1_FAIL tray%d aborting before import (local_err=%d peer_err=%d)\n", tray, tx.err, rx.err);
        fflush(stderr);
        return -2;
    }

    /* Populate local entries in every local GPU's own address table */
    for (int g = 0; g < NGPU_LOCAL; g++) {
        for (int j = 0; j < NGPU_LOCAL; j++)
            fb->recv_va[g][local_base + j] = (uint64_t)(uintptr_t)((uint8_t *)fb->va_local[j] + C1_GUARD);
    }

    /* Step 2: Import EACH remote handle once per local importing GPU (16 imports/tray),
     * calling hipMemSetAccess with 1 descriptor (&ad[g], 1) per importing GPU. */
    int32_t imp_err = 0;
    for (int g = 0; g < NGPU_LOCAL && !imp_err; g++) {
        if (g_stop_sig) { imp_err = 100; break; }
        log_hip("BEFORE", tray, g, -1, "hipSetDevice(import)", -1, NULL);
        hipError_t he = vmm_set_device(fb, g);
        log_hip("AFTER ", tray, g, -1, "hipSetDevice(import)", (int)he, vmm_err_str(fb, he));
        if (he != hipSuccess) { imp_err = 10; break; }

        for (int k = 0; k < NGPU_LOCAL && !imp_err; k++) {
            int peer = other_base + k;
            if (g_stop_sig) { imp_err = 100; break; }
            if (rx.alloc_sz[k] < need) {
                fprintf(stderr, "C1_FAIL tray%d remote recv[%d] too small (%llu < %zu)\n",
                        tray, peer, (unsigned long long)rx.alloc_sz[k], need);
                fflush(stderr);
                imp_err = 11;
                break;
            }
            size_t rsz = (size_t)rx.alloc_sz[k];
            hipMemFabricHandle_t fh;
            memcpy(&fh, rx.tok[k], sizeof fh);

            log_hip("BEFORE", tray, g, peer, "hipMemImportFromShareableHandle", -1, NULL);
            he = vmm_import(fb, g, k, &fb->h_rem[g][k], &fh);
            log_hip("AFTER ", tray, g, peer, "hipMemImportFromShareableHandle", (int)he, vmm_err_str(fb, he));
            if (he != hipSuccess) { imp_err = 12; break; }
            fb->has_rem_h[g][k] = 1;
            fb->sz_rem[g][k] = rsz;

            log_hip("BEFORE", tray, g, peer, "hipMemAddressReserve(rem)", -1, NULL);
            he = vmm_addr_reserve(fb, &fb->va_rem[g][k], rsz, fb->align_local[g]);
            log_hip("AFTER ", tray, g, peer, "hipMemAddressReserve(rem)", (int)he, vmm_err_str(fb, he));
            if (he != hipSuccess) { imp_err = 13; break; }
            fb->has_rem_va[g][k] = 1;

            log_hip("BEFORE", tray, g, peer, "hipMemMap(rem)", -1, NULL);
            he = vmm_map(fb, fb->va_rem[g][k], rsz, fb->h_rem[g][k]);
            log_hip("AFTER ", tray, g, peer, "hipMemMap(rem)", (int)he, vmm_err_str(fb, he));
            if (he != hipSuccess) { imp_err = 14; break; }
            fb->has_rem_map[g][k] = 1;

            /* 1 descriptor for this importing GPU, with bounded MORI-style retry on transient failure */
            for (int attempt = 0; attempt < 5; attempt++) {
                log_hip("BEFORE", tray, g, peer, "hipMemSetAccess(rem,count=1)", -1, NULL);
                he = vmm_set_access(fb, 1, g, k, fb->va_rem[g][k], rsz, &ad[g], 1);
                log_hip("AFTER ", tray, g, peer, "hipMemSetAccess(rem,count=1)", (int)he, vmm_err_str(fb, he));
                if (he == hipSuccess) break;
                if (fb->dry_mock || g_stop_sig) break;
                usleep(1000u * (1u << attempt));
            }
            if (he != hipSuccess) { imp_err = 15; break; }

            fb->recv_va[g][peer] = (uint64_t)(uintptr_t)((uint8_t *)fb->va_rem[g][k] + C1_GUARD);
        }
    }

    int32_t peer_imp_err = 0;
    if (tcp_exchange_try(tcp_fd, &imp_err, &peer_imp_err, sizeof imp_err, 0) != 0) {
        fprintf(stderr, "C1_FAIL tray%d TCP exchange after import failed\n", tray);
        fflush(stderr);
        return -3;
    }
    if (imp_err != 0 || peer_imp_err != 0) {
        fprintf(stderr, "C1_FAIL tray%d import phase failed (local=%d peer=%d)\n", tray, imp_err, peer_imp_err);
        fflush(stderr);
        return -4;
    }
    return 0;
}

static char case_of(const char *dir) {
    char p[4096], b[4096], *q;
    snprintf(p, sizeof p, "%s/manifest.json", dir);
    FILE *f = fopen(p, "r");
    if (!f) c1_die("no %s", p);
    size_t n = fread(b, 1, sizeof b - 1, f);
    fclose(f);
    b[n] = 0;
    q = strstr(b, "\"case\": \"");
    if (!q) c1_die("no case name in %s", p);
    return q[9];
}

static int dr_any(void) {
    for (int i = 0; i < nobj; i++) if (obj[i].draft) return 1;
    return 0;
}

static void read_plan(const char *file) {
    FILE *f = fopen(file, "r");
    if (!f) c1_die("no plan %s", file);
    nobj = 0;
    char line[2048];
    while (fgets(line, sizeof line, f)) {
        if (line[0] == '#' || line[0] == '\n') continue;
        int dr = (line[0] == '+');
        if (dr && (!nobj || obj[nobj - 1].draft))
            c1_die("draft line without target: %s", line);
        if (!dr && nobj == MAXOBJ) c1_die("plan too long");
        Obj *o = dr ? &dobj[nobj - 1] : &obj[nobj++];
        memset(o, 0, sizeof *o);
        o->isdraft = dr;
        if (dr) {
            obj[nobj - 1].draft = o;
            if (obj[nobj - 1].nl != C1_NL)
                c1_die("draft requires %d-layer target", C1_NL);
        }
        if (sscanf(line + dr, "%47s %d %u %31s %1023s", o->label, &o->nl, &o->scratch, o->mode, o->prefix) != 5)
            c1_die("bad plan line: %s", line);
        if (strstr(o->mode, "psiq")) o->ps = 2;
        else if (strstr(o->mode, "ps")) o->ps = 1;
        else o->ps = 0;
        o->cut = strstr(o->mode, "-cut") != NULL;
        if (dr) {
            if (obj[nobj - 1].cut) c1_die("cut target %s cannot attach draft", obj[nobj - 1].label);
            o->nd = o->nl;
            o->nl = C1_NL;
            if (o->nd < 1 || o->nd > C1_NDR) c1_die("%s: nd=%d", o->label, o->nd);
            if (o->ps > 1) c1_die("%s: draft supports tp8-fp4 or tp8-fp4-ps only", o->label);
        } else {
            if (o->nl < 1 || o->nl > C1_NL) c1_die("%s: nl=%d", o->label, o->nl);
        }
        for (int i = 0; i < nobj; i++) {
            if (&obj[i] != o && !strcmp(obj[i].label, o->label))
                c1_die("label %s twice", o->label);
            if (obj[i].draft && obj[i].draft != o && !strcmp(obj[i].draft->label, o->label))
                c1_die("label %s twice", o->label);
        }
    }
    fclose(f);
    if (!nobj) c1_die("empty plan");
    if (obj[0].cut) c1_die("first arm must be uncut control");
    if (dr_any() && !obj[0].draft)
        c1_die("draft comparison requires a draft on the first target");
}

static void check_hsaco_elf(const char *path) {
    struct stat st;
    if (stat(path, &st) != 0 || st.st_size < 64) c1_die("missing/small object %s", path);
    FILE *f = fopen(path, "rb");
    if (!f) c1_die("open %s", path);
    uint8_t eh[20];
    if (fread(eh, 1, sizeof eh, f) != sizeof eh) { fclose(f); c1_die("read %s", path); }
    fclose(f);
    uint16_t em = (uint16_t)eh[18] | ((uint16_t)eh[19] << 8);
    if (eh[0] != 0x7f || eh[1] != 'E' || eh[2] != 'L' || eh[3] != 'F' || eh[4] != 2 || em != 224)
        c1_die("not an AMDGPU ELF64 code object: %s (e_machine=%u)", path, (unsigned)em);
}

static void check_case_engram_tp8(const char *cs) {
    for (int i = 0; i < 2; i++) {
        char p[4096];
        snprintf(p, sizeof p, "%s/look%d.bin", cs, i);
        FILE *f = fopen(p, "rb");
        if (!f) c1_die("missing %s", p);
        uint64_t w[64];
        if (fread(w, 8, 64, f) != 64) { fclose(f); c1_die("short %s", p); }
        fclose(f);
        for (int r = 0; r < NRANK; r++) {
            uint64_t rows = w[4 + r * 3] + w[4 + r * 3 + 1] + w[4 + r * 3 + 2];
            if (rows < 10000000ull || rows > 120000000ull)
                c1_die("%s rank %d engram rows=%llu out of range", p, r, (unsigned long long)rows);
        }
    }
}

static void validate_plan_and_case(const char *cs) {
    for (int i = 0; i < nobj; i++) {
        for (int r = 0; r < NRANK; r++) {
            char path[1200];
            snprintf(path, sizeof path, "%s_r%d.hsaco", obj[i].prefix, r);
            check_hsaco_elf(path);
        }
        if (obj[i].draft) {
            for (int r = 0; r < NRANK; r++) {
                char path[1200];
                snprintf(path, sizeof path, "%s_r%d.hsaco", obj[i].draft->prefix, r);
                check_hsaco_elf(path);
            }
        }
    }
    check_case_engram_tp8(cs);
}

static void load_local(int tray) {
    char e[256] = "", path[1200];
    for (int i = 0; i < nobj; i++) {
        for (int g = 0; g < NGPU_LOCAL; g++) {
            int rank = tray * NGPU_LOCAL + g;
            snprintf(path, sizeof path, "%s_r%d.hsaco", obj[i].prefix, rank);
            if (step1_load_ref_c1_a_target(g, path, &obj[i].k[g], e, sizeof e))
                c1_die("load %s r%d gpu%d (%s): %s", obj[i].label, rank, g, path, e);
            if (obj[i].k[g].scratch_per_lane != obj[i].scratch)
                c1_die("%s r%d: scratch %u != expected %u", obj[i].label, rank, obj[i].k[g].scratch_per_lane, obj[i].scratch);
        }
        Obj *d = obj[i].draft;
        if (!d) continue;
        for (int g = 0; g < NGPU_LOCAL; g++) {
            int rank = tray * NGPU_LOCAL + g;
            snprintf(path, sizeof path, "%s_r%d.hsaco", d->prefix, rank);
            if (step1_load_ref_c1_a_draft(g, path, &d->k[g], e, sizeof e))
                c1_die("load %s r%d gpu%d (%s): %s", d->label, rank, g, path, e);
            if (d->k[g].scratch_per_lane != d->scratch)
                c1_die("%s r%d: scratch %u != expected %u", d->label, rank, d->k[g].scratch_per_lane, d->scratch);
        }
    }
}

static int dbl(const void *a, const void *b);

static void stop_local_gpus(C1State s[NGPU_LOCAL], int step) {
    uint32_t stop_val = 0x80000000u | (uint32_t)step;
    for (int g = 0; g < NGPU_LOCAL; g++) {
        if (s[g].outh) c1_host_stop_set(s[g].outh, stop_val);
    }
}

static int report_pair_rank(C1State *s, const Obj *o, const Obj *d, int step,
                            uint32_t lite[256], int64_t ex[256], uint32_t ex1[256]) {
    int32_t stop = 0, ep[4] = {0};
    c1_get(&stop, c1_find(s, "recv"), C1_STOP_OFF, 4);
    c1_get(ep, c1_find(s, "tpep"), 0, 16);
    const int want_ep = step + ((d && !d->cut) ? 2 : 1);

    int in = 0, done = 0, ex1_cnt = 0;
    c1_get(ex, c1_find(s, "tcom"), EXIT_OFF, 2048);
    c1_get(lite, c1_find(s, "recv"), LITE_OFF, 1024);
    c1_get(ex1, c1_find(s, "recv"), EX1_OFF, 1024);
    for (int i = 0; i < 256; i++) {
        in += (lite[i] != 0);
        done += (ex[i] != 0);
        ex1_cnt += (ex1[i] != 0);
    }

    int meta = 1, mk = C1_TRD;
    if (d) {
        static int32_t c[C1_CNT_BYTES / 4];
        c1_get(c, c1_find(s, "cnt"), 0, sizeof c);
        const int tail = (C1_NL + d->nd) * 128;
        meta = c[tail + META_CNT];
        mk = 0;
        while (mk < C1_TRD && c[tail + MARKOV_CNT + 4 * mk] == 256) mk++;
    }
    if (!stop && ep[0] == want_ep && in == 256 && done == 256 && (o->cut || ex1_cnt == NOWN_EX1) &&
        (!d || d->cut || (meta == 1 && mk == C1_TRD)))
        return 0;
    fprintf(stderr, "C1_FAIL %s r%d step %d: stop=%08x ep=%d (want %d) in=%d done=%d ex1=%d/%d meta=%d markov=%d/%d\n",
            o->label, s->rank, step, (unsigned)stop, ep[0], want_ep, in, done, ex1_cnt, NOWN_EX1, meta, mk, C1_TRD);
    return 1;
}

typedef struct {
    int32_t  status;
    uint32_t step;
} GateLaunchMsg;

static int launch_gated_pair(C1State s[NGPU_LOCAL], Obj *o, Obj *d, int tcp_fd, int tray, double limit,
                             double *wall_out, double rank_us[NGPU_LOCAL], double ex1_med_us[NGPU_LOCAL],
                             double draft_us[NGPU_LOCAL]) {
    char e[256] = "";
    int step = (int)s[0].step - 1;
    for (int g = 1; g < NGPU_LOCAL; g++) {
        if (s[g].step != s[0].step)
            c1_die("%s: step skew g0=%lld g%d=%lld", o->label, (long long)s[0].step, g, (long long)s[g].step);
    }

    /* Enqueue target + (if present) draft directly behind it on each local GPU stream (no 2nd barrier). */
    int launch_rc = 0;
    for (int g = 0; g < NGPU_LOCAL; g++) {
        if (step1_start_pair(g, &o->k[g], &s[g].args, d ? &d->k[g] : NULL, d ? &s[g].args : NULL, e, sizeof e)) {
            fprintf(stderr, "C1_FAIL %s r%d gpu%d start_pair: %s\n", o->label, s[g].rank, g, e);
            launch_rc = -1;
            break;
        }
    }

    /* Exchange "launched" ack between trays; Tray 0 opens the in-kernel start gate on GPU 0 only when both are launched. */
    GateLaunchMsg ltx = {.status = launch_rc, .step = (uint32_t)step};
    GateLaunchMsg lrx = {.status = -1, .step = 0};
    if (tcp_exchange_try(tcp_fd, &ltx, &lrx, sizeof ltx, 0) != 0) {
        stop_local_gpus(s, step);
        fprintf(stderr, "C1_FAIL %s tray%d step %d: launched TCP ack failed\n", o->label, tray, step);
        return -7;
    }
    if (ltx.status != 0 || lrx.status != 0 || lrx.step != ltx.step) {
        stop_local_gpus(s, step);
        fprintf(stderr, "C1_FAIL %s tray%d step %d: peer launch err (loc=%d peer=%d step=%u/%u)\n",
                o->label, tray, step, ltx.status, lrx.status, ltx.step, lrx.step);
        return -1;
    }

    double t0 = now();
    if (tray == 0) {
        c1_host_gate_arm(s[0].outh, (uint32_t)step);
    }

    int done_mask = 0;
    while (done_mask != ((1 << NGPU_LOCAL) - 1)) {
        if (g_stop_sig) {
            stop_local_gpus(s, step);
            fprintf(stderr, "C1_FAIL %s tray%d step %d: signal %d during poll (done_mask=0x%x)\n",
                    o->label, g_tray, step, (int)g_stop_sig, done_mask);
            return -6;
        }
        for (int g = 0; g < NGPU_LOCAL; g++) {
            if (done_mask & (1 << g)) continue;
            int rc = step1_poll(g, e, sizeof e);
            if (rc < 0) {
                stop_local_gpus(s, step);
                fprintf(stderr, "C1_FAIL %s r%d gpu%d poll after %.3f s: %s\n", o->label, s[g].rank, g, now() - t0, e);
                return -2;
            }
            if (rc > 0) done_mask |= (1 << g);
        }
        double t = now() - t0;
        if (t > 0.05) usleep(500);
        if (t > limit) {
            stop_local_gpus(s, step);
            fprintf(stderr, "C1_FAIL %s tray%d step %d: timeout after %.1f s (done_mask=0x%x)\n", o->label, g_tray, step, t, done_mask);
            return -3;
        }
    }
    *wall_out = now() - t0;

    for (int g = 0; g < NGPU_LOCAL; g++) {
        uint32_t lite[256], ex1[256];
        int64_t ex[256];
        if (report_pair_rank(&s[g], o, d, step, lite, ex, ex1)) return -4;

        int64_t hi = ex[0];
        for (int i = 1; i < 256; i++) if (ex[i] > hi) hi = ex[i];
        uint32_t lo = lite[0];
        for (int i = 1; i < 256; i++) if ((int32_t)(lite[i] - lo) < 0) lo = lite[i];
        rank_us[g] = (double)((uint32_t)hi - lo) / 100.0;

        double ex1_d[NOWN_EX1];
        int ne = 0;
        for (int i = 0; i < 256; i++) {
            if (ex1[i] != 0 && ne < NOWN_EX1)
                ex1_d[ne++] = (double)(uint32_t)(ex1[i] - lite[i]) / 100.0;
        }
        qsort(ex1_d, (size_t)ne, sizeof(double), dbl);
        ex1_med_us[g] = (ne > 0) ? 0.5 * (ex1_d[ne / 2] + ex1_d[(ne - 1) / 2]) : 0.0;

        draft_us[g] = 0.0;
        if (d && step1_draft_elapsed_us(g, &draft_us[g]) != 0)
            draft_us[g] = 0.0;
    }
    return 0;
}

static void check_bf16_finite(const char *label, int rank, const char *name, const void *buf, size_t bytes, int step) {
    const unsigned char *p = (const unsigned char *)buf;
    for (size_t i = 0; i < bytes; i += 2) {
        uint16_t x;
        memcpy(&x, p + i, sizeof x);
        if ((x & 0x7f80u) == 0x7f80u)
            c1_die("%s r%d step %d: nonfinite bf16 %s byte %zu (0x%04x)", label, rank, step, name, i, (unsigned)x);
    }
}

static void hash_outputs_local(C1State s[NGPU_LOCAL], const char *label, int step, uint64_t out_h[NGPU_LOCAL]) {
    static uint8_t buf[262144];
    for (int g = 0; g < NGPU_LOCAL; g++) {
        uint64_t h = 0xCBF29CE484222325ull;
        C1Buf *ar = c1_find(&s[g], "aRout");
        size_t n = (size_t)s[g].rows * 4 * 5120 * 2;
        if (n > sizeof buf) n = sizeof buf;
        c1_get(buf, ar, 0, n);
        check_bf16_finite(label, s[g].rank, "aRout", buf, n, step);
        h = mix(h, buf, n);
        h = mix(h, s[g].outh, sizeof(C1Outputs));
        out_h[g] = h;
    }
}

static void draft_finite(const char *label, int rank, const char *name, const void *buf, size_t bytes, int step) {
    const unsigned char *p = (const unsigned char *)buf;
    int route = !strcmp(name, "plog");
    if (route || !strcmp(name, "dlog")) {
        for (size_t i = route ? 8 : 0; i < bytes; i += route ? 16 : 4) {
            uint32_t x;
            memcpy(&x, p + i, sizeof x);
            if ((x & 0x7f800000u) == 0x7f800000u)
                c1_die("draft %s r%d step %d: nonfinite fp32 %s byte %zu (0x%08x)", label, rank, step, name, i, x);
        }
    } else if (!strcmp(name, "aRout") || !strcmp(name, "Rout") || !strcmp(name, "dh") ||
               !strcmp(name, "memb") || !strncmp(name, "window", 6)) {
        for (size_t i = 0; i < bytes; i += 2) {
            uint16_t x;
            memcpy(&x, p + i, sizeof x);
            if ((x & 0x7f80u) == 0x7f80u)
                c1_die("draft %s r%d step %d: nonfinite bf16 %s byte %zu (0x%04x)", label, rank, step, name, i, (unsigned)x);
        }
    }
}

static uint64_t result_draft_rank(C1State *s, const Obj *d, int step) {
    static const struct { const char *n; size_t b; } w[] = {
        {"aRout", C1_TRD * 40960}, {"Rout", C1_TRD * 40960}, {"dh", C1_TRD * 10240},
        {"dlog", C1_TRD * VR_TP8 * 4}, {"mids", 20}, {"mids64", 40}, {"qids", 20},
        {"memb", C1_TRD * 512}, {"kmeta_d", C1_TRD * 16}, {"kvw_d", C1_TRD * 4},
        {"rpos_d", C1_TRD * 8}
    };
    uint64_t h = 14695981039346656037ull;
    int32_t kvw[C1_TRD] = {0};
    for (size_t i = 0; i < sizeof w / sizeof *w; i++) {
        uint8_t *data = (uint8_t *)malloc(w[i].b);
        if (!data) c1_die("host memory");
        c1_get(data, c1_find(s, w[i].n), 0, w[i].b);
        draft_finite(d->label, s->rank, w[i].n, data, w[i].b, step);
        if (!strcmp(w[i].n, "kvw_d")) memcpy(kvw, data, sizeof kvw);
        h = mix(h, data, w[i].b);
        free(data);
    }
    for (int k = 0; k < 2; k++) {
        for (int c = 0; c < 8; c++) {
            uint32_t route[C1_TRD * C1_DTOP * 4];
            c1_get(route, c1_find(s, "plog"), PLOG_ROUTE + (size_t)k * 5120 + (size_t)c * 640, sizeof route);
            draft_finite(d->label, s->rank, "plog", route, sizeof route, step);
            for (size_t i = 0; i < C1_TRD * C1_DTOP; i++) route[i * 4 + 1] = route[i * 4 + 3] = 0;
            h = mix(h, route, sizeof route);
        }
    }
    static uint16_t v[133 * 512];
    for (int j = C1_NL; j < C1_NL + d->nd; j++) {
        c1_window(s, j, v);
        char name[32];
        snprintf(name, sizeof name, "window%d", j);
        for (int i = 0; i < C1_TRD; i++) {
            if (kvw[i] < 0)
                c1_die("draft %s r%d step %d: invalid kvw_d[%d]=%d", d->label, s->rank, step, i, kvw[i]);
            draft_finite(d->label, s->rank, name, v + (kvw[i] % 133) * 512, 1024, step);
        }
        h = mix(h, v, sizeof v);
    }
    return h;
}

static int dbl(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

static void check_disallowed_env(void) {
    static const char *const banned[] = {
        "HIP_VISIBLE_DEVICES", "ROCR_VISIBLE_DEVICES", "CUDA_VISIBLE_DEVICES",
        "GPU_DEVICE_ORDINAL", "ROCP_METRICS", "PLASM_KPROF",
        "HSA_TOOLS_LIB", "ROC_ENABLE_PRE_VEGA"
    };
    for (size_t i = 0; i < sizeof banned / sizeof *banned; i++) {
        const char *v = getenv(banned[i]);
        if (v && v[0]) {
            fprintf(stderr, "C1_FAIL disallowed environment variable %s=%s\n", banned[i], v);
            exit(64);
        }
    }
    const char *xn = getenv("HSA_XNACK");
    if (xn && xn[0] && strcmp(xn, "0") != 0) {
        fprintf(stderr, "C1_FAIL disallowed environment variable HSA_XNACK=%s (must be unset or 0)\n", xn);
        exit(64);
    }
}

static int pick_fresh_init_step(void) {
    uint64_t seed = 0;
    FILE *f = fopen("/dev/urandom", "rb");
    if (f) {
        if (fread(&seed, sizeof seed, 1, f) != 1) seed = 0;
        fclose(f);
    }
    struct timespec ts;
    clock_gettime(CLOCK_REALTIME, &ts);
    seed ^= ((uint64_t)ts.tv_sec << 32) ^ (uint64_t)ts.tv_nsec ^ ((uint64_t)getpid() * 0x9E3779B97F4A7C15ull);
    seed ^= seed >> 30;
    seed *= 0xBF58476D1CE4E5B9ull;
    seed ^= seed >> 27;
    seed *= 0x94D049BB133111EBull;
    seed ^= seed >> 31;
    return 4 + 2 * (int)(seed % 239999ull);
}

/* ---- TCP messages ---- */
typedef struct {
    uint32_t magic;
    int32_t  tray, cname, nobj, dr, warm, rounds, rep, rot, init_step;
} HandshakeMsg;

typedef struct {
    int32_t  status;
    int32_t  has_draft;
    int32_t  verdict[NGPU_LOCAL][3];
    int32_t  outtok[NGPU_LOCAL][C1_ACTIVE];
    int32_t  anc[NGPU_LOCAL];
    int32_t  mids[NGPU_LOCAL][C1_TRD];
    double   wall;
    double   rus[NGPU_LOCAL];
    double   ex1[NGPU_LOCAL];
    double   drus[NGPU_LOCAL];
    uint64_t h[NGPU_LOCAL];
    uint64_t dh[NGPU_LOCAL];
} PairSyncMsg;

/* ---- CPU-only --dry self-test (zero GPU/HIP calls) ---- */
static int dry_verify_atab_wiring(const FabState *fb) {
    /* Verify every local GPU g has its own 8-rank table, and ATAB[recv0..7] + args.recv[0..3]
     * match fb->recv_va[g][0..7], with distinct per-GPU VAs for remote ranks. */
    const int other_base = (1 - fb->tray) * NGPU_LOCAL;
    int at_recv_idx[NRANK];
    for (int r = 0; r < NRANK; r++) {
        char nm[16];
        snprintf(nm, sizeof nm, "recv%d", r);
        at_recv_idx[r] = -1;
        for (int i = 0; i < C1_AT_COUNT; i++) {
            if (!strcmp(c1_at_names[i], nm)) { at_recv_idx[r] = i; break; }
        }
        if (at_recv_idx[r] < 0) return -1;
    }
    for (int g = 0; g < NGPU_LOCAL; g++) {
        C1State st;
        memset(&st, 0, sizeof st);
        st.gpu = g;
        st.rank = fb->tray * NGPU_LOCAL + g;
        for (int r = 0; r < NRANK; r++) {
            if (!fb->recv_va[g][r]) return -2;
            st.peer_recv[r] = fb->recv_va[g][r];
            st.fp.attn[at_recv_idx[r]] = st.peer_recv[r];
        }
        for (int r = 0; r < 4; r++) st.args.recv[r] = st.peer_recv[r];
        for (int r = 0; r < 4; r++) {
            if (st.args.recv[r] != st.fp.attn[at_recv_idx[r]]) return -3;
        }
        for (int r = 4; r < 8; r++) {
            if (st.fp.attn[at_recv_idx[r]] != fb->recv_va[g][r]) return -4;
        }
    }
    /* Remote VAs must be distinct per importing GPU g (16 independent mappings per tray). */
    for (int k = 0; k < NGPU_LOCAL; k++) {
        int peer = other_base + k;
        for (int g0 = 0; g0 < NGPU_LOCAL; g0++) {
            for (int g1 = g0 + 1; g1 < NGPU_LOCAL; g1++) {
                if (fb->recv_va[g0][peer] == fb->recv_va[g1][peer]) return -5;
            }
        }
    }
    return 0;
}

static int dry_run_one_side(int tray, int fd, int fault_mode, int fault_tray, int fault_gpu, int fault_peer) {
    g_tray = tray;
    g_stop_sig = 0;
    static FabState fb;
    memset(&fb, 0, sizeof fb);
    fb.dry_mock = 1;
    fb.tray = tray;
    fb.fault_mode = fault_mode;
    fb.fault_tray = fault_tray;
    fb.fault_gpu = fault_gpu;
    fb.fault_peer = fault_peer;
    fb.gpus_active = 1;

    volatile int rc = 0;
    c1_set_die_hook(on_c1_die);
    if (sigsetjmp(g_err_jmp, 1) != 0) {
        rc = 99;
        goto teardown;
    }
    g_err_jmp_active = 1;

    rc = fab_init(&fb, fd);
    if (rc != 0) goto teardown;

    if (dry_verify_atab_wiring(&fb) != 0) {
        fprintf(stderr, "C1_FAIL tray%d dry ATAB wiring check failed\n", tray);
        rc = -10;
        goto teardown;
    }

    if (fault_mode == DRY_FAULT_MIDRUN_STOP && tray == fault_tray) {
        /* Exercise c1_die hook unwinding straight into ordered teardown */
        c1_die("dry injected mid-run failure on tray%d", tray);
    }

    if (tcp_barrier_try(fd, 0x1001u, 0) != 0) {
        rc = -11;
        goto teardown;
    }

teardown:
    g_err_jmp_active = 0;
    c1_set_die_hook(NULL);
    int cleanup_ok = fab_teardown(&fb, fd, rc);

    if (fb.order_violation) {
        fprintf(stderr, "C1_FAIL tray%d dry order violation\n", tray);
        return 2;
    }
    if (fault_mode == DRY_FAULT_UNMAP_PERSIST || fault_mode == DRY_FAULT_PEER_LOST) {
        /* Retain owners on missing acknowledgement or persistent unmap failure. */
        if (cleanup_ok != 0 || fb.loc_rel_cnt != 0 || fb.owners_released_started != 0) {
            fprintf(stderr, "C1_FAIL tray%d dry expected skipped owner drop (cleanup_ok=%d loc_rel=%d started=%d)\n",
                    tray, cleanup_ok, fb.loc_rel_cnt, fb.owners_released_started);
            return 4;
        }
        /* Free mock heap stand-ins so dry suite stays tidy */
        for (int g = 0; g < NGPU_LOCAL; g++) {
            free(fb.va_local[g]); fb.va_local[g] = NULL;
            for (int k = 0; k < NGPU_LOCAL; k++) { free(fb.va_rem[g][k]); fb.va_rem[g][k] = NULL; }
        }
        return 0;
    }

    /* A successful retry still requires full cleanup. */
    int leaked = 0;
    for (int g = 0; g < NGPU_LOCAL; g++) {
        leaked += fb.has_local_h[g] + fb.has_local_va[g] + fb.has_local_map[g];
        for (int k = 0; k < NGPU_LOCAL; k++)
            leaked += fb.has_rem_h[g][k] + fb.has_rem_va[g][k] + fb.has_rem_map[g][k];
    }
    if (leaked != 0 || !cleanup_ok || !fb.both_imports_gone_ok || !fb.both_owners_gone_ok) {
        fprintf(stderr, "C1_FAIL tray%d dry teardown invariant failed (leaked=%d clean=%d ig=%d og=%d)\n",
                tray, leaked, cleanup_ok, fb.both_imports_gone_ok, fb.both_owners_gone_ok);
        return 2;
    }
    if (fault_mode == DRY_FAULT_NONE || fault_mode == DRY_FAULT_UNMAP_TRANSIENT) {
        if (rc != 0 || fb.rem_rel_cnt != 16 || fb.loc_rel_cnt != 4) {
            fprintf(stderr, "C1_FAIL tray%d dry bad counts (rc=%d rem=%d loc=%d)\n",
                    tray, rc, fb.rem_rel_cnt, fb.loc_rel_cnt);
            return 3;
        }
    }
    return 0;
}

static int run_dry_suite(const char *cs, char cname, int dr, int rot, int warm, int rounds, int rep) {
    validate_plan_and_case(cs);
    static const struct {
        const char *name;
        int mode, tray, gpu, peer;
    } cases[] = {
        {"ok_normal",              DRY_FAULT_NONE,            -1, -1, -1},
        {"err_local_create",       DRY_FAULT_LOCAL_CREATE,     0,  2, -1},
        {"err_rem_import",         DRY_FAULT_REM_IMPORT,       1,  2,  1},
        {"err_rem_setaccess",      DRY_FAULT_REM_ACCESS,       0,  3,  2},
        {"err_midrun_diehook",     DRY_FAULT_MIDRUN_STOP,      0, -1, -1},
        {"err_unmap_transient",    DRY_FAULT_UNMAP_TRANSIENT,  1,  2,  3},
        {"err_unmap_persist_hold", DRY_FAULT_UNMAP_PERSIST,    1,  1,  2},
        {"err_peer_lost_hold",     DRY_FAULT_PEER_LOST,        0, -1, -1},
    };
    const size_t ncases = sizeof cases / sizeof *cases;
    for (size_t c = 0; c < ncases; c++) {
        int sv[2];
        if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) != 0) {
            fprintf(stderr, "C1_FAIL socketpair: %s\n", strerror(errno));
            return 1;
        }
        pid_t pid = fork();
        if (pid < 0) {
            fprintf(stderr, "C1_FAIL fork: %s\n", strerror(errno));
            close(sv[0]); close(sv[1]);
            return 1;
        }
        if (pid == 0) {
            close(sv[0]);
            int rc1 = dry_run_one_side(1, sv[1], cases[c].mode, cases[c].tray, cases[c].gpu, cases[c].peer);
            close(sv[1]);
            _exit(rc1);
        }
        close(sv[1]);
        int rc0 = dry_run_one_side(0, sv[0], cases[c].mode, cases[c].tray, cases[c].gpu, cases[c].peer);
        close(sv[0]);
        int st = 0;
        (void)waitpid(pid, &st, 0);
        int rc1 = (WIFEXITED(st)) ? WEXITSTATUS(st) : 128;
        if (rc0 != 0 || rc1 != 0) {
            fprintf(stderr, "C1_FAIL DRY scenario %s failed (tray0=%d tray1=%d)\n", cases[c].name, rc0, rc1);
            return 1;
        }
        printf("DRY_CASE_PASS %s\n", cases[c].name);
    }
    printf("DRY_OK tp=8 case=%c arms=%d draft=%d rot=%d warm=%d rounds=%d repeat=%d recv=%d half=%d stop=%d scenarios=%zu/%zu\n",
           cname, nobj, dr, rot, warm, rounds, rep, C1_RECV_BYTES, C1_HALF_BYTES, C1_STOP_OFF, ncases, ncases);
    return 0;
}

int main(int argc, char **argv) {
    setvbuf(stdout, NULL, _IONBF, 0);
    setvbuf(stderr, NULL, _IONBF, 0);

    const char *cs = NULL, *md = NULL, *pl = NULL, *out = NULL, *dcyc = NULL, *stamp_out = NULL;
    const char *ip_a = NULL, *ip_b = NULL;
    int allow_cuts = 0;
    int tray = -1, port = 29785;
    int warm = 4, rounds = 20, rep = 3, rot = 0, init_step = 0, timeout_s = 300;
    int run_ok = 0, pair_flag = 0, check_only = 0, dry_mode = 0;
    double limit = 15.0, budget_s = 180.0;

    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--run")) run_ok = 1;
        else if (!strcmp(argv[i], "--run-tp8-pair")) pair_flag = 1;
        else if (!strcmp(argv[i], "--check-only")) check_only = 1;
        else if (!strcmp(argv[i], "--dry")) dry_mode = 1;
        else if (!strcmp(argv[i], "--tray") && i + 1 < argc) tray = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--ip-a") && i + 1 < argc) ip_a = argv[++i];
        else if (!strcmp(argv[i], "--ip-b") && i + 1 < argc) ip_b = argv[++i];
        else if (!strcmp(argv[i], "--port") && i + 1 < argc) port = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--case") && i + 1 < argc) cs = argv[++i];
        else if (!strcmp(argv[i], "--model") && i + 1 < argc) md = argv[++i];
        else if (!strcmp(argv[i], "--plan") && i + 1 < argc) pl = argv[++i];
        else if (!strcmp(argv[i], "--out") && i + 1 < argc) out = argv[++i];
        else if (!strcmp(argv[i], "--dump-cyc") && i + 1 < argc) dcyc = argv[++i];
        else if (!strcmp(argv[i], "--allow-cuts")) allow_cuts = 1;
        else if (!strcmp(argv[i], "--stamp-out") && i + 1 < argc) stamp_out = argv[++i];
        else if (!strcmp(argv[i], "--warm") && i + 1 < argc) warm = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--rounds") && i + 1 < argc) rounds = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--repeat") && i + 1 < argc) rep = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--rot") && i + 1 < argc) rot = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--init-step") && i + 1 < argc) init_step = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--limit") && i + 1 < argc) limit = atof(argv[++i]);
        else if (!strcmp(argv[i], "--budget") && i + 1 < argc) budget_s = atof(argv[++i]);
        else if (!strcmp(argv[i], "--timeout") && i + 1 < argc) timeout_s = atoi(argv[++i]);
        else c1_die("arg %s", argv[i]);
    }

    if (!run_ok && !check_only && !dry_mode) {
        fprintf(stderr, "C1_FAIL refusing to start without explicit --run (or CPU-only --dry / --check-only)%s\n",
                pair_flag ? " (--run-tp8-pair requires --run)" : "");
        fprintf(stderr, "usage: c1_run_tp8 (--run [--run-tp8-pair] | --dry | --check-only) [--tray 0|1 --ip-a IP --ip-b IP --port P] --case DIR [--model DIR --out DIR] --plan FILE [--warm N --rounds N --repeat N --rot R --init-step S --timeout SEC]\n");
        return 64;
    }
    if (run_ok + check_only + dry_mode != 1) {
        fprintf(stderr, "usage: c1_run_tp8 (--run [--run-tp8-pair] | --dry | --check-only) [--tray 0|1 --ip-a IP --ip-b IP --port P] --case DIR [--model DIR --out DIR] --plan FILE [--warm N --rounds N --repeat N --rot R --init-step S --timeout SEC]\n");
        return 64;
    }
    check_disallowed_env();
    if ((run_ok || (dry_mode && tray != -1)) &&
        (!ip_a || !ip_b || tray < 0 || tray > 1 || port < 1 || port > 65535)) {
        fprintf(stderr, "C1_FAIL specify both --ip-a and --ip-b and a valid tray and port\n");
        return 64;
    }
    if (!cs || !pl || (run_ok && (!md || !out || (tray != 0 && tray != 1))) ||
        warm < 0 || rounds < 1 || rep < 1 || (long)rounds * rep > MAXRUN || limit <= 0 || timeout_s < 10) {
        fprintf(stderr, "C1_FAIL invalid arguments\n");
        return 64;
    }
    if (getenv("C1_ROT")) rot = atoi(getenv("C1_ROT"));

    double t00 = now();
    read_plan(pl);
    for (int i = 0; i < nobj; ++i) {
        if (obj[i].cut || (obj[i].draft && obj[i].draft->cut)) {
            if (!allow_cuts) c1_die("diagnostic cut plan requires --allow-cuts");
            if (stamp_out) c1_die("run cuts and stamps separately");
            if (!i) c1_die("first arm must include an uncut control");
        }
    }
    int dr = dr_any();
    char cname = case_of(cs);
    int soft = (cname != 'A');

    if (check_only) {
        validate_plan_and_case(cs);
        printf("CHECK_ONLY_OK tp=8 case=%c arms=%d draft=%d rot=%d warm=%d rounds=%d repeat=%d recv=%d half=%d stop=%d\n",
               cname, nobj, dr, rot, warm, rounds, rep, C1_RECV_BYTES, C1_HALF_BYTES, C1_STOP_OFF);
        return 0;
    }
    if (dry_mode) {
        if (tray == 0 || tray == 1) {
            /* 2-process dry mode over real TCP (--ip-a / --ip-b / --port) */
            validate_plan_and_case(cs);
            g_tray = tray;
            install_signal_handlers();
            alarm((unsigned)timeout_s);
            int fd = tcp_connect_pair(tray, ip_a, ip_b, port);
            if (fd < 0) return 2;
            int rc = dry_run_one_side(tray, fd, DRY_FAULT_NONE, -1, -1, -1);
            close(fd);
            if (rc == 0) printf("DRY_TCP_OK tray%d\n", tray);
            return rc;
        }
        return run_dry_suite(cs, cname, dr, rot, warm, rounds, rep);
    }

    /* ---- Live 2-tray 8-GPU TP8 run ---- */
    validate_plan_and_case(cs);
    g_tray = tray;
    install_signal_handlers();
    step1_mem_set_bounds(limit, &g_stop_sig);
    alarm((unsigned)timeout_s);

    if (tray == 0 && init_step == 0) init_step = pick_fresh_init_step();
    if (init_step != 0 && (init_step < 2 || init_step > 500000 || (init_step & 1))) {
        fprintf(stderr, "C1_FAIL --init-step must be even in [2, 500000] (got %d)\n", init_step);
        return 64;
    }

    mkdir(out, 0755);
    int tcp_fd = tcp_connect_pair(tray, ip_a, ip_b, port);
    if (tcp_fd < 0) return 2;
    fprintf(stderr, "[tray%d] TCP connected (%s <-> %s:%d)\n", tray, ip_a, ip_b, port);

    volatile int exit_rc = 0;
    static FILE *csv = NULL;
    static FILE *stamp_fp = NULL;
    static FabState fab;
    csv = NULL;
    stamp_fp = NULL;
    memset(&fab, 0, sizeof fab);
    fab.tray = tray;

    /* Install die hook BEFORE any fabric allocation so even c1_die() inside c1_tab/c1_weights
     * unwinds cleanly into ordered teardown (never _exit/exit with live imports). */
    c1_set_die_hook(on_c1_die);
    if (sigsetjmp(g_err_jmp, 1) != 0) {
        exit_rc = 2;
        goto teardown;
    }
    g_err_jmp_active = 1;
    if (stamp_out) {
        mkdir(stamp_out, 0755);
        char spath[1024];
        snprintf(spath, sizeof spath, "%s/stamps_tray%d.bin", stamp_out, tray);
        stamp_fp = fopen(spath, "wb");
        if (!stamp_fp) c1_die("open %s", spath);
    }

    /* Exchange handshake and synchronize init_step from tray 0 */
    HandshakeMsg htx = {
        .magic = TP8_MAGIC, .tray = tray, .cname = (int32_t)cname, .nobj = nobj,
        .dr = dr, .warm = warm, .rounds = rounds, .rep = rep, .rot = rot, .init_step = init_step
    };
    HandshakeMsg hrx;
    memset(&hrx, 0, sizeof hrx);
    if (tcp_exchange_try(tcp_fd, &htx, &hrx, sizeof htx, 0) != 0)
        c1_die("tray%d handshake TCP exchange failed", tray);
    if (hrx.magic != TP8_MAGIC || hrx.tray != (1 - tray))
        c1_die("tray%d bad peer handshake (magic=%08x tray=%d)", tray, hrx.magic, hrx.tray);
    if (hrx.cname != htx.cname || hrx.nobj != htx.nobj || hrx.dr != htx.dr ||
        hrx.warm != htx.warm || hrx.rounds != htx.rounds || hrx.rep != htx.rep || hrx.rot != htx.rot)
        c1_die("tray%d config mismatch vs peer tray", tray);
    if (tray == 1) {
        if (init_step != 0 && init_step != hrx.init_step)
            c1_die("tray1 --init-step %d != tray0 %d", init_step, hrx.init_step);
        init_step = hrx.init_step;
    }
    if (init_step < 2 || init_step > 500000 || (init_step & 1))
        c1_die("invalid synchronized init_step %d", init_step);

    char e[256] = "";
    for (int g = 0; g < NGPU_LOCAL; g++) {
        log_hip("BEFORE", tray, g, -1, "step1_runtime_init_scratch", -1, NULL);
        int irc = step1_runtime_init_scratch(g, 256, NULL, e, sizeof e);
        log_hip("AFTER ", tray, g, -1, "step1_runtime_init_scratch", irc, irc ? e : "ok");
        if (irc) c1_die("init gpu %d: %s", g, e);
    }
    fab.gpus_active = 1;
    log_hip("BEFORE", tray, -1, -1, "step1_enable_p2p(4)", -1, NULL);
    int prc = step1_enable_p2p(NGPU_LOCAL, e, sizeof e);
    log_hip("AFTER ", tray, -1, -1, "step1_enable_p2p(4)", prc, prc ? e : "ok");
    if (prc) c1_die("local p2p: %s", e);

    /* Allocate, export, exchange, and 16x-import Uncached fabric recv buffers (1 desc/importing GPU) */
    if (fab_init(&fab, tcp_fd) != 0) {
        exit_rc = 2;
        goto teardown;
    }
    for (int g = 0; g < NGPU_LOCAL; g++)
        step1_mem_register_dev(g, fab.va_local[g], fab.sz_local[g]);
    printf("TP8 tray%d fabric ready (ranks %d..%d, case %c, rot=%d, warm=%d, rounds=%d, repeat=%d, init_step=%d%s)\n",
           tray, tray * 4, tray * 4 + 3, cname, rot, warm, rounds, rep, init_step, dr ? ", draft=1" : "");
    for (int g = 0; g < NGPU_LOCAL; g++) {
        printf("tray%d gpu%d recv VAs: r0=%#llx r1=%#llx r2=%#llx r3=%#llx r4=%#llx r5=%#llx r6=%#llx r7=%#llx\n",
               tray, g,
               (unsigned long long)fab.recv_va[g][0], (unsigned long long)fab.recv_va[g][1],
               (unsigned long long)fab.recv_va[g][2], (unsigned long long)fab.recv_va[g][3],
               (unsigned long long)fab.recv_va[g][4], (unsigned long long)fab.recv_va[g][5],
               (unsigned long long)fab.recv_va[g][6], (unsigned long long)fab.recv_va[g][7]);
    }

    static C1State s[NGPU_LOCAL];
    memset(s, 0, sizeof s);
    int max_nl = 0;
    for (int i = 0; i < nobj; i++) if (obj[i].nl > max_nl) max_nl = obj[i].nl;

    for (int g = 0; g < NGPU_LOCAL; g++) {
        if (g_stop_sig) c1_die("tray%d stopped by signal %d during weight load", tray, (int)g_stop_sig);
        s[g].gpu = g;
        s[g].rank = tray * NGPU_LOCAL + g;
        s[g].kv4 = 1;
        c1_alloc_step_ext_recv(&s[g], (uint8_t *)fab.va_local[g], fab.sz_local[g]);
        c1_load_case(&s[g], cs);
        s[g].step = init_step;
        c1_weights(&s[g], md, max_nl, dr);
        /* Each local GPU gets its OWN 8-rank address table (wired to args.recv[0..3] + ATAB recv0..7) */
        for (int p = 0; p < NRANK; p++) s[g].peer_recv[p] = fab.recv_va[g][p];
        fprintf(stderr, "[tray%d rank %d gpu %d] weights + case ready (%.2f GB)\n",
                tray, s[g].rank, g, (double)s[g].total / (1024.0 * 1024.0 * 1024.0));
    }

    load_local(tray);
    int cur_nl = obj[0].nl, cur_ps = obj[0].ps, cur_nd = obj[0].draft ? obj[0].draft->nd : C1_NDR;
    int cur_dps = obj[0].draft ? obj[0].draft->ps : 0;
    for (int g = 0; g < NGPU_LOCAL; g++) {
        s[g].preshuf_attn = cur_ps;
        s[g].preshuf_draft = cur_dps;
        c1_fill(&s[g], cur_nl, cur_nd);
        s[g].args.rot = rot;
        if (c1_walk(&s[g], NULL)) c1_die("bad pointers on rank %d", s[g].rank);
    }

    /* All 8 ranks on both trays ready (recv zeroed, weights loaded, guards set) */
    uint32_t seq = 1;
    if (tcp_barrier_try(tcp_fd, seq++, 0) != 0) c1_die("tray%d pre-run barrier failed", tray);

    char csvp[4096];
    snprintf(csvp, sizeof csvp, "%s/runs_tray%d.csv", out, tray);
    csv = fopen(csvp, "w");
    if (!csv) c1_die("open %s", csvp);
    fprintf(csv, "label,round,rep,timed,step,max_gpu_us,r0_us,r1_us,r2_us,r3_us,r4_us,r5_us,r6_us,r7_us,ex1_skew_us,ex1_r0,ex1_r1,ex1_r2,ex1_r3,ex1_r4,ex1_r5,ex1_r6,ex1_r7,wall_us,hash0,hash1,hash2,hash3,hash4,hash5,hash6,hash7\n");

    int32_t first_mids[C1_TRD] = {0};
    const char *first_draft = NULL;
    int cur_obj = 0;

    for (int rd = 0; rd < warm + rounds; rd++) {
        if (g_stop_sig) c1_die("tray%d stopped by signal %d at round %d", tray, (int)g_stop_sig, rd);
        if (!(rd & 1)) {
            int32_t new_rounds = rounds;
            if (tray == 0 && rd + 2 < warm + rounds && now() - t00 > budget_s) {
                if (rd < warm + 4) c1_die("insufficient time for six timed rounds");
                new_rounds = rd + 2 - warm;
                printf("budget: limiting to %d timed rounds\n", new_rounds);
            }
            int32_t peer_rounds = new_rounds;
            if (tcp_exchange_try(tcp_fd, &new_rounds, &peer_rounds, sizeof new_rounds, 0) != 0)
                c1_die("tray%d rounds sync failed", tray);
            rounds = (tray == 0) ? new_rounds : peer_rounds;
        }
        for (int k = 0; k < nobj; k++) {
            int i = (rd & 1) ? (nobj - 1 - k) : k;
            Obj *o = &obj[i];
            Obj *d = o->draft;
            int nd = d ? d->nd : C1_NDR;
            int dps = d ? d->ps : 0;
            if (i != cur_obj) {
                for (int g = 0; g < NGPU_LOCAL; g++) {
                    c1_zero(&s[g], "cyc");
                    c1_zero(&s[g], "ypart");
                    c1_zero(&s[g], "qr8");
                    c1_zero(&s[g], "y8");
                    c1_zero(&s[g], "mid8");
                }
                cur_obj = i;
            }
            if (o->nl != cur_nl || o->ps != cur_ps || nd != cur_nd || dps != cur_dps) {
                for (int g = 0; g < NGPU_LOCAL; g++) {
                    s[g].preshuf_attn = o->ps;
                    s[g].preshuf_draft = dps;
                    c1_fill(&s[g], o->nl, nd);
                    s[g].args.rot = rot;
                    if (c1_walk(&s[g], NULL)) c1_die("bad pointers on rank %d", s[g].rank);
                }
                cur_nl = o->nl; cur_ps = o->ps; cur_nd = nd; cur_dps = dps;
            }

            for (int q = 0; q < rep; q++) {
                int check_guards = (o->runs == 0) || (rd == warm + rounds - 1 && q == rep - 1);
                double rus8[NRANK] = {0}, ex1_8[NRANK] = {0}, drus8[NRANK] = {0};
                double us = 0, ex1_skew = 0, dus = 0, wall8 = 0;
                uint64_t h8[NRANK] = {0}, dh8[NRANK] = {0};
                int32_t outtok8[NRANK][C1_ACTIVE];
                int32_t anc8[NRANK] = {0};
                int32_t v8_all[NRANK][3];
                int32_t mids8[NRANK][C1_TRD];
                memset(outtok8, 0, sizeof outtok8);
                memset(v8_all, 0, sizeof v8_all);
                memset(mids8, 0, sizeof mids8);
                int step = 0, dstep = 0;
                Obj *slow = NULL;

                do {
                    slow = NULL;
                    for (int g = 0; g < NGPU_LOCAL; g++) c1_reset(&s[g], cs);
                    step = (int)s[0].step - 1;
                    dstep = step + 1;

                    /* Pre-step reset barrier before launching target (+ queued draft) on both trays */
                    if (tcp_barrier_try(tcp_fd, seq++, 0) != 0)
                        c1_die("tray%d pre-step barrier failed", tray);

                    PairSyncMsg ptx, prx;
                    memset(&ptx, 0, sizeof ptx);
                    memset(&prx, 0, sizeof prx);
                    ptx.has_draft = (d != NULL) ? 1 : 0;
                    ptx.status = launch_gated_pair(s, o, d, tcp_fd, tray, limit,
                                                   &ptx.wall, ptx.rus, ptx.ex1, ptx.drus);
                    if (ptx.status == 0) {
                        if (d) {
                            for (int g = 0; g < NGPU_LOCAL; g++) {
                                if (s[g].step >= 1 << 20) c1_die("step number");
                                s[g].step++;
                            }
                        }
                        if (check_guards) {
                            for (int g = 0; g < NGPU_LOCAL; g++)
                                if (c1_guards(&s[g])) { ptx.status = -5; break; }
                        }
                        if (ptx.status == 0) {
                            if (!d) {
                                hash_outputs_local(s, o->label, step, ptx.h);
                            }
                            for (int g = 0; g < NGPU_LOCAL; g++) {
                                int32_t vd[3] = {-1, -1, -1};
                                int32_t ot[C1_ACTIVE] = {0};
                                int32_t an = -1;
                                /* verdict[3][8]: row k at offset k*32 bytes (req 0 is index 0 of each row) */
                                c1_get(&vd[0], c1_find(&s[g], "verdict"), 0, 4);
                                c1_get(&vd[1], c1_find(&s[g], "verdict"), 32, 4);
                                c1_get(&vd[2], c1_find(&s[g], "verdict"), 64, 4);
                                c1_get(ot, c1_find(&s[g], "outtok"), 0, sizeof ot);
                                c1_get(&an, c1_find(&s[g], "anc"), 0, 4);
                                memcpy(ptx.verdict[g], vd, sizeof vd);
                                memcpy(ptx.outtok[g], ot, sizeof ot);
                                ptx.anc[g] = an;
                                if (d) {
                                    /* Draft overwrote aRout; hash untouched target outputs (outh + tokens + verdict) */
                                    uint64_t th = 0xCBF29CE484222325ull;
                                    th = mix(th, s[g].outh, sizeof(C1Outputs));
                                    th = mix(th, ot, sizeof ot);
                                    th = mix(th, &an, sizeof an);
                                    th = mix(th, vd, sizeof vd);
                                    ptx.h[g] = th;
                                    if (!d->cut) {
                                        ptx.dh[g] = result_draft_rank(&s[g], d, dstep);
                                        c1_get(ptx.mids[g], c1_find(&s[g], "mids"), 0, sizeof ptx.mids[g]);
                                    }
                                }
                            }
                        }
                    }
                    if (tcp_exchange_try(tcp_fd, &ptx, &prx, sizeof ptx, 0) != 0)
                        c1_die("tray%d pair sync exchange failed", tray);
                    if (ptx.status != 0 || prx.status != 0)
                        c1_die("tray%d %s step %d failed (local=%d peer=%d)", tray, o->label, step, ptx.status, prx.status);

                    const int lb = tray * NGPU_LOCAL, rb = (1 - tray) * NGPU_LOCAL;
                    int32_t v8[NRANK];
                    for (int g = 0; g < NGPU_LOCAL; g++) {
                        rus8[lb + g]  = ptx.rus[g];  rus8[rb + g]  = prx.rus[g];
                        ex1_8[lb + g] = ptx.ex1[g];  ex1_8[rb + g] = prx.ex1[g];
                        drus8[lb + g] = ptx.drus[g]; drus8[rb + g] = prx.drus[g];
                        h8[lb + g]    = ptx.h[g];    h8[rb + g]    = prx.h[g];
                        dh8[lb + g]   = ptx.dh[g];   dh8[rb + g]   = prx.dh[g];
                        v8[lb + g]    = ptx.verdict[g][0]; v8[rb + g] = prx.verdict[g][0];
                        memcpy(v8_all[lb + g], ptx.verdict[g], sizeof ptx.verdict[g]);
                        memcpy(v8_all[rb + g], prx.verdict[g], sizeof prx.verdict[g]);
                        memcpy(outtok8[lb + g], ptx.outtok[g], sizeof ptx.outtok[g]);
                        memcpy(outtok8[rb + g], prx.outtok[g], sizeof prx.outtok[g]);
                        anc8[lb + g] = ptx.anc[g]; anc8[rb + g] = prx.anc[g];
                        if (d) {
                            memcpy(mids8[lb + g], ptx.mids[g], sizeof ptx.mids[g]);
                            memcpy(mids8[rb + g], prx.mids[g], sizeof prx.mids[g]);
                        }
                    }
                    if (!o->cut) {
                        for (int r = 0; r < NRANK; r++) {
                            if (v8[r] < 0 || v8[r] >= s[0].rows)
                                c1_die("%s r%d step %d: verdict row %d", o->label, r, step, v8[r]);
                            if (v8[r] != v8[0] || v8_all[r][1] != v8_all[0][1] || v8_all[r][2] != v8_all[0][2])
                                c1_die("%s step %d: verdict mismatch r0=[%d %d %d] r%d=[%d %d %d]",
                                       o->label, step, v8_all[0][0], v8_all[0][1], v8_all[0][2],
                                       r, v8_all[r][0], v8_all[r][1], v8_all[r][2]);
                            if (anc8[r] != anc8[0])
                                c1_die("%s step %d: target anc mismatch r0=%d r%d=%d", o->label, step, anc8[0], r, anc8[r]);
                            for (int kk = 0; kk < C1_ACTIVE; kk++) {
                                if (outtok8[r][kk] != outtok8[0][kk])
                                    c1_die("%s step %d: target outtok[%d] mismatch r0=%d r%d=%d",
                                           o->label, step, kk, outtok8[0][kk], r, outtok8[r][kk]);
                            }
                        }
                    }
                    us = 0.0; dus = 0.0;
                    double ex1_lo = ex1_8[0], ex1_hi = ex1_8[0];
                    for (int r = 0; r < NRANK; r++) {
                        if (rus8[r] > us) us = rus8[r];
                        if (drus8[r] > dus) dus = drus8[r];
                        if (ex1_8[r] < ex1_lo) ex1_lo = ex1_8[r];
                        if (ex1_8[r] > ex1_hi) ex1_hi = ex1_8[r];
                    }
                    ex1_skew = ex1_hi - ex1_lo;
                    wall8 = (ptx.wall > prx.wall) ? ptx.wall : prx.wall;

                    if (wall8 >= SLOW) {
                        slow = o;
                        if (slow->runs || slow->retried++)
                            c1_die("%s step %d slow: %.2f ms", slow->label, step, wall8 * 1e3);
                        if (tray == 0)
                            printf("slow first launch of %s: %.2f ms, retrying once\n", slow->label, wall8 * 1e3);
                    }
                } while (slow);

                if (o->runs == 0) {
                    memcpy(o->sum, h8, sizeof h8);
                    if (tray == 0) {
                        printf("first %-20s step %d gpu %.2f us [%.1f %.1f %.1f %.1f | %.1f %.1f %.1f %.1f] ex1_skew %.2f us [%.1f %.1f %.1f %.1f | %.1f %.1f %.1f %.1f] wall %.2f us outtok [%d %d %d %d %d %d] anc %d verdict [%d %d %d] hashes %016llx %016llx %016llx %016llx %016llx %016llx %016llx %016llx\n",
                               o->label, step, us,
                               rus8[0], rus8[1], rus8[2], rus8[3], rus8[4], rus8[5], rus8[6], rus8[7],
                               ex1_skew,
                               ex1_8[0], ex1_8[1], ex1_8[2], ex1_8[3], ex1_8[4], ex1_8[5], ex1_8[6], ex1_8[7],
                               wall8 * 1e6,
                               outtok8[0][0], outtok8[0][1], outtok8[0][2], outtok8[0][3], outtok8[0][4], outtok8[0][5],
                               anc8[0], v8_all[0][0], v8_all[0][1], v8_all[0][2],
                               (unsigned long long)h8[0], (unsigned long long)h8[1],
                               (unsigned long long)h8[2], (unsigned long long)h8[3],
                               (unsigned long long)h8[4], (unsigned long long)h8[5],
                               (unsigned long long)h8[6], (unsigned long long)h8[7]);
                    }
                    if (!soft && !o->cut) {
                        for (int j = 0; j < nobj; j++) {
                            if (j != i && !obj[j].cut && obj[j].runs > 0 &&
                                !strcmp(obj[j].prefix, o->prefix) && obj[j].ps == o->ps &&
                                memcmp(h8, obj[j].sum, sizeof h8) != 0)
                                c1_die("%s step %d differs from %s on case A", o->label, step, obj[j].label);
                        }
                    }
                } else if (memcmp(h8, o->sum, sizeof h8) != 0) {
                    if (!soft && !o->cut) c1_die("%s step %d outputs differ from first launch", o->label, step);
                    o->changed++;
                }
                o->runs++;
                int timed = (rd >= warm) && (rep == 1 || q > 0);
                if (timed) {
                    o->t[o->timed] = us;
                    o->w[o->timed] = wall8 * 1e6;
                    o->sk[o->timed] = ex1_skew;
                    o->timed++;
                    if (stamp_fp) {
                        for (int g = 0; g < NGPU_LOCAL; g++) {
                            C1StampRec srec;
                            memset(&srec, 0, sizeof srec);
                            srec.magic = C1_STAMP_MAGIC;
                            srec.version = C1_STAMP_VERSION;
                            srec.rank = (uint32_t)s[g].rank;
                            srec.round = (uint32_t)(rd - warm);
                            srec.arm = (uint32_t)i;
                            srec.rot = (uint32_t)rot;
                            srec.has_draft = (d != NULL) ? 1u : 0u;
                            srec.n_sites = C1_STAMP_SITES;
                            srec.gpu_us = rus8[s[g].rank];
                            srec.draft_us = drus8[s[g].rank];
                            srec.wall_us = wall8 * 1e6;
                            snprintf(srec.label, sizeof srec.label, "%s", o->label);
                            C1Buf *rb = c1_find(&s[g], "recv");
                            c1_get(srec.lite, rb, LITE_OFF, sizeof srec.lite);
                            c1_get(srec.exit64, c1_find(&s[g], "tcom"), EXIT_OFF, sizeof srec.exit64);
                            c1_get(srec.stamps, rb, C1_STAMP_OFF, C1_STAMP_BYTES);
                            if (fwrite(&srec, sizeof srec, 1, stamp_fp) != 1)
                                c1_die("write stamp record tray%d r%d", tray, s[g].rank);
                        }
                        fflush(stamp_fp);
                    }
                }
                fprintf(csv, "%s,%d,%d,%d,%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.1f,%016llx,%016llx,%016llx,%016llx,%016llx,%016llx,%016llx,%016llx\n",
                        o->label, rd, q, timed, step, us,
                        rus8[0], rus8[1], rus8[2], rus8[3], rus8[4], rus8[5], rus8[6], rus8[7],
                        ex1_skew,
                        ex1_8[0], ex1_8[1], ex1_8[2], ex1_8[3], ex1_8[4], ex1_8[5], ex1_8[6], ex1_8[7],
                        wall8 * 1e6,
                        (unsigned long long)h8[0], (unsigned long long)h8[1],
                        (unsigned long long)h8[2], (unsigned long long)h8[3],
                        (unsigned long long)h8[4], (unsigned long long)h8[5],
                        (unsigned long long)h8[6], (unsigned long long)h8[7]);

                if (d) {
                    /* Always compare draft tokens across ALL 8 ranks on EVERY step for uncut drafts. */
                    if (!d->cut) {
                        for (int r = 0; r < NRANK; r++) {
                            for (int kk = 0; kk < C1_TRD; kk++) {
                                if (mids8[r][kk] < 0 || mids8[r][kk] >= VR_TP8 * NRANK)
                                    c1_die("draft token out of range %s step %d r%d k%d=%d", d->label, dstep, r, kk, mids8[r][kk]);
                                if (mids8[r][kk] != mids8[0][kk])
                                    c1_die("draft token rank mismatch %s step %d r%d k%d=%d vs r0=%d",
                                           d->label, dstep, r, kk, mids8[r][kk], mids8[0][kk]);
                            }
                        }
                    }
                    if (d->runs == 0) {
                        if (!soft && !d->cut) {
                            if (!first_draft) {
                                first_draft = d->label;
                                memcpy(first_mids, mids8[0], sizeof first_mids);
                            }
                            for (int kk = 0; kk < C1_TRD; kk++) {
                                if (mids8[0][kk] != first_mids[kk])
                                    c1_die("case A draft token mismatch %s k%d=%d vs %s=%d",
                                           d->label, kk, mids8[0][kk], first_draft, first_mids[kk]);
                            }
                        }
                        memcpy(d->sum, dh8, sizeof dh8);
                        if (tray == 0) {
                            printf("first %-20s step %d draft gpu %.2f us [%.1f %.1f %.1f %.1f | %.1f %.1f %.1f %.1f] mids [%d %d %d %d %d] (8/8 agree) hashes %016llx %016llx %016llx %016llx %016llx %016llx %016llx %016llx\n",
                                   d->label, dstep, dus,
                                   drus8[0], drus8[1], drus8[2], drus8[3], drus8[4], drus8[5], drus8[6], drus8[7],
                                   mids8[0][0], mids8[0][1], mids8[0][2], mids8[0][3], mids8[0][4],
                                   (unsigned long long)dh8[0], (unsigned long long)dh8[1],
                                   (unsigned long long)dh8[2], (unsigned long long)dh8[3],
                                   (unsigned long long)dh8[4], (unsigned long long)dh8[5],
                                   (unsigned long long)dh8[6], (unsigned long long)dh8[7]);
                        }
                        if (!soft && !d->cut) {
                            for (int j = 0; j < nobj; j++) {
                                if (j != i && obj[j].draft && !obj[j].draft->cut && obj[j].draft->runs > 0 &&
                                    !strcmp(obj[j].prefix, o->prefix) &&
                                    !strcmp(obj[j].draft->prefix, d->prefix) &&
                                    obj[j].draft->ps == d->ps &&
                                    memcmp(dh8, obj[j].draft->sum, sizeof dh8) != 0)
                                    c1_die("%s step %d differs from %s on case A", d->label, dstep, obj[j].draft->label);
                            }
                        }
                    } else if (memcmp(dh8, d->sum, sizeof dh8) != 0) {
                        if (!soft && !d->cut) c1_die("%s step %d outputs differ from first launch", d->label, dstep);
                        d->changed++;
                    }
                    d->runs++;
                    if (timed) {
                        d->t[d->timed] = dus;
                        d->w[d->timed] = dus;
                        d->timed++;
                    }
                    fprintf(csv, "%s,%d,%d,%d,%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,,,,,,,,,,%.1f,%016llx,%016llx,%016llx,%016llx,%016llx,%016llx,%016llx,%016llx\n",
                            d->label, rd, q, timed, dstep, dus,
                            drus8[0], drus8[1], drus8[2], drus8[3], drus8[4], drus8[5], drus8[6], drus8[7],
                            wall8 * 1e6,
                            (unsigned long long)dh8[0], (unsigned long long)dh8[1],
                            (unsigned long long)dh8[2], (unsigned long long)dh8[3],
                            (unsigned long long)dh8[4], (unsigned long long)dh8[5],
                            (unsigned long long)dh8[6], (unsigned long long)dh8[7]);
                }
            }
        }
        fflush(csv);
    }
    if (fclose(csv)) { csv = NULL; c1_die("write %s", csvp); }
    csv = NULL;

    if (dcyc && tray == 0) {
        static uint8_t cbuf[131072];
        C1Buf *cb = c1_find(&s[0], "cyc");
        c1_get(cbuf, cb, 0, sizeof cbuf);
        FILE *cf = fopen(dcyc, "wb");
        if (cf) { fwrite(cbuf, 1, sizeof cbuf, cf); fclose(cf); }
    }

    int per = (rep == 1) ? 1 : (rep - 1);
    for (int i = nobj; i--; ) {
        for (int rd = 0; rd < rounds; rd++) {
            double v[2];
            for (int z = 0; z < 2; z++) {
                double *x = (double *)malloc((size_t)per * sizeof *x);
                if (!x) c1_die("host memory");
                memcpy(x, obj[z ? 0 : i].t + rd * per, (size_t)per * sizeof *x);
                qsort(x, (size_t)per, sizeof *x, dbl);
                v[z] = (x[per / 2] + x[(per - 1) / 2]) / 2.0;
                free(x);
            }
            obj[i].d[rd] = v[0] - v[1];
            if (obj[i].draft && obj[0].draft) {
                double dv[2];
                for (int z = 0; z < 2; z++) {
                    double *x = (double *)malloc((size_t)per * sizeof *x);
                    if (!x) c1_die("host memory");
                    memcpy(x, (z ? obj[0].draft : obj[i].draft)->w + rd * per, (size_t)per * sizeof *x);
                    qsort(x, (size_t)per, sizeof *x, dbl);
                    dv[z] = (x[per / 2] + x[(per - 1) / 2]) / 2.0;
                    free(x);
                }
                obj[i].draft->d[rd] = dv[0] - dv[1];
            }
        }
    }

    if (tray == 0) {
        printf("\n%-20s %3s %5s %9s %9s %9s %9s | %9s %9s %9s | %9s %9s | %s\n",
               "object", "nl", "timed", "min", "q1", "median", "q3", "vs_ctl", "q1", "q3", "ex1_skew", "wall_med",
               soft ? "changed" : "outputs");
        for (int i = 0; i < nobj; i++) {
            Obj *o = &obj[i];
            int n = o->timed;
            qsort(o->t, (size_t)n, sizeof(double), dbl);
            qsort(o->w, (size_t)n, sizeof(double), dbl);
            qsort(o->sk, (size_t)n, sizeof(double), dbl);
            qsort(o->d, (size_t)rounds, sizeof(double), dbl);
            double med = (o->t[n / 2] + o->t[(n - 1) / 2]) / 2.0;
            double wmed = (o->w[n / 2] + o->w[(n - 1) / 2]) / 2.0;
            double skmed = (o->sk[n / 2] + o->sk[(n - 1) / 2]) / 2.0;
            double dmed = (o->d[rounds / 2] + o->d[(rounds - 1) / 2]) / 2.0;
            char note[64];
            if (soft) snprintf(note, sizeof note, "%d of %d%s", o->changed, o->runs, i ? "" : ", control");
            else if (!i) snprintf(note, sizeof note, "control");
            else if (memcmp(o->sum, obj[0].sum, sizeof o->sum) == 0) snprintf(note, sizeof note, "same as control (8/8 ranks)");
            else snprintf(note, sizeof note, "DIFFERENT from control");
            printf("%-20s %3d %5d %9.2f %9.2f %9.2f %9.2f | %+9.2f %+9.2f %+9.2f | %9.2f %9.2f | %s\n",
                   o->label, o->nl, n, o->t[0], o->t[n / 4], med, o->t[3 * n / 4],
                   dmed, o->d[rounds / 4], o->d[3 * rounds / 4], skmed, wmed, note);
        }
        if (dr) {
            printf("\n%-20s %3s %5s %9s %9s %9s %9s | %9s %9s %9s | %s\n",
                   "draft", "nd", "timed", "gpu_min", "gpu_q1", "gpu_med", "gpu_q3", "vs_ctl", "q1", "q3",
                   soft ? "changed" : "outputs (queued behind target, GPU event elapsed)");
            for (int i = 0; i < nobj; i++) {
                Obj *d = obj[i].draft;
                if (!d) continue;
                int n = d->timed;
                qsort(d->w, (size_t)n, sizeof(double), dbl);
                qsort(d->d, (size_t)rounds, sizeof(double), dbl);
                double wmed = (d->w[n / 2] + d->w[(n - 1) / 2]) / 2.0;
                double dmed = (d->d[rounds / 2] + d->d[(rounds - 1) / 2]) / 2.0;
                char note[64];
                if (soft) snprintf(note, sizeof note, "%d of %d%s", d->changed, d->runs, i ? "" : ", control");
                else if (!i) snprintf(note, sizeof note, "control");
                else if (memcmp(d->sum, obj[0].draft->sum, sizeof d->sum) == 0) snprintf(note, sizeof note, "same as control (8/8 ranks)");
                else snprintf(note, sizeof note, "DIFFERENT from control");
                printf("%-20s %3d %5d %9.2f %9.2f %9.2f %9.2f | %+9.2f %+9.2f %+9.2f | %s\n",
                       d->label, d->nd, n, d->w[0], d->w[n / 4], wmed, d->w[3 * n / 4],
                       dmed, d->d[rounds / 4], d->d[3 * rounds / 4], note);
            }
        }
    }

teardown:
    g_err_jmp_active = 0;
    c1_set_die_hook(NULL);
    alarm(0);
    if (csv) { fclose(csv); csv = NULL; }
    if (stamp_fp) { fclose(stamp_fp); stamp_fp = NULL; }
    int cleanup_ok = fab_teardown(&fab, tcp_fd, exit_rc);
    if (!cleanup_ok && exit_rc == 0) exit_rc = 3;
    if (tcp_fd >= 0) close(tcp_fd);
    if (exit_rc == 0) {
        printf("tray%d whole time %.1f s, %d rounds timed (rot=%d)\nC1_DONE\n", tray, now() - t00, rounds, rot);
    }
    return exit_rc;
}
