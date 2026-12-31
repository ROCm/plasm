/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* M2 single-launch step HIP loader, c1_mem.h memory & non-blocking launch API,
 * XNACK/scratch checks, and cluster launcher (gfx1250).
 */
#define _POSIX_C_SOURCE 200809L
#include "step1_launch.h"
#include "c1_mem.h"

#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#ifndef __HIP_PLATFORM_AMD__
#define __HIP_PLATFORM_AMD__ 1
#endif
#include <hip/hip_runtime_api.h>

#ifdef __cplusplus
#define STEP1_STATIC_ASSERT(x, msg) static_assert((x), msg)
#else
#define STEP1_STATIC_ASSERT(x, msg) _Static_assert((x), msg)
#endif

/* Verify C1Args layout matches the 11 kernel arguments in ref_c1_a / loopback .hsaco */
STEP1_STATIC_ASSERT(offsetof(C1Args, recv)  == 0,  "C1Args.recv offset");
STEP1_STATIC_ASSERT(offsetof(C1Args, cnt)   == 32, "C1Args.cnt offset");
STEP1_STATIC_ASSERT(offsetof(C1Args, scale) == 40, "C1Args.scale offset");
STEP1_STATIC_ASSERT(offsetof(C1Args, fp)    == 48, "C1Args.fp offset");
STEP1_STATIC_ASSERT(offsetof(C1Args, tp)    == 56, "C1Args.tp offset");
STEP1_STATIC_ASSERT(offsetof(C1Args, lo)    == 64, "C1Args.lo offset");
STEP1_STATIC_ASSERT(offsetof(C1Args, hi)    == 68, "C1Args.hi offset");
STEP1_STATIC_ASSERT(offsetof(C1Args, rot)   == 72, "C1Args.rot offset");
STEP1_STATIC_ASSERT((unsigned)C1_ARG_BYTES == (unsigned)STEP1_REF_C1_KA_BYTES, "C1_ARG_BYTES == 76");

/* ---- diagnostics ---- */
static int set_err(char *err, size_t err_sz, const char *fmt, ...) {
    if (err && err_sz > 0) {
        va_list ap;
        va_start(ap, fmt);
        vsnprintf(err, err_sz, fmt, ap);
        va_end(ap);
    }
    return -1;
}

/* ---- minimal standalone SHA-256 (FIPS 180-4) ---- */
static const uint32_t S256_K[64] = {
    0x428a2f98u, 0x71374491u, 0xb5c0fbcfu, 0xe9b5dba5u, 0x3956c25bu, 0x59f111f1u, 0x923f82a4u, 0xab1c5ed5u,
    0xd807aa98u, 0x12835b01u, 0x243185beu, 0x550c7dc3u, 0x72be5d74u, 0x80deb1feu, 0x9bdc06a7u, 0xc19bf174u,
    0xe49b69c1u, 0xefbe4786u, 0x0fc19dc6u, 0x240ca1ccu, 0x2de92c6fu, 0x4a7484aau, 0x5cb0a9dcu, 0x76f988dau,
    0x983e5152u, 0xa831c66du, 0xb00327c8u, 0xbf597fc7u, 0xc6e00bf3u, 0xd5a79147u, 0x06ca6351u, 0x14292967u,
    0x27b70a85u, 0x2e1b2138u, 0x4d2c6dfcu, 0x53380d13u, 0x650a7354u, 0x766a0abbu, 0x81c2c92eu, 0x92722c85u,
    0xa2bfe8a1u, 0xa81a664bu, 0xc24b8b70u, 0xc76c51a3u, 0xd192e819u, 0xd6990624u, 0xf40e3585u, 0x106aa070u,
    0x19a4c116u, 0x1e376c08u, 0x2748774cu, 0x34b0bcb5u, 0x391c0cb3u, 0x4ed8aa4au, 0x5b9cca4fu, 0x682e6ff3u,
    0x748f82eeu, 0x78a5636fu, 0x84c87814u, 0x8cc70208u, 0x90befffau, 0xa4506cebu, 0xbef9a3f7u, 0xc67178f2u
};

static inline uint32_t rotr32(uint32_t x, uint32_t n) { return (x >> n) | (x << (32u - n)); }

static void sha256_block(uint32_t h[8], const uint8_t b[64]) {
    uint32_t w[64];
    for (int i = 0; i < 16; ++i)
        w[i] = ((uint32_t)b[4 * i] << 24) | ((uint32_t)b[4 * i + 1] << 16) |
               ((uint32_t)b[4 * i + 2] << 8) | (uint32_t)b[4 * i + 3];
    for (int i = 16; i < 64; ++i) {
        uint32_t s0 = rotr32(w[i - 15], 7) ^ rotr32(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = rotr32(w[i - 2], 17) ^ rotr32(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a = h[0], b_ = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], k = h[7];
    for (int i = 0; i < 64; ++i) {
        uint32_t S1 = rotr32(e, 6) ^ rotr32(e, 11) ^ rotr32(e, 25);
        uint32_t ch = (e & f) ^ ((~e) & g);
        uint32_t t1 = k + S1 + ch + S256_K[i] + w[i];
        uint32_t S0 = rotr32(a, 2) ^ rotr32(a, 13) ^ rotr32(a, 22);
        uint32_t maj = (a & b_) ^ (a & c) ^ (b_ & c);
        uint32_t t2 = S0 + maj;
        k = g; g = f; f = e; e = d + t1;
        d = c; c = b_; b_ = a; a = t1 + t2;
    }
    h[0] += a; h[1] += b_; h[2] += c; h[3] += d;
    h[4] += e; h[5] += f; h[6] += g; h[7] += k;
}

static void sha256_buf(const uint8_t *data, size_t len, uint8_t out[32]) {
    uint32_t h[8] = {
        0x6a09e667u, 0xbb67ae85u, 0x3c6ef372u, 0xa54ff53au,
        0x510e527fu, 0x9b05688cu, 0x1f83d9abu, 0x5be0cd19u
    };
    size_t i = 0;
    while (i + 64 <= len) { sha256_block(h, data + i); i += 64; }
    uint8_t tail[128];
    memset(tail, 0, sizeof(tail));
    size_t rem = len - i;
    if (rem) memcpy(tail, data + i, rem);
    tail[rem] = 0x80u;
    size_t blocks = (rem + 9 <= 64) ? 1 : 2;
    uint64_t bits = (uint64_t)len * 8ull;
    for (int j = 0; j < 8; ++j)
        tail[blocks * 64 - 1 - j] = (uint8_t)(bits >> (8 * j));
    sha256_block(h, tail);
    if (blocks == 2) sha256_block(h, tail + 64);
    for (int j = 0; j < 8; ++j) {
        out[4 * j + 0] = (uint8_t)(h[j] >> 24);
        out[4 * j + 1] = (uint8_t)(h[j] >> 16);
        out[4 * j + 2] = (uint8_t)(h[j] >> 8);
        out[4 * j + 3] = (uint8_t)(h[j]);
    }
}

/* ---- little-endian readers ---- */
static inline uint16_t rd16(const uint8_t *p) { uint16_t v; memcpy(&v, p, 2); return v; }
static inline uint32_t rd32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static inline uint64_t rd64(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return v; }
static inline int64_t  rds64(const uint8_t *p) { int64_t v; memcpy(&v, p, 8); return v; }

/* ---- allocation tracker so step1_mem_free dispatches hipFree vs hipHostFree ---- */
typedef enum {
    STEP1_ALLOC_DEV  = 1,
    STEP1_ALLOC_HOST = 2
} Step1AllocKind;

typedef struct {
    void          *ptr;
    Step1AllocKind kind;
} Step1AllocEntry;

static pthread_mutex_t  g_mem_mtx = PTHREAD_MUTEX_INITIALIZER;
static Step1AllocEntry *g_allocs = NULL;
static size_t           g_alloc_count = 0;
static size_t           g_alloc_cap = 0;

/* Host ELF code-object buffers passed to hipModuleLoadData are retained until process exit. */
typedef struct {
    void  *buf;
    size_t bytes;
} Step1CodeBuf;

static Step1CodeBuf *g_code_bufs = NULL;
static size_t        g_code_buf_count = 0;
static size_t        g_code_buf_cap = 0;

static int code_buf_reserve(void) {
    pthread_mutex_lock(&g_mem_mtx);
    int rc = 0;
    if (g_code_buf_count == g_code_buf_cap) {
        size_t ncap = g_code_buf_cap ? g_code_buf_cap * 2u : 32u;
        if (ncap < g_code_buf_cap || ncap > SIZE_MAX / sizeof(Step1CodeBuf)) {
            rc = -1;
        } else {
            Step1CodeBuf *nv = (Step1CodeBuf *)realloc(g_code_bufs, ncap * sizeof(Step1CodeBuf));
            if (!nv) rc = -1;
            else { g_code_bufs = nv; g_code_buf_cap = ncap; }
        }
    }
    pthread_mutex_unlock(&g_mem_mtx);
    return rc;
}

static void code_buf_retain(void *buf, size_t bytes) {
    pthread_mutex_lock(&g_mem_mtx);
    if (g_code_buf_count < g_code_buf_cap) {
        g_code_bufs[g_code_buf_count].buf = buf;
        g_code_bufs[g_code_buf_count].bytes = bytes;
        g_code_buf_count++;
    }
    pthread_mutex_unlock(&g_mem_mtx);
}

static int alloc_track_add(void *ptr, Step1AllocKind kind) {
    if (g_alloc_count == g_alloc_cap) {
        size_t ncap = g_alloc_cap ? g_alloc_cap * 2u : 64u;
        if (ncap < g_alloc_cap || ncap > SIZE_MAX / sizeof(Step1AllocEntry))
            return -1;
        Step1AllocEntry *nv = (Step1AllocEntry *)realloc(g_allocs, ncap * sizeof(Step1AllocEntry));
        if (!nv) return -1;
        g_allocs = nv;
        g_alloc_cap = ncap;
    }
    g_allocs[g_alloc_count].ptr = ptr;
    g_allocs[g_alloc_count].kind = kind;
    g_alloc_count++;
    return 0;
}

static int alloc_track_take(void *ptr, Step1AllocKind *kind_out) {
    for (size_t i = 0; i < g_alloc_count; ++i) {
        if (g_allocs[i].ptr == ptr) {
            *kind_out = g_allocs[i].kind;
            g_alloc_count--;
            if (i < g_alloc_count)
                g_allocs[i] = g_allocs[g_alloc_count];
            if (g_alloc_count == 0) {
                free(g_allocs);
                g_allocs = NULL;
                g_alloc_cap = 0;
            }
            return 1;
        }
    }
    return 0;
}

/* ---- runtime state (up to 4 GPUs per tray) ---- */
enum { STEP1_MAX_GPUS = 4, STEP1_STAGE_BYTES = (4u << 20) };
static int         g_initialized[STEP1_MAX_GPUS] = {0};
static uint32_t    g_scratch_bpl[STEP1_MAX_GPUS] = {0};
static int         g_in_flight[STEP1_MAX_GPUS] = {0};
static int         g_pair_active[STEP1_MAX_GPUS] = {0};
static int         g_faulted = 0; /* terminal latch: set on post-submit event failure or launch/poll error */
static hipStream_t g_stream[STEP1_MAX_GPUS] = {NULL};
static hipStream_t g_ctrl_stream[STEP1_MAX_GPUS] = {NULL};
static hipEvent_t  g_tgt_event[STEP1_MAX_GPUS] = {NULL};
static hipEvent_t  g_done_event[STEP1_MAX_GPUS] = {NULL};
static hipEvent_t  g_mem_event[STEP1_MAX_GPUS] = {NULL};
static uint8_t    *g_stage[STEP1_MAX_GPUS] = {NULL}; /* per-GPU coherent pinned host staging buffer */
static double      g_mem_timeout_s = 15.0;
static const volatile sig_atomic_t *g_mem_stop_sig = NULL;
typedef struct { uintptr_t lo, hi; int gpu; } Step1DevRange;
static Step1DevRange g_dev_ranges[16];
static int           g_n_dev_ranges = 0;

static double mono_now_s(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + 1e-9 * (double)ts.tv_nsec;
}

void step1_mem_set_bounds(double timeout_s, const volatile sig_atomic_t *stop_sig) {
    if (timeout_s > 0.0) g_mem_timeout_s = timeout_s;
    g_mem_stop_sig = stop_sig;
}

void step1_mem_register_dev(int gpu, const void *dev, size_t bytes) {
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !dev || !bytes) return;
    uintptr_t lo = (uintptr_t)dev;
    uintptr_t hi = lo + bytes;
    for (int i = 0; i < g_n_dev_ranges; ++i) {
        if (g_dev_ranges[i].lo == lo && g_dev_ranges[i].hi == hi) {
            g_dev_ranges[i].gpu = gpu;
            return;
        }
    }
    if (g_n_dev_ranges < 16) {
        g_dev_ranges[g_n_dev_ranges].lo = lo;
        g_dev_ranges[g_n_dev_ranges].hi = hi;
        g_dev_ranges[g_n_dev_ranges].gpu = gpu;
        g_n_dev_ranges++;
    }
}

static hipError_t wait_ctrl_stream_bounded(int gpu, const char *op) {
    hipError_t he = hipEventRecord(g_mem_event[gpu], g_ctrl_stream[gpu]);
    if (he != hipSuccess) {
        g_faulted = 1;
        return he;
    }
    const double t0 = mono_now_s();
    for (;;) {
        he = hipEventQuery(g_mem_event[gpu]);
        if (he == hipSuccess) return hipSuccess;
        if (he != hipErrorNotReady) {
            g_faulted = 1;
            return he;
        }
        if (g_mem_stop_sig && *g_mem_stop_sig) {
            g_faulted = 1;
            fprintf(stderr, "[%s] STOP signal %d while waiting gpu=%d after %.3f s\n",
                    op, (int)*g_mem_stop_sig, gpu, mono_now_s() - t0);
            return hipErrorNotReady;
        }
        const double el = mono_now_s() - t0;
        if (el > g_mem_timeout_s) {
            g_faulted = 1;
            fprintf(stderr, "[%s] TIMEOUT gpu=%d after %.3f s (limit %.1f s)\n",
                    op, gpu, el, g_mem_timeout_s);
            return hipErrorNotReady;
        }
        if (el > 0.05) {
            struct timespec sl = {0, 500000L};
            nanosleep(&sl, NULL);
        }
    }
}
static uint64_t   *g_ctrl_pin[STEP1_MAX_GPUS] = {NULL}; /* per-GPU pinned host word for gate/STOP writes */

static int any_initialized(void) {
    for (int i = 0; i < STEP1_MAX_GPUS; i++) if (g_initialized[i]) return 1;
    return 0;
}
static int any_in_flight(void) {
    for (int i = 0; i < STEP1_MAX_GPUS; i++) if (g_in_flight[i]) return 1;
    return 0;
}

static int read_amdgpu_noretry(int *val_out) {
    FILE *f = fopen("/sys/module/amdgpu/parameters/noretry", "r");
    if (!f) return -1;
    int v = 0;
    int ok = (fscanf(f, "%d", &v) == 1);
    fclose(f);
    if (!ok) return -1;
    *val_out = v;
    return 0;
}

int step1_calc_scratch_cfg(uint64_t scratch_va, uint32_t bytes_per_lane,
                           uint32_t num_cus, uint32_t max_waves_per_cu,
                           uint32_t num_ses, uint32_t num_xccs,
                           Step1ScratchInfo *out) {
    if (!out || !num_cus || !max_waves_per_cu || !num_ses || !num_xccs) return -1;
    if (num_cus % num_ses != 0) return -1;
    memset(out, 0, sizeof(*out));
    out->scratch_va = scratch_va;
    out->bytes_per_lane = bytes_per_lane;
    out->num_xccs = num_xccs;
    out->num_ses = num_ses;
    if (bytes_per_lane == 0) return 0;

    /* GFX1250 ROCr formula (verified against libhsa-runtime64 InitScratchSRD):
     *   wavesize_bytes    = align_up(bytes_per_lane * 64, 256)
     *   wavesize_granules = wavesize_bytes / 256  (bits [29:12] & 0x3ffff000)
     *   waves_per_se      = (num_cus / num_ses) * max_waves_per_cu (bits [11:0] & 0xfff)
     *   scratch_bytes     = waves_per_se * num_ses * wavesize_bytes
     *   SRD word0         = lo32(scratch_va)
     *   SRD word1         = hi16(scratch_va) | 0x40000000  (GFX11/12 SWIZZLE_ENABLE)
     *   SRD word2         = scratch_bytes / num_xccs
     *   SRD word3         = 0x20814fac
     */
    const uint64_t wave_bytes = (((uint64_t)bytes_per_lane * 64ull) + 255ull) & ~255ull;
    const uint64_t granules = wave_bytes / 256ull;
    const uint64_t waves_per_se = (uint64_t)(num_cus / num_ses) * (uint64_t)max_waves_per_cu;
    if (granules == 0 || granules > 0x3ffffull || waves_per_se == 0 || waves_per_se > 0xfffull)
        return -1;
    const uint64_t total_bytes = waves_per_se * (uint64_t)num_ses * wave_bytes;
    if (total_bytes / num_xccs > 0xffffffffull) return -1;

    out->scratch_bytes = total_bytes;
    out->waves_per_se = (uint32_t)waves_per_se;
    out->wavesize_granules = (uint32_t)granules;
    out->compute_tmpring = (((uint32_t)granules << 12) & 0x3ffff000u) | ((uint32_t)waves_per_se & 0xfffu);
    out->srd[0] = (uint32_t)(scratch_va & 0xffffffffu);
    out->srd[1] = (uint32_t)((scratch_va >> 32) & 0xffffu) | 0x40000000u;
    out->srd[2] = (uint32_t)(total_bytes / num_xccs);
    out->srd[3] = 0x20814facu;
    return 0;
}

int step1_runtime_init_scratch(int gpu, uint32_t max_bytes_per_lane,
                               Step1ScratchInfo *info_out, char *err, size_t err_sz) {
    if (g_faulted)
        return set_err(err, err_sz, "runtime is in terminal faulted state; process must exit");
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS)
        return set_err(err, err_sz, "expected gpu in 0..%d (got %d)", STEP1_MAX_GPUS - 1, gpu);
    if (g_in_flight[gpu])
        return set_err(err, err_sz, "cannot re-initialize runtime while a launch is in flight");

    /* XNACK safety: step objects are built with xnack-off codegen (no s_wait_xcnt on address clobber). */
    const char *xn = getenv("HSA_XNACK");
    if (xn && *xn && strcmp(xn, "0") != 0)
        return set_err(err, err_sz, "HSA_XNACK=%s refused: must be unset or 0 for xnack-off step kernel", xn);

    int noretry = 0;
    if (read_amdgpu_noretry(&noretry) != 0)
        return set_err(err, err_sz, "cannot read /sys/module/amdgpu/parameters/noretry");
    if (noretry == 0)
        return set_err(err, err_sz, "amdgpu noretry=0 (fault retry enabled): unsafe for xnack-off step kernel");

    const uint32_t bpl = max_bytes_per_lane ? max_bytes_per_lane : (uint32_t)STEP1_SCRATCH_DEFAULT_BPL;
    Step1ScratchInfo info;
    if (step1_calc_scratch_cfg(0, bpl, 256u, 64u, 16u, 8u, &info) != 0)
        return set_err(err, err_sz, "invalid scratch_per_lane %u", bpl);

    hipError_t he = hipInit(0);
    if (he != hipSuccess)
        return set_err(err, err_sz, "hipInit failed: %s", hipGetErrorString(he));
    int ndev = 0;
    he = hipGetDeviceCount(&ndev);
    if (he != hipSuccess || ndev <= gpu)
        return set_err(err, err_sz, "expected >%d visible GPUs, got %d (%s)",
                       gpu, ndev, hipGetErrorString(he));
    hipDeviceProp_t prop;
    memset(&prop, 0, sizeof(prop));
    he = hipGetDeviceProperties(&prop, gpu);
    if (he != hipSuccess)
        return set_err(err, err_sz, "hipGetDeviceProperties(%d) failed: %s", gpu, hipGetErrorString(he));
    if (strncmp(prop.gcnArchName, "gfx1250", 7) != 0)
        return set_err(err, err_sz, "expected gfx1250, got %s", prop.gcnArchName);
    if (strstr(prop.gcnArchName, "xnack+") != NULL)
        return set_err(err, err_sz, "device reports %s (xnack+ refused)", prop.gcnArchName);
    he = hipSetDevice(gpu);
    if (he != hipSuccess)
        return set_err(err, err_sz, "hipSetDevice(%d) failed: %s", gpu, hipGetErrorString(he));

    if (!g_stream[gpu]) {
        he = hipStreamCreateWithFlags(&g_stream[gpu], hipStreamNonBlocking);
        if (he != hipSuccess)
            return set_err(err, err_sz, "hipStreamCreateWithFlags(%d) failed: %s", gpu, hipGetErrorString(he));
    }
    if (!g_ctrl_stream[gpu]) {
        he = hipStreamCreateWithFlags(&g_ctrl_stream[gpu], hipStreamNonBlocking);
        if (he != hipSuccess)
            return set_err(err, err_sz, "hipStreamCreateWithFlags(ctrl %d) failed: %s", gpu, hipGetErrorString(he));
    }
    if (!g_tgt_event[gpu]) {
        he = hipEventCreateWithFlags(&g_tgt_event[gpu], hipEventDefault);
        if (he != hipSuccess)
            return set_err(err, err_sz, "hipEventCreateWithFlags(tgt %d) failed: %s", gpu, hipGetErrorString(he));
    }
    if (!g_done_event[gpu]) {
        he = hipEventCreateWithFlags(&g_done_event[gpu], hipEventDefault);
        if (he != hipSuccess) {
            return set_err(err, err_sz, "hipEventCreateWithFlags(%d) failed: %s", gpu, hipGetErrorString(he));
        }
    }
    if (!g_mem_event[gpu]) {
        he = hipEventCreateWithFlags(&g_mem_event[gpu], hipEventDisableTiming);
        if (he != hipSuccess) {
            return set_err(err, err_sz, "hipEventCreateWithFlags(mem %d) failed: %s", gpu, hipGetErrorString(he));
        }
    }
    if (!g_stage[gpu]) {
        void *sp = NULL;
        he = hipHostMalloc(&sp, STEP1_STAGE_BYTES,
                           hipHostMallocCoherent | hipHostMallocMapped | hipHostMallocPortable);
        if (he != hipSuccess || !sp) {
            return set_err(err, err_sz, "hipHostMalloc(stage %u B, gpu %d) failed: %s",
                           (unsigned)STEP1_STAGE_BYTES, gpu, hipGetErrorString(he));
        }
        g_stage[gpu] = (uint8_t *)sp;
    }
    if (!g_ctrl_pin[gpu]) {
        void *cp = NULL;
        he = hipHostMalloc(&cp, 4096u,
                           hipHostMallocCoherent | hipHostMallocMapped | hipHostMallocPortable);
        if (he != hipSuccess || !cp) {
            return set_err(err, err_sz, "hipHostMalloc(ctrl_pin, gpu %d) failed: %s",
                           gpu, hipGetErrorString(he));
        }
        memset(cp, 0, 4096u);
        g_ctrl_pin[gpu] = (uint64_t *)cp;
    }

    g_initialized[gpu] = 1;
    g_scratch_bpl[gpu] = bpl;
    g_in_flight[gpu] = 0;
    g_pair_active[gpu] = 0;
    if (info_out) *info_out = info;
    return 0;
}

int step1_enable_p2p(int ngpu, char *err, size_t err_sz) {
    if (ngpu < 1 || ngpu > STEP1_MAX_GPUS)
        return set_err(err, err_sz, "invalid ngpu %d", ngpu);
    for (int r = 0; r < ngpu; r++) {
        hipError_t he = hipSetDevice(r);
        if (he != hipSuccess)
            return set_err(err, err_sz, "hipSetDevice(%d) failed: %s", r, hipGetErrorString(he));
        for (int p = 0; p < ngpu; p++) {
            if (p == r) continue;
            int can = 0;
            he = hipDeviceCanAccessPeer(&can, r, p);
            if (he != hipSuccess || !can)
                return set_err(err, err_sz, "GPU %d cannot access peer GPU %d (can=%d, %s)", r, p, can, hipGetErrorString(he));
            he = hipDeviceEnablePeerAccess(p, 0);
            if (he != hipSuccess && he != hipErrorPeerAccessAlreadyEnabled)
                return set_err(err, err_sz, "hipDeviceEnablePeerAccess(%d->%d) failed: %s", r, p, hipGetErrorString(he));
            if (he == hipErrorPeerAccessAlreadyEnabled) (void)hipGetLastError();
        }
    }
    return 0;
}

void step1_runtime_fini(void) {
    if (g_faulted || any_in_flight())
        return;
    for (int g = 0; g < STEP1_MAX_GPUS; g++) {
        if (!g_initialized[g]) continue;
        (void)hipSetDevice(g);
        if (g_mem_event[g]) { (void)hipEventDestroy(g_mem_event[g]); g_mem_event[g] = NULL; }
        if (g_done_event[g]) { (void)hipEventDestroy(g_done_event[g]); g_done_event[g] = NULL; }
        if (g_tgt_event[g]) { (void)hipEventDestroy(g_tgt_event[g]); g_tgt_event[g] = NULL; }
        if (g_ctrl_stream[g]) { (void)hipStreamDestroy(g_ctrl_stream[g]); g_ctrl_stream[g] = NULL; }
        if (g_stream[g]) { (void)hipStreamDestroy(g_stream[g]); g_stream[g] = NULL; }
        if (g_ctrl_pin[g]) { (void)hipHostFree(g_ctrl_pin[g]); g_ctrl_pin[g] = NULL; }
        if (g_stage[g]) { (void)hipHostFree(g_stage[g]); g_stage[g] = NULL; }
        g_in_flight[g] = 0;
        g_pair_active[g] = 0;
        g_initialized[g] = 0;
        g_scratch_bpl[g] = 0;
    }
}

void *step1_get_stream(void) {
    return (void *)g_stream[0];
}

/* ---- c1_mem.h HIP memory API ---- */
static size_t round_up_4k(size_t bytes) {
    if (bytes == 0) return 4096u;
    if (bytes > SIZE_MAX - 4095u) return 0;
    return (bytes + 4095u) & ~(size_t)4095u;
}

void *step1_mem_dev_typed(int gpu, size_t bytes, Step1MemType mem_type, void **host) {
    if (host) *host = NULL;
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !g_initialized[gpu] || g_faulted) return NULL;
    size_t alloc_sz = round_up_4k(bytes);
    if (alloc_sz == 0) return NULL;

    pthread_mutex_lock(&g_mem_mtx);
    if (hipSetDevice(gpu) != hipSuccess) {
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    void *p = NULL;
    hipError_t he;
    if (mem_type == STEP1_MEM_DEFAULT) {
        he = hipMalloc(&p, alloc_sz);
    } else if (mem_type == STEP1_MEM_FINEGRAINED) {
        he = hipExtMallocWithFlags(&p, alloc_sz, hipDeviceMallocFinegrained);
    } else if (mem_type == STEP1_MEM_UNCACHED) {
        he = hipExtMallocWithFlags(&p, alloc_sz, hipDeviceMallocUncached);
    } else {
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    if (he != hipSuccess || !p) {
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    if ((((uintptr_t)p) & 4095u) != 0) {
        (void)hipFree(p);
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    if (alloc_track_add(p, STEP1_ALLOC_DEV) != 0) {
        (void)hipFree(p);
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    pthread_mutex_unlock(&g_mem_mtx);
    return p;
}

void *step1_mem_dev(int gpu, size_t bytes, void **host) {
    /* Kept fine-grained for compatibility with callers not yet passing Step1MemType. */
    return step1_mem_dev_typed(gpu, bytes, STEP1_MEM_FINEGRAINED, host);
}

void *step1_mem_host(int gpu, size_t bytes) {
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !g_initialized[gpu] || g_faulted) return NULL;
    size_t alloc_sz = round_up_4k(bytes);
    if (alloc_sz == 0) return NULL;

    pthread_mutex_lock(&g_mem_mtx);
    if (hipSetDevice(gpu) != hipSuccess) {
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    void *p = NULL;
    hipError_t he = hipHostMalloc(&p, alloc_sz, hipHostMallocCoherent | hipHostMallocMapped | hipHostMallocPortable);
    if (he != hipSuccess || !p) {
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    void *dev_p = NULL;
    he = hipHostGetDevicePointer(&dev_p, p, 0);
    if (he != hipSuccess || dev_p != p) {
        (void)hipHostFree(p);
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    if (alloc_track_add(p, STEP1_ALLOC_HOST) != 0) {
        (void)hipHostFree(p);
        pthread_mutex_unlock(&g_mem_mtx);
        return NULL;
    }
    pthread_mutex_unlock(&g_mem_mtx);
    return p;
}

void step1_mem_free(void *p) {
    if (!p || g_faulted || any_in_flight()) return;
    pthread_mutex_lock(&g_mem_mtx);
    Step1AllocKind kind = STEP1_ALLOC_DEV;
    int found = alloc_track_take(p, &kind);
    if (found && kind == STEP1_ALLOC_HOST) {
        (void)hipHostFree(p);
    } else {
        (void)hipFree(p);
    }
    pthread_mutex_unlock(&g_mem_mtx);
}

static hipError_t set_dev_for_ptr(const void *dev, int *dev_out) {
    const uintptr_t p = (uintptr_t)dev;
    for (int i = 0; i < g_n_dev_ranges; ++i) {
        if (p >= g_dev_ranges[i].lo && p < g_dev_ranges[i].hi) {
            if (dev_out) *dev_out = g_dev_ranges[i].gpu;
            return hipSetDevice(g_dev_ranges[i].gpu);
        }
    }
    hipPointerAttribute_t attr;
    memset(&attr, 0, sizeof(attr));
    hipError_t he = hipPointerGetAttributes(&attr, dev);
    int d = 0;
    if (he == hipSuccess && attr.device >= 0 && attr.device < STEP1_MAX_GPUS) {
        d = attr.device;
    } else {
        if (he != hipSuccess) (void)hipGetLastError();
        for (int i = 0; i < STEP1_MAX_GPUS; i++) {
            if (g_initialized[i]) { d = i; break; }
        }
    }
    if (dev_out) *dev_out = d;
    return hipSetDevice(d);
}

int step1_mem_put(void *dev, const void *src, size_t bytes) {
    if (!any_initialized() || g_faulted || any_in_flight()) return -1;
    if (bytes == 0) return 0;
    if (!dev || !src) return -1;
    pthread_mutex_lock(&g_mem_mtx);
    int gpu = 0;
    hipError_t he = set_dev_for_ptr(dev, &gpu);
    uint8_t *stg = (gpu >= 0 && gpu < STEP1_MAX_GPUS) ? g_stage[gpu] : NULL;
    if (he == hipSuccess && !stg) he = hipErrorMemoryAllocation;
    size_t off = 0;
    while (he == hipSuccess && off < bytes) {
        size_t chunk = bytes - off;
        if (chunk > STEP1_STAGE_BYTES) chunk = STEP1_STAGE_BYTES;
        memcpy(stg, (const uint8_t *)src + off, chunk);
        he = hipMemcpyAsync((uint8_t *)dev + off, stg, chunk, hipMemcpyHostToDevice, g_ctrl_stream[gpu]);
        if (he == hipSuccess)
            he = wait_ctrl_stream_bounded(gpu, "step1_mem_put");
        if (he != hipSuccess) {
            fprintf(stderr, "[step1_mem_put] FAIL gpu=%d dev=%p off=%zu chunk=%zu total=%zu rc=%d (%s)\n",
                    gpu, dev, off, chunk, bytes, (int)he, hipGetErrorString(he));
            break;
        }
        off += chunk;
    }
    pthread_mutex_unlock(&g_mem_mtx);
    return (he == hipSuccess) ? 0 : -1;
}

int step1_mem_get(void *dst, const void *dev, size_t bytes) {
    if (!any_initialized() || g_faulted || any_in_flight()) return -1;
    if (bytes == 0) return 0;
    if (!dst || !dev) return -1;
    pthread_mutex_lock(&g_mem_mtx);
    int gpu = 0;
    hipError_t he = set_dev_for_ptr(dev, &gpu);
    uint8_t *stg = (gpu >= 0 && gpu < STEP1_MAX_GPUS) ? g_stage[gpu] : NULL;
    if (he == hipSuccess && !stg) he = hipErrorMemoryAllocation;
    size_t off = 0;
    while (he == hipSuccess && off < bytes) {
        size_t chunk = bytes - off;
        if (chunk > STEP1_STAGE_BYTES) chunk = STEP1_STAGE_BYTES;
        he = hipMemcpyAsync(stg, (const uint8_t *)dev + off, chunk, hipMemcpyDeviceToHost, g_ctrl_stream[gpu]);
        if (he == hipSuccess)
            he = wait_ctrl_stream_bounded(gpu, "step1_mem_get");
        if (he != hipSuccess) {
            fprintf(stderr, "[step1_mem_get] FAIL gpu=%d dev=%p off=%zu chunk=%zu total=%zu rc=%d (%s)\n",
                    gpu, dev, off, chunk, bytes, (int)he, hipGetErrorString(he));
            break;
        }
        memcpy((uint8_t *)dst + off, stg, chunk);
        off += chunk;
    }
    pthread_mutex_unlock(&g_mem_mtx);
    return (he == hipSuccess) ? 0 : -1;
}

int step1_mem_zero(void *dev, size_t bytes) {
    if (!any_initialized() || g_faulted || any_in_flight()) return -1;
    if (bytes == 0) return 0;
    if (!dev) return -1;
    pthread_mutex_lock(&g_mem_mtx);
    int gpu = 0;
    hipError_t he = set_dev_for_ptr(dev, &gpu);
    if (he == hipSuccess)
        he = hipMemsetAsync(dev, 0, bytes, g_ctrl_stream[gpu]);
    if (he == hipSuccess)
        he = wait_ctrl_stream_bounded(gpu, "step1_mem_zero");
    if (he != hipSuccess) {
        fprintf(stderr, "[step1_mem_zero] FAIL gpu=%d dev=%p bytes=%zu rc=%d (%s)\n",
                gpu, dev, bytes, (int)he, hipGetErrorString(he));
    }
    pthread_mutex_unlock(&g_mem_mtx);
    return (he == hipSuccess) ? 0 : -1;
}

/* ---- ELF64 AMDGPU parser + validator ---- */
static int parse_and_validate_hsaco(const uint8_t *buf, size_t sz, const char *symbol,
                                    uint32_t lds_dynamic, uint32_t grid_wgs,
                                    uint32_t block_x, uint32_t cluster_x,
                                    Step1Kernel *out, char *err, size_t err_sz) {
    if (sz < 64u || memcmp(buf, "\x7f" "ELF", 4) != 0 || buf[4] != 2 || buf[5] != 1)
        return set_err(err, err_sz, "not a little-endian ELF64 file");
    if (rd16(buf + 18) != 224u)
        return set_err(err, err_sz, "ELF e_machine=%u (expected EM_AMDGPU=224)", rd16(buf + 18));

    const uint32_t e_flags = rd32(buf + 0x30);
    const uint64_t e_shoff = rd64(buf + 0x28);
    const uint16_t e_shentsize = rd16(buf + 0x3A);
    const uint16_t e_shnum = rd16(buf + 0x3C);
    const uint16_t e_shstrndx = rd16(buf + 0x3E);
    if (e_shentsize < 64u || e_shnum == 0 || e_shstrndx >= e_shnum)
        return set_err(err, err_sz, "invalid ELF section header table");
    if (e_shoff > sz || (uint64_t)e_shnum * e_shentsize > sz - e_shoff)
        return set_err(err, err_sz, "ELF section table out of bounds");

    /* Refuse any relocation section */
    for (uint16_t i = 0; i < e_shnum; ++i) {
        const uint8_t *sh = buf + e_shoff + (size_t)i * e_shentsize;
        const uint32_t sh_type = rd32(sh + 4);
        const uint64_t sh_size = rd64(sh + 32);
        if ((sh_type == 4u || sh_type == 9u) && sh_size > 0)
            return set_err(err, err_sz, "ELF contains relocations (type=%u size=%llu)",
                           sh_type, (unsigned long long)sh_size);
    }

    char kd_name[128];
    if ((size_t)snprintf(kd_name, sizeof(kd_name), "%s.kd", symbol) >= sizeof(kd_name))
        return set_err(err, err_sz, "symbol name too long");

    int found_fn = 0, found_kd = 0;
    uint64_t fn_val = 0, fn_sz = 0, kd_val = 0, kd_sz = 0;
    uint16_t fn_shndx = 0, kd_shndx = 0;

    for (uint16_t i = 0; i < e_shnum; ++i) {
        const uint8_t *sh = buf + e_shoff + (size_t)i * e_shentsize;
        const uint32_t sh_type = rd32(sh + 4);
        if (sh_type != 2u && sh_type != 11u) continue; /* SYMTAB / DYNSYM */
        const uint64_t sym_off = rd64(sh + 24);
        const uint64_t sym_sz = rd64(sh + 32);
        const uint32_t str_idx = rd32(sh + 40);
        if (str_idx >= e_shnum || sym_off > sz || sym_sz > sz - sym_off)
            return set_err(err, err_sz, "invalid ELF symtab");
        const uint8_t *str_sh = buf + e_shoff + (size_t)str_idx * e_shentsize;
        const uint64_t str_off = rd64(str_sh + 24);
        const uint64_t str_sz = rd64(str_sh + 32);
        if (str_off > sz || str_sz > sz - str_off)
            return set_err(err, err_sz, "invalid ELF strtab");

        for (uint64_t off = 0; off + 24 <= sym_sz; off += 24) {
            const uint8_t *sy = buf + sym_off + off;
            const uint32_t st_name = rd32(sy + 0);
            const uint16_t st_shndx = rd16(sy + 6);
            const uint64_t st_val = rd64(sy + 8);
            const uint64_t st_sz = rd64(sy + 16);
            if (st_name >= str_sz) continue;
            const char *nm = (const char *)(buf + str_off + st_name);
            size_t maxl = (size_t)(str_sz - st_name);
            if (strnlen(nm, maxl) == maxl) continue;
            if (strcmp(nm, symbol) == 0) {
                found_fn = 1; fn_val = st_val; fn_sz = st_sz; fn_shndx = st_shndx;
            } else if (strcmp(nm, kd_name) == 0) {
                found_kd = 1; kd_val = st_val; kd_sz = st_sz; kd_shndx = st_shndx;
            }
        }
    }

    if (!found_fn || !found_kd)
        return set_err(err, err_sz, "missing symbol %s or %s", symbol, kd_name);
    if (kd_sz != STEP1_KD_BYTES || fn_sz == 0 || (fn_sz & 3u) != 0)
        return set_err(err, err_sz, "unexpected kd/code sizes (kd=%llu code=%llu)",
                       (unsigned long long)kd_sz, (unsigned long long)fn_sz);
    if (fn_shndx >= e_shnum || kd_shndx >= e_shnum)
        return set_err(err, err_sz, "symbol section index out of range");

    const uint8_t *kd_sh = buf + e_shoff + (size_t)kd_shndx * e_shentsize;
    const uint64_t kd_sec_addr = rd64(kd_sh + 16);
    const uint64_t kd_sec_off = rd64(kd_sh + 24);
    if (kd_val < kd_sec_addr)
        return set_err(err, err_sz, "kd symbol value below section address");
    const uint64_t kd_file_off = kd_sec_off + (kd_val - kd_sec_addr);
    if (kd_file_off > sz || STEP1_KD_BYTES > sz - kd_file_off)
        return set_err(err, err_sz, "kd bytes out of file bounds");

    const uint8_t *kd = buf + kd_file_off;
    const uint32_t lds_fix = rd32(kd + 0);
    const uint32_t priv = rd32(kd + 4);
    const uint32_t ka = rd32(kd + 8);
    const int64_t  entry = rds64(kd + 16);
    const uint32_t rsrc3 = rd32(kd + 44);
    const uint32_t rsrc1 = rd32(kd + 48);
    const uint32_t rsrc2 = rd32(kd + 52);
    const uint16_t kprop = rd16(kd + 56);

    if ((int64_t)kd_val + entry != (int64_t)fn_val)
        return set_err(err, err_sz, "kd entry offset mismatch (kd=%#llx + %lld != fn=%#llx)",
                       (unsigned long long)kd_val, (long long)entry, (unsigned long long)fn_val);
    if (kprop != 0x0408u)
        return set_err(err, err_sz, "unexpected kernel_code_properties %#06x (expected 0x0408)", kprop);
    if (((rsrc2 >> 1) & 0x1Fu) != 2u || !(rsrc2 & 0x80u))
        return set_err(err, err_sz, "unexpected rsrc2 %#010x (expected user_sgpr=2, wg_id_x=1)", rsrc2);
    if ((int)(rsrc2 & 1u) != (priv > 0 ? 1 : 0))
        return set_err(err, err_sz, "rsrc2 SCRATCH_EN (%u) disagrees with private_segment_fixed_size (%u)",
                       rsrc2 & 1u, priv);

    if (grid_wgs == 0 || block_x == 0 || block_x > STEP1_MAX_BLOCK || (block_x & 31u) != 0)
        return set_err(err, err_sz, "invalid grid/block (%u x %u)", grid_wgs, block_x);
    if (cluster_x > STEP1_MAX_CLUSTER)
        return set_err(err, err_sz, "cluster_x %u > max %u", cluster_x, STEP1_MAX_CLUSTER);
    if (cluster_x > 1u && (grid_wgs % cluster_x) != 0)
        return set_err(err, err_sz, "grid_wgs %u not divisible by cluster_x %u", grid_wgs, cluster_x);
    const uint32_t total_lds = lds_dynamic > lds_fix ? lds_dynamic : lds_fix;
    if (total_lds > STEP1_MAX_LDS_GFX1250)
        return set_err(err, err_sz, "LDS %u exceeds gfx1250 320 KiB limit (%u)", total_lds, STEP1_MAX_LDS_GFX1250);

    memset(out, 0, sizeof(*out));
    out->code_bytes = (uint32_t)fn_sz;
    out->alloc_bytes = (uint32_t)sz;
    out->lds_fixed = lds_fix;
    out->lds_dynamic = lds_dynamic;
    out->scratch_per_lane = priv;
    out->kernarg_bytes = ka;
    out->rsrc3 = rsrc3;
    out->rsrc1 = rsrc1;
    out->rsrc2 = rsrc2;
    out->kprop = kprop;
    out->e_flags = e_flags;
    out->grid_wgs = grid_wgs;
    out->block_x = block_x;
    out->cluster_x = cluster_x;
    sha256_buf(buf, sz, out->sha256);
    return 0;
}

int step1_load_hsaco(int gpu, const char *hsaco_path, const char *symbol,
                     uint32_t lds_dynamic, uint32_t grid_wgs,
                     uint32_t block_x, uint32_t cluster_x,
                     Step1Kernel *out, char *err, size_t err_sz) {
    if (g_faulted)
        return set_err(err, err_sz, "runtime is in terminal faulted state");
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS)
        return set_err(err, err_sz, "expected gpu in 0..%d (got %d)", STEP1_MAX_GPUS - 1, gpu);
    if (!hsaco_path || !*hsaco_path || !symbol || !*symbol || !out)
        return set_err(err, err_sz, "step1_load_hsaco: null argument");
    if (!g_initialized[gpu])
        return set_err(err, err_sz, "step1_runtime_init_scratch(%d) must be called before step1_load_hsaco()", gpu);

    FILE *f = fopen(hsaco_path, "rb");
    if (!f)
        return set_err(err, err_sz, "cannot open %s: %s", hsaco_path, strerror(errno));
    if (fseek(f, 0, SEEK_END) != 0) { fclose(f); return set_err(err, err_sz, "fseek failed"); }
    long lsz = ftell(f);
    if (lsz <= 0 || lsz > (32L << 20)) {
        fclose(f);
        return set_err(err, err_sz, "unexpected file size %ld for %s", lsz, hsaco_path);
    }
    rewind(f);
    uint8_t *buf = (uint8_t *)malloc((size_t)lsz);
    if (!buf) { fclose(f); return set_err(err, err_sz, "malloc(%ld) failed", lsz); }
    if (fread(buf, 1, (size_t)lsz, f) != (size_t)lsz) {
        free(buf); fclose(f);
        return set_err(err, err_sz, "short read on %s", hsaco_path);
    }
    fclose(f);

    if (parse_and_validate_hsaco(buf, (size_t)lsz, symbol, lds_dynamic, grid_wgs, block_x, cluster_x,
                                 out, err, err_sz) != 0) {
        free(buf);
        return -1;
    }

    if (code_buf_reserve() != 0) {
        memset(out, 0, sizeof(*out));
        free(buf);
        return set_err(err, err_sz, "cannot grow retained code buffer table");
    }

    hipModule_t mod = NULL;
    hipFunction_t fn = NULL;
    hipError_t he = hipSetDevice(gpu);
    if (he != hipSuccess) {
        memset(out, 0, sizeof(*out));
        free(buf);
        return set_err(err, err_sz, "hipSetDevice(%d) failed: %s", gpu, hipGetErrorString(he));
    }
    he = hipModuleLoadData(&mod, buf);
    if (he != hipSuccess) {
        memset(out, 0, sizeof(*out));
        free(buf);
        return set_err(err, err_sz, "hipModuleLoadData(%s) failed: %s", hsaco_path, hipGetErrorString(he));
    }
    /* Retain buf until process exit once passed to hipModuleLoadData (never free early). */
    code_buf_retain(buf, (size_t)lsz);
    he = hipModuleGetFunction(&fn, mod, symbol);
    if (he != hipSuccess) {
        (void)hipModuleUnload(mod);
        memset(out, 0, sizeof(*out));
        return set_err(err, err_sz, "hipModuleGetFunction(%s) failed: %s", symbol, hipGetErrorString(he));
    }
    out->hip_module = (void *)mod;
    out->hip_func = (void *)fn;
    out->code_buf = (void *)buf;
    out->code_buf_bytes = (size_t)lsz;
    return 0;
}

int step1_load_ref_c1_a_target(int gpu, const char *hsaco_path,
                               Step1Kernel *out, char *err, size_t err_sz) {
    if (step1_load_hsaco(gpu, hsaco_path, "body_0",
                         STEP1_REF_C1_LDS, STEP1_REF_C1_GRID_WGS,
                         STEP1_REF_C1_BLOCK_X, STEP1_REF_C1_CLUSTER,
                         out, err, err_sz) != 0)
        return -1;
    if (out->kernarg_bytes != STEP1_REF_C1_KA_BYTES ||
        out->lds_fixed != 0u ||
        out->scratch_per_lane > STEP1_REF_C1_TGT_MAX_PRIV) {
        step1_unload(out);
        return set_err(err, err_sz,
                       "target mismatch: ka=%u (want %u) lds_fix=%u (want 0) priv=%u (max %u)",
                       out->kernarg_bytes, STEP1_REF_C1_KA_BYTES,
                       out->lds_fixed, out->scratch_per_lane, STEP1_REF_C1_TGT_MAX_PRIV);
    }
    return 0;
}

int step1_load_ref_c1_a_draft(int gpu, const char *hsaco_path,
                              Step1Kernel *out, char *err, size_t err_sz) {
    if (step1_load_hsaco(gpu, hsaco_path, "body_0",
                         STEP1_REF_C1_LDS, STEP1_REF_C1_GRID_WGS,
                         STEP1_REF_C1_BLOCK_X, STEP1_REF_C1_CLUSTER,
                         out, err, err_sz) != 0)
        return -1;
    if (out->kernarg_bytes != STEP1_REF_C1_KA_BYTES ||
        out->lds_fixed != 0u ||
        out->scratch_per_lane != STEP1_REF_C1_DRF_PRIV) {
        step1_unload(out);
        return set_err(err, err_sz,
                       "draft mismatch: ka=%u (want %u) lds_fix=%u (want 0) priv=%u (want %u)",
                       out->kernarg_bytes, STEP1_REF_C1_KA_BYTES,
                       out->lds_fixed, out->scratch_per_lane, STEP1_REF_C1_DRF_PRIV);
    }
    return 0;
}

void step1_unload(Step1Kernel *k) {
    if (!k || g_faulted || any_in_flight()) return;
    if (k->hip_module)
        (void)hipModuleUnload((hipModule_t)k->hip_module);
    k->hip_module = NULL;
    k->hip_func = NULL;
}

/* ---- AQL ext-dispatch packet builder (matches hsa_amd_ext_kernel_dispatch_packet_t) ---- */
int step1_build_dispatch_pkt(const Step1Kernel *k, uint64_t kernarg_va,
                             uint16_t aql_hdr_flags, uint8_t pkt64[64],
                             char *err, size_t err_sz) {
    if (!k || !pkt64) return set_err(err, err_sz, "null kernel or packet buffer");
    if (!kernarg_va || (kernarg_va & 7ull) != 0)
        return set_err(err, err_sz, "kernarg_va %#llx not 8-byte aligned / non-null",
                       (unsigned long long)kernarg_va);
    if (k->grid_wgs == 0 || k->block_x == 0 || k->block_x > STEP1_MAX_BLOCK)
        return set_err(err, err_sz, "invalid grid/block (%u x %u)", k->grid_wgs, k->block_x);
    if (k->cluster_x > STEP1_MAX_CLUSTER)
        return set_err(err, err_sz, "cluster_x %u > %u", k->cluster_x, STEP1_MAX_CLUSTER);
    if (k->cluster_x > 1u && (k->grid_wgs % k->cluster_x) != 0)
        return set_err(err, err_sz, "grid_wgs %u not divisible by cluster_x %u", k->grid_wgs, k->cluster_x);

    const uint32_t lds = k->lds_dynamic > k->lds_fixed ? k->lds_dynamic : k->lds_fixed;
    if (lds > STEP1_MAX_LDS_GFX1250)
        return set_err(err, err_sz, "LDS %u > 320 KiB", lds);

    memset(pkt64, 0, 64);
    uint16_t hdr, setup_w, wg_x = (uint16_t)k->block_x, one16 = 1u;
    uint32_t priv = k->scratch_per_lane;
    uint64_t kobj = (uint64_t)(uintptr_t)k->desc_va;

    if (k->cluster_x > 1u) {
        hdr = (uint16_t)(aql_hdr_flags & 0xFF00u); /* HSA_PACKET_TYPE_VENDOR_SPECIFIC (0) */
        setup_w = 0x0103u;                         /* amd_format = 3 (EXT_KERNEL_DISPATCH), setup = 1 (1D) */
        uint32_t cl_cnt_x = k->grid_wgs / k->cluster_x;
        uint32_t cl_dims = (k->cluster_x & 0xFFu) | (1u << 8) | (1u << 16);
        memcpy(pkt64 + 0x00, &hdr, 2);
        memcpy(pkt64 + 0x02, &setup_w, 2);
        memcpy(pkt64 + 0x04, &wg_x, 2);
        memcpy(pkt64 + 0x06, &one16, 2);
        memcpy(pkt64 + 0x08, &one16, 2);
        memcpy(pkt64 + 0x0C, &cl_cnt_x, 4);
        memcpy(pkt64 + 0x10, &one16, 2);
        memcpy(pkt64 + 0x12, &one16, 2);
        memcpy(pkt64 + 0x14, &cl_dims, 4);
    } else {
        hdr = (uint16_t)((aql_hdr_flags & 0xFF00u) | 2u); /* HSA_PACKET_TYPE_KERNEL_DISPATCH */
        setup_w = 1u;
        uint32_t grid_items = k->grid_wgs * k->block_x;
        uint32_t one32 = 1u;
        memcpy(pkt64 + 0x00, &hdr, 2);
        memcpy(pkt64 + 0x02, &setup_w, 2);
        memcpy(pkt64 + 0x04, &wg_x, 2);
        memcpy(pkt64 + 0x06, &one16, 2);
        memcpy(pkt64 + 0x08, &one16, 2);
        memcpy(pkt64 + 0x0C, &grid_items, 4);
        memcpy(pkt64 + 0x10, &one32, 4);
        memcpy(pkt64 + 0x14, &one32, 4);
    }
    memcpy(pkt64 + 0x18, &priv, 4);
    memcpy(pkt64 + 0x1C, &lds, 4);
    memcpy(pkt64 + 0x20, &kobj, 8);
    memcpy(pkt64 + 0x28, &kernarg_va, 8);
    return 0;
}

/* ---- guarded HIP cluster launch ---- */
int step1_enqueue(int gpu, const Step1Kernel *k, const void *kernarg_host,
                  int sys_fence, char *err, size_t err_sz) {
    (void)sys_fence;
    if (g_faulted)
        return set_err(err, err_sz, "runtime is in terminal faulted state; no further launches allowed");
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !g_initialized[gpu])
        return set_err(err, err_sz, "runtime not initialized for gpu %d", gpu);
    if (!k || !k->hip_func)
        return set_err(err, err_sz, "kernel not loaded");
    if (!kernarg_host || (((uintptr_t)kernarg_host) & 7u) != 0)
        return set_err(err, err_sz, "kernarg_host must be non-null and 8-byte aligned");
    if (k->scratch_per_lane > g_scratch_bpl[gpu])
        return set_err(err, err_sz, "kernel scratch %u B/lane > configured %u B/lane",
                       k->scratch_per_lane, g_scratch_bpl[gpu]);
    if (k->grid_wgs == 0 || k->block_x == 0 || k->block_x > STEP1_MAX_BLOCK)
        return set_err(err, err_sz, "invalid grid/block (%u x %u)", k->grid_wgs, k->block_x);
    if (k->cluster_x > STEP1_MAX_CLUSTER || (k->cluster_x > 1u && (k->grid_wgs % k->cluster_x) != 0))
        return set_err(err, err_sz, "invalid cluster %u for grid_wgs %u", k->cluster_x, k->grid_wgs);
    const uint32_t total_lds = k->lds_dynamic > k->lds_fixed ? k->lds_dynamic : k->lds_fixed;
    if (total_lds > STEP1_MAX_LDS_GFX1250)
        return set_err(err, err_sz, "LDS %u > 320 KiB", total_lds);

    hipError_t he = hipSetDevice(gpu);
    if (he != hipSuccess)
        return set_err(err, err_sz, "hipSetDevice(%d) failed: %s", gpu, hipGetErrorString(he));

    const uint8_t *ka = (const uint8_t *)kernarg_host;
    void *pp11[11];
    void **params = NULL;
    void **extra = NULL;
    size_t ka_sz = k->kernarg_bytes;
    void *extra_buf[5] = {
        HIP_LAUNCH_PARAM_BUFFER_POINTER, (void *)kernarg_host,
        HIP_LAUNCH_PARAM_BUFFER_SIZE,    &ka_sz,
        HIP_LAUNCH_PARAM_END
    };
    if (k->kernarg_bytes == STEP1_REF_C1_KA_BYTES) {
        static const uint8_t OFF11[11] = {0, 8, 16, 24, 32, 40, 48, 56, 64, 68, 72};
        for (int i = 0; i < 11; ++i) pp11[i] = (void *)(ka + OFF11[i]);
        params = pp11;
    } else {
        extra = extra_buf;
    }

    if (k->cluster_x > 1u) {
        hipLaunchAttribute attr;
        memset(&attr, 0, sizeof(attr));
        attr.id = hipLaunchAttributeClusterDimension;
        attr.val.clusterDim.x = k->cluster_x;
        attr.val.clusterDim.y = 1u;
        attr.val.clusterDim.z = 1u;

        HIP_LAUNCH_CONFIG cfg;
        memset(&cfg, 0, sizeof(cfg));
        cfg.gridDimX = k->grid_wgs;
        cfg.gridDimY = 1u;
        cfg.gridDimZ = 1u;
        cfg.blockDimX = k->block_x;
        cfg.blockDimY = 1u;
        cfg.blockDimZ = 1u;
        cfg.sharedMemBytes = k->lds_dynamic;
        cfg.hStream = g_stream[gpu];
        cfg.attrs = &attr;
        cfg.numAttrs = 1u;

        he = hipDrvLaunchKernelEx(&cfg, (hipFunction_t)k->hip_func, params, extra);
    } else {
        he = hipModuleLaunchKernel((hipFunction_t)k->hip_func,
                                   k->grid_wgs, 1u, 1u,
                                   k->block_x, 1u, 1u,
                                   k->lds_dynamic, g_stream[gpu], params, extra);
    }
    if (he != hipSuccess)
        return set_err(err, err_sz, "HIP kernel launch failed (gpu %d): %s", gpu, hipGetErrorString(he));
    return 0;
}

int step1_kick_and_sync(void) {
    if (!g_initialized[0] || g_faulted) return -1;
    hipError_t he = hipStreamSynchronize(g_stream[0]);
    if (he != hipSuccess) {
        g_faulted = 1;
        g_in_flight[0] = 1;
        return -1;
    }
    g_in_flight[0] = 0;
    return 0;
}

/* ---- c1_mem.h non-blocking launch + poll API ---- */
int step1_start(int gpu, const Step1Kernel *k, const C1Args *a, char *err, size_t err_sz) {
    return step1_start_pair(gpu, k, a, NULL, NULL, err, err_sz);
}

int step1_start_pair(int gpu, const Step1Kernel *k_tgt, const C1Args *a_tgt,
                     const Step1Kernel *k_drf, const C1Args *a_drf, char *err, size_t err_sz) {
    if (g_faulted)
        return set_err(err, err_sz, "runtime is in terminal faulted state; no further launches allowed");
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !g_initialized[gpu])
        return set_err(err, err_sz, "runtime not initialized for gpu %d", gpu);
    if (g_in_flight[gpu])
        return set_err(err, err_sz, "a launch is already in flight on gpu %d", gpu);
    if (!k_tgt || !a_tgt)
        return set_err(err, err_sz, "step1_start_pair: null target kernel or C1Args");
    if (k_tgt->kernarg_bytes != C1_ARG_BYTES)
        return set_err(err, err_sz, "step1_start_pair: target kernarg_bytes=%u (expected %u)",
                       k_tgt->kernarg_bytes, (unsigned)C1_ARG_BYTES);
    if (k_drf) {
        if (!a_drf)
            return set_err(err, err_sz, "step1_start_pair: null draft C1Args");
        if (k_drf->kernarg_bytes != C1_ARG_BYTES)
            return set_err(err, err_sz, "step1_start_pair: draft kernarg_bytes=%u (expected %u)",
                           k_drf->kernarg_bytes, (unsigned)C1_ARG_BYTES);
    }

    if (step1_enqueue(gpu, k_tgt, (const void *)a_tgt, 1, err, err_sz) != 0)
        return -1;

    g_in_flight[gpu] = 1;
    g_pair_active[gpu] = (k_drf != NULL) ? 1 : 0;

    hipError_t he = hipEventRecord(g_tgt_event[gpu], g_stream[gpu]);
    if (he != hipSuccess) {
        g_faulted = 1;
        return set_err(err, err_sz, "hipEventRecord(tgt %d) failed after submit (terminal fault): %s",
                       gpu, hipGetErrorString(he));
    }
    if (k_drf) {
        if (step1_enqueue(gpu, k_drf, (const void *)a_drf, 1, err, err_sz) != 0) {
            g_faulted = 1;
            return -1;
        }
    }
    he = hipEventRecord(g_done_event[gpu], g_stream[gpu]);
    if (he != hipSuccess) {
        g_faulted = 1;
        return set_err(err, err_sz, "hipEventRecord(done %d) failed after submit (terminal fault): %s",
                       gpu, hipGetErrorString(he));
    }
    return 0;
}

int step1_draft_elapsed_us(int gpu, double *us_out) {
    if (us_out) *us_out = 0.0;
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !g_initialized[gpu] || g_faulted || g_in_flight[gpu])
        return -1;
    if (!g_pair_active[gpu]) return 0;
    float ms = 0.0f;
    hipError_t he = hipEventElapsedTime(&ms, g_tgt_event[gpu], g_done_event[gpu]);
    if (he != hipSuccess) return -1;
    if (us_out) *us_out = (double)ms * 1000.0;
    return 0;
}

static int ctrl_write_impl(int gpu, void *dev, const void *src, size_t bytes, char *err, size_t err_sz) {
    if (g_faulted)
        return set_err(err, err_sz, "runtime is in terminal faulted state");
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !g_initialized[gpu])
        return set_err(err, err_sz, "runtime not initialized for gpu %d", gpu);
    if (!dev || !src || bytes == 0 || bytes > 4096u)
        return set_err(err, err_sz, "ctrl_write: invalid args");
    pthread_mutex_lock(&g_mem_mtx);
    hipError_t he = hipSetDevice(gpu);
    if (he == hipSuccess) {
        memcpy(g_ctrl_pin[gpu], src, bytes);
        he = hipMemcpyAsync(dev, g_ctrl_pin[gpu], bytes, hipMemcpyHostToDevice, g_ctrl_stream[gpu]);
    }
    if (he == hipSuccess)
        he = wait_ctrl_stream_bounded(gpu, "step1_ctrl_write");
    pthread_mutex_unlock(&g_mem_mtx);
    if (he != hipSuccess)
        return set_err(err, err_sz, "ctrl_write(gpu %d, dev=%p, %zu B) failed: %s",
                       gpu, dev, bytes, hipGetErrorString(he));
    return 0;
}

int step1_ctrl_write_u64(int gpu, void *dev, uint64_t val, char *err, size_t err_sz) {
    return ctrl_write_impl(gpu, dev, &val, sizeof(val), err, err_sz);
}

int step1_ctrl_write_u32(int gpu, void *dev, uint32_t val, char *err, size_t err_sz) {
    return ctrl_write_impl(gpu, dev, &val, sizeof(val), err, err_sz);
}

int step1_poll(int gpu, char *err, size_t err_sz) {
    if (g_faulted)
        return set_err(err, err_sz, "runtime is in terminal faulted state");
    if (gpu < 0 || gpu >= STEP1_MAX_GPUS || !g_initialized[gpu])
        return set_err(err, err_sz, "runtime not initialized for gpu %d", gpu);
    if (!g_in_flight[gpu])
        return 1;

    hipError_t he = hipEventQuery(g_done_event[gpu]);
    if (he == hipErrorNotReady)
        return 0;
    if (he == hipSuccess) {
        g_in_flight[gpu] = 0;
        return 1;
    }
    g_faulted = 1;
    return set_err(err, err_sz, "HIP launch fault/error on gpu %d (terminal): %s", gpu, hipGetErrorString(he));
}
