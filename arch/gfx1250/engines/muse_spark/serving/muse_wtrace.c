/*
 * muse_wtrace.c - per-wave GPU timestamp + host trace (zero-libc freestanding C11).
 *
 * Built ONLY when CB_WTRACE=1. Default non-trace binary (CB_WTRACE=0) does not compile or
 * link this file. Never activates PLASM_KPROF or AQL completion-signal timestamps.
 *
 * Design invariants (per TRACE_PLAN.md and team contract):
 *   1. ZERO work during capture: no VRAM reads, no arena clears, no file I/O, no clock ioctl.
 *      - Stamp VRAM arena (KFD_FLAG_PUBLIC) is allocated and cleared ONCE before capture.
 *      - Host launch table & host event table are mmap'd and pre-faulted ONCE at init.
 *      - K_CALIB is sampled ONCE per GPU at init (pre-capture) and ONCE at flush/fini (post-capture).
 *   2. 64-byte kernarg prefix contract before aligned kernarg pointer p:
 *      - [p - 16] u64: stamp_base GPU VA (0 = skip stamping in kernel)
 *      - [p -  8] u32: waves_per_group = ceil(block_x / 32)
 *      - [p -  4] u32: allocated_waves = ceil(grid_x / block_x) * waves_per_group
 *      - cb_alloc_ka zeroes p[-16..-1] unconditionally on every alloc; wtrace_on_enqueue
 *        also guarantees p[-16..-1] == 0 whenever skipped/disabled/pre-window/post-window/oversize/oom.
 *   3. Oversize & exhaustion handling:
 *      - Launches with n_waves > max_waves (default 4096) are NOT stamped (base=0), kept in
 *        the launch table with status="dropped_large" (never emitted as fake intervals).
 *      - On first arena exhaustion, exhaustion is latched globally across GPUs and all
 *        subsequent launches are skipped with base=0 and status="exhausted" to avoid bias.
 *   4. Post-capture harvest & strict validity:
 *      - Harvest runs ONLY after GPU sync at flush/fini.
 *      - For each stamped launch, verifies n_written == n_waves and e >= s for every wave.
 *      - Any launch with missing waves or bad timestamp order is marked valid=0 ("missing_waves"
 *        or "bad_order"), NEVER repaired, and NOT emitted as a valid K_DISPATCH interval.
 *      - Writes tools/prof v1 binary (.bin, compatible with plasm_prof_report.py + check_trace_json.py)
 *        AND a sidecar .waves.csv with per-launch min_start/last_start/first_end/max_end,
 *        launch skew, tail skew, n_written/n_waves, valid, and status for EVERY launch.
 *
 * Environment variables (parsed from /proc/self/environ, zero-libc):
 *   PLASM_WTRACE=0|1|2         0=off (default), 1=capture when step in window (default start=1),
 *                              2=capture from step 0
 *   PLASM_WTRACE_START_STEP=N  first g_prof_step to capture (default 1 for mode=1, 0 for mode=2)
 *   PLASM_WTRACE_STEPS=K       number of steps to capture (default 8; 0=unlimited until arena full)
 *   PLASM_WTRACE_SIG=0|1       1=start armed-idle until SIGUSR2 arrives (for T3/T4 server)
 *   PLASM_WTRACE_ARENA_MB=M    per-GPU VRAM stamp arena in MiB (default 64, range 1..512)
 *   PLASM_WTRACE_MAX_WAVES=W   max waves per stamped launch (default 4096)
 *   PLASM_WTRACE_OUT=path      output .bin path (default "plasm_wtrace.bin")
 *   PLASM_WTRACE_WAVES=path    output sidecar .waves.csv path (default "<out>.waves.csv"; "none" disables)
 */

#include <stdint.h>
#include <stddef.h>
#include "../../../runtime/kfd_vram_flags.h"

/* ---- Linux x86-64 syscall numbers ---- */
#define SYS_read            0
#define SYS_write           1
#define SYS_open            2
#define SYS_close           3
#define SYS_mmap            9
#define SYS_munmap          11
#define SYS_rt_sigaction    13
#define SYS_pause           34
#define SYS_getpid          39
#define SYS_clock_gettime   228

#define SIGHUP              1
#define SIGINT              2
#define SIGTERM             15
#define SIG_IGN_PTR         ((void (*)(int))1)

#define O_RDONLY            0
#define O_WRONLY            1
#define O_CREAT             64
#define O_TRUNC             512

#define PROT_READ           1
#define PROT_WRITE          2
#define MAP_PRIVATE         0x02
#define MAP_ANONYMOUS       0x20

#define CLOCK_MONOTONIC     1
#define SIGUSR2             12
#define SA_RESTORER         0x04000000UL
#define SA_RESTART          0x10000000UL

/* tools/prof v1 record kinds */
#define WT_K_DISPATCH       1u
#define WT_K_HOST           2u
#define WT_K_STRING         3u
#define WT_K_KNAME          4u
#define WT_K_CALIB          6u
#define WT_K_HEADER         7u
#define WT_K_STATS          8u
#define WT_K_BACKEND        9u
#define WT_FILE_VERSION     1ULL

#define WT_MAX_GPUS         8u
#define WT_MAX_LAUNCHES     262144u   /* 64 B * 262144 = 16 MiB host RAM */
#define WT_MAX_HOST_EVS     262144u   /* 32 B * 262144 =  8 MiB host RAM */
#define WT_MAX_KNAMES       2048u
#define WT_MAX_STRINGS      256u
#define WT_IO_BUF_SZ        65536u
#define WT_ENV_BUF_SZ       65536u

/* Launch skip / validity status codes */
#define WT_ST_OK            0u
#define WT_ST_DROPPED_LARGE 1u
#define WT_ST_DROPPED_OOM   2u
#define WT_ST_EXHAUSTED     3u
#define WT_ST_MISSING_WAVES 4u
#define WT_ST_BAD_ORDER     5u
#define WT_ST_NO_STAMP      6u

/* External runtime hooks (provided by kfd_mgpu.asm / plasm_prof.asm) */
extern uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags);
extern int      kp_clock(uint32_t gpu, uint64_t out4[4]);
extern uint32_t g_prof_step;
extern uint32_t g_prof_tag;

/* Exported runtime flags (read by kfd_mgpu.asm / muse_step_bench.c) */
volatile uint32_t g_wtrace_on = 0;      /* 1 when PLASM_WTRACE != 0 and initialized */
volatile uint32_t g_wtrace_paused = 0;  /* 1 to suppress stamping cleanly (e.g. T2 control) */

/* ---- Data structures ---- */

typedef struct {
    uint64_t code_va;
    uint64_t enq_tsc;
    uint32_t gpu;
    uint32_t step;
    uint32_t tag;
    uint32_t flags;
    uint32_t grid_x;
    uint32_t block_x;
    uint32_t wpg;
    uint32_t n_waves;
    uint32_t stamp_off;    /* slot offset in gpu's stamp arena, UINT32_MAX if unstamped */
    uint32_t status;       /* WT_ST_* */
    uint64_t seq;          /* global enqueue sequence */
} WtLaunch;                /* 64 bytes */

typedef struct {
    uint64_t tsc;
    uint64_t name_ptr;
    uint32_t step;
    uint32_t tag;
    uint32_t flag;         /* 0=begin, 1=end, 2=mark */
    uint32_t pad;
} WtHostEv;                /* 32 bytes */

typedef struct {
    uint64_t code_va;
    const char *name;
} WtKname;

typedef struct {
    uint32_t gpu;
    uint32_t valid;
    uint64_t dev_ticks;
    uint64_t host_raw;
    uint64_t host_boot;
    uint64_t host_freq;
    uint64_t mono0;
    uint64_t mono1;
    uint64_t tsc0;
    uint64_t tsc1;
} WtCalib;

struct wt_timespec {
    int64_t tv_sec;
    int64_t tv_nsec;
};

struct wt_sigaction {
    void     (*sa_handler)(int);
    uint64_t sa_flags;
    void     (*sa_restorer)(void);
    uint64_t sa_mask;
};

/* ---- Static state ---- */
static uint32_t g_n_gpus = 0;
static uint32_t g_mode = 0;
static uint32_t g_start_step = 1;
static uint32_t g_num_steps = 8;
static uint32_t g_sig_mode = 0;
static volatile uint32_t g_sig_req_start = 0;
static volatile uint32_t g_sig_req_stop = 0;
static uint32_t g_sig_armed = 0;
static uint32_t g_boundary_driven = 0;
static uint32_t g_boundary_active = 0;
static uint32_t g_boundary_steps = 0;
static uint32_t g_boundary_seen = 0;
static uint32_t g_host_depth = 0;
static uint32_t g_arena_mb = 128;
static uint32_t g_max_waves = 16384;
static uint32_t g_flushed = 0;
static uint32_t g_io_err = 0;
static uint32_t g_exhausted = 0;
static uint32_t g_exhaust_step = 0;
static uint32_t g_window_closed = 0;

static uint64_t g_ka_lo[WT_MAX_GPUS];
static uint64_t g_ka_hi[WT_MAX_GPUS];
static uint64_t g_arena_va[WT_MAX_GPUS];
static uint32_t g_arena_cap = 0;            /* wave slots per GPU */
static uint32_t g_arena_cur[WT_MAX_GPUS];

static WtLaunch *g_launches = NULL;
static uint32_t  g_n_launches = 0;
static uint64_t  g_seq = 0;
static uint64_t  g_launches_overflow = 0;

static WtHostEv *g_host_evs = NULL;
static uint32_t  g_n_host_evs = 0;
static uint64_t  g_host_overflow = 0;

static WtKname   g_knames[WT_MAX_KNAMES];
static uint32_t  g_n_knames = 0;

static const char *g_strs[WT_MAX_STRINGS];
static uint32_t    g_n_strs = 0;

static WtCalib   g_calib0[WT_MAX_GPUS];
static WtCalib   g_calib1[WT_MAX_GPUS];

static char      g_out_path[512];
static char      g_waves_path[544];
static char      g_raw_path[544];
static uint32_t  g_waves_enabled = 1;
static uint32_t  g_raw_enabled = 1;
static char      g_env_buf[WT_ENV_BUF_SZ];
static uint8_t   g_io_buf[WT_IO_BUF_SZ];

/* ---- Freestanding syscalls & helpers ---- */

static inline int64_t wt_sc1(int64_t n, int64_t a1) {
    int64_t ret;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(n), "D"(a1) : "rcx", "r11", "memory");
    return ret;
}

static inline int64_t wt_sc3(int64_t n, int64_t a1, int64_t a2, int64_t a3) {
    int64_t ret;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(n), "D"(a1), "S"(a2), "d"(a3) : "rcx", "r11", "memory");
    return ret;
}

static inline int64_t wt_sc4(int64_t n, int64_t a1, int64_t a2, int64_t a3, int64_t a4) {
    int64_t ret;
    register int64_t r10 __asm__("r10") = a4;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(n), "D"(a1), "S"(a2), "d"(a3), "r"(r10) : "rcx", "r11", "memory");
    return ret;
}

static inline int64_t wt_sc6(int64_t n, int64_t a1, int64_t a2, int64_t a3,
                             int64_t a4, int64_t a5, int64_t a6) {
    int64_t ret;
    register int64_t r10 __asm__("r10") = a4;
    register int64_t r8  __asm__("r8")  = a5;
    register int64_t r9  __asm__("r9")  = a6;
    __asm__ volatile("syscall"
                     : "=a"(ret)
                     : "a"(n), "D"(a1), "S"(a2), "d"(a3), "r"(r10), "r"(r8), "r"(r9)
                     : "rcx", "r11", "memory");
    return ret;
}

static inline uint64_t wt_rdtsc(void) {
    uint32_t lo, hi;
    __asm__ volatile("rdtsc" : "=a"(lo), "=d"(hi));
    return ((uint64_t)hi << 32) | (uint64_t)lo;
}

static inline uint64_t wt_mono_ns(void) {
    struct wt_timespec ts;
    ts.tv_sec = 0;
    ts.tv_nsec = 0;
    wt_sc3(SYS_clock_gettime, CLOCK_MONOTONIC, (int64_t)&ts, 0);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static void *wt_mmap_anon(size_t sz) {
    int64_t r = wt_sc6(SYS_mmap, 0, (int64_t)sz, PROT_READ | PROT_WRITE,
                       MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (r < 0 && r > -4096) return NULL;
    return (void *)(uintptr_t)r;
}

static size_t wt_strlen(const char *s) {
    size_t n = 0;
    if (!s) return 0;
    while (s[n]) n++;
    return n;
}

static void wt_memcpy(void *dst, const void *src, size_t n) {
    uint8_t *d = (uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;
    for (size_t i = 0; i < n; i++) d[i] = s[i];
}

static void wt_memset_zero64(void *dst, size_t bytes) {
    volatile uint64_t *p = (volatile uint64_t *)dst;
    size_t q = bytes >> 3;
    for (size_t i = 0; i < q; i++) p[i] = 0ULL;
    volatile uint8_t *b = (volatile uint8_t *)(p + q);
    for (size_t i = 0; i < (bytes & 7u); i++) b[i] = 0;
}

static int wt_streq(const char *a, const char *b) {
    if (!a || !b) return 0;
    while (*a && *b) {
        if (*a != *b) return 0;
        a++; b++;
    }
    return *a == *b;
}

static void wt_strcpy_lim(char *dst, const char *src, size_t cap) {
    if (cap == 0) return;
    size_t i = 0;
    while (src && src[i] && i + 1 < cap) {
        dst[i] = src[i];
        i++;
    }
    dst[i] = '\0';
}

static uint32_t wt_parse_u32(const char *s, uint32_t def) {
    if (!s || *s < '0' || *s > '9') return def;
    uint64_t v = 0;
    while (*s >= '0' && *s <= '9') {
        v = v * 10ULL + (uint64_t)(*s - '0');
        if (v > 0xFFFFFFFFULL) return 0xFFFFFFFFu;
        s++;
    }
    return (uint32_t)v;
}

static void wt_write_all(int fd, const void *buf, size_t len) {
    const uint8_t *p = (const uint8_t *)buf;
    size_t off = 0;
    while (off < len) {
        int64_t r = wt_sc3(SYS_write, fd, (int64_t)(p + off), (int64_t)(len - off));
        if (r == -4) continue; /* retry on EINTR */
        if (r <= 0) {
            if (fd != 2) g_io_err = 1u;
            break;
        }
        off += (size_t)r;
    }
    if (off != len && fd != 2) g_io_err = 1u;
}

/* Buffered file writer */
typedef struct {
    int      fd;
    size_t   pos;
    uint64_t total;
    uint8_t *buf;
    size_t   cap;
} WtWriter;

static void wt_w_init(WtWriter *w, int fd, uint8_t *buf, size_t cap) {
    w->fd = fd;
    w->pos = 0;
    w->total = 0;
    w->buf = buf;
    w->cap = cap;
}

static void wt_w_flush(WtWriter *w) {
    if (w->fd >= 0 && w->pos > 0) {
        wt_write_all(w->fd, w->buf, w->pos);
        w->total += w->pos;
        w->pos = 0;
    }
}

static void wt_w_bytes(WtWriter *w, const void *data, size_t len) {
    if (w->fd < 0 || len == 0) return;
    const uint8_t *p = (const uint8_t *)data;
    while (len > 0) {
        size_t avail = w->cap - w->pos;
        if (avail == 0) {
            wt_w_flush(w);
            avail = w->cap;
        }
        size_t take = len < avail ? len : avail;
        wt_memcpy(w->buf + w->pos, p, take);
        w->pos += take;
        p += take;
        len -= take;
    }
}

static void wt_w_str(WtWriter *w, const char *s) {
    wt_w_bytes(w, s, wt_strlen(s));
}

static void wt_w_u64_dec(WtWriter *w, uint64_t v) {
    char tmp[32];
    size_t n = 0;
    if (v == 0) {
        tmp[n++] = '0';
    } else {
        while (v > 0) {
            tmp[n++] = (char)('0' + (v % 10ULL));
            v /= 10ULL;
        }
        for (size_t i = 0; i < n / 2; i++) {
            char c = tmp[i]; tmp[i] = tmp[n - 1 - i]; tmp[n - 1 - i] = c;
        }
    }
    wt_w_bytes(w, tmp, n);
}

static void wt_stderr_str(const char *s) {
    wt_write_all(2, s, wt_strlen(s));
}

static void wt_stderr_u64(uint64_t v) {
    char tmp[32];
    size_t n = 0;
    if (v == 0) tmp[n++] = '0';
    else {
        while (v > 0) { tmp[n++] = (char)('0' + (v % 10ULL)); v /= 10ULL; }
        for (size_t i = 0; i < n / 2; i++) {
            char c = tmp[i]; tmp[i] = tmp[n - 1 - i]; tmp[n - 1 - i] = c;
        }
    }
    wt_write_all(2, tmp, n);
}

/* ---- Environment parser (/proc/self/environ) ---- */
static size_t g_env_len = 0;

static void wt_load_environ(void) {
    g_env_len = 0;
    int64_t fd = wt_sc3(SYS_open, (int64_t)"/proc/self/environ", O_RDONLY, 0);
    if (fd < 0) return;
    while (g_env_len + 1 < WT_ENV_BUF_SZ) {
        int64_t r = wt_sc3(SYS_read, fd, (int64_t)(g_env_buf + g_env_len),
                           (int64_t)(WT_ENV_BUF_SZ - 1 - g_env_len));
        if (r <= 0) break;
        g_env_len += (size_t)r;
    }
    wt_sc1(SYS_close, fd);
    g_env_buf[g_env_len] = '\0';
}

static const char *wt_getenv(const char *key) {
    size_t klen = wt_strlen(key);
    size_t i = 0;
    while (i < g_env_len) {
        const char *entry = g_env_buf + i;
        size_t elen = wt_strlen(entry);
        if (elen > klen && entry[klen] == '=') {
            size_t j = 0;
            while (j < klen && entry[j] == key[j]) j++;
            if (j == klen) return entry + klen + 1;
        }
        i += elen + 1;
    }
    return NULL;
}

/* ---- Signal handler for PLASM_WTRACE_SIG=1 (SIGUSR2) ---- */
__attribute__((naked)) static void wt_sig_restorer(void) {
    __asm__ volatile("mov $15, %%rax\n\tsyscall\n" ::: "memory");
}

static void wt_sigusr2_handler(int sig) {
    (void)sig;
    /* Async-signal-safe: only set atomic request flags; latched at next step boundary. */
    if (!g_sig_armed) {
        g_sig_req_start = 1u;
    } else {
        g_sig_req_stop = 1u;
    }
}

static void wt_install_sigusr2(void) {
    struct wt_sigaction sa;
    sa.sa_handler = wt_sigusr2_handler;
    sa.sa_flags = SA_RESTORER | SA_RESTART;
    sa.sa_restorer = wt_sig_restorer;
    sa.sa_mask = 0;
    wt_sc4(SYS_rt_sigaction, SIGUSR2, (int64_t)&sa, 0, 8);
}

/* ---- Calibration helper (ONLY called outside capture!) ---- */
static void wt_sample_calib(WtCalib *dst, uint32_t gpu) {
    uint64_t out4[4] = {0, 0, 0, 0};
    uint64_t t0 = wt_rdtsc();
    uint64_t m0 = wt_mono_ns();
    int rc = kp_clock(gpu, out4);
    uint64_t m1 = wt_mono_ns();
    uint64_t t1 = wt_rdtsc();
    dst->gpu = gpu;
    dst->valid = (rc == 0) ? 1u : 0u;
    dst->dev_ticks = out4[0];
    dst->host_raw  = out4[1];
    dst->host_boot = out4[2];
    dst->host_freq = out4[3];
    dst->mono0 = m0;
    dst->mono1 = m1;
    dst->tsc0  = t0;
    dst->tsc1  = t1;
}

/* ---- String & kernel name tables ---- */
static void wt_track_string(const char *s) {
    if (!s) return;
    for (uint32_t i = 0; i < g_n_strs; i++) {
        if (g_strs[i] == s) return;
    }
    if (g_n_strs < WT_MAX_STRINGS) {
        g_strs[g_n_strs++] = s;
    }
}

static const char *wt_find_kname(uint64_t code_va) {
    for (uint32_t i = 0; i < g_n_knames; i++) {
        if (g_knames[i].code_va == code_va) return g_knames[i].name;
    }
    return "unknown";
}

static const char *wt_status_str(uint32_t st) {
    switch (st) {
    case WT_ST_OK:            return "ok";
    case WT_ST_DROPPED_LARGE: return "dropped_large";
    case WT_ST_DROPPED_OOM:   return "dropped_oom";
    case WT_ST_EXHAUSTED:     return "exhausted";
    case WT_ST_MISSING_WAVES: return "missing_waves";
    case WT_ST_BAD_ORDER:     return "bad_order";
    default:                  return "no_stamp";
    }
}

/*
 * Step-boundary latch called at the start of each CB serve loop iteration (before kps_http)
 * and before each measured step-bench iteration. Latches pending SIGUSR2 requests and
 * opens/closes the capture window cleanly between complete steps so host begin/end pairs
 * never straddle the window boundary.
 */
void wtrace_step_boundary(void) {
    if (!g_wtrace_on) return;
    g_boundary_driven = 1u;
    if (g_wtrace_paused) {
        g_boundary_active = 0u;
        return;
    }
    if (g_boundary_active) {
        g_boundary_steps++;
        if (g_sig_req_stop) {
            g_sig_req_stop = 0u;
            g_sig_armed = 0u;
            g_boundary_active = 0u;
            g_window_closed = 1u;
            return;
        }
        if (g_num_steps > 0u && g_boundary_steps >= g_num_steps) {
            g_boundary_active = 0u;
            g_window_closed = 1u;
            return;
        }
        return;
    }
    if (g_window_closed) return;
    if (g_sig_mode) {
        if (g_sig_req_start) {
            g_sig_req_start = 0u;
            g_sig_armed = 1u;
            g_boundary_steps = 0u;
            g_boundary_active = 1u;
        }
        return;
    }
    g_boundary_seen++;
    uint32_t eff_step = g_prof_step + 1u;
    if (eff_step >= g_start_step || g_boundary_seen >= g_start_step) {
        g_boundary_steps = 0u;
        g_boundary_active = 1u;
    }
}

/* ---- Capture window predicate (O(1), branch-only) ---- */
static inline int wt_in_window(uint32_t step) {
    if (g_wtrace_paused) return 0;
    if (g_window_closed) return 0;
    if (g_boundary_driven) return g_boundary_active != 0u;
    if (g_sig_mode) {
        if (g_sig_req_start) {
            g_sig_req_start = 0u;
            g_sig_armed = 1u;
            g_start_step = step;
        }
        if (g_sig_req_stop) {
            g_sig_req_stop = 0u;
            g_window_closed = 1u;
            return 0;
        }
        if (!g_sig_armed) return 0;
    }
    if (step < g_start_step) return 0;
    if (g_num_steps > 0 && step >= g_start_step + g_num_steps) {
        g_window_closed = 1;
        return 0;
    }
    return 1;
}

/* ============================================================================
 * Public API called from kfd_mgpu.asm / muse_batch_816b.asm / muse_step_bench.c
 * ============================================================================ */

void wtrace_register_ka_range(uint32_t gpu, uint64_t lo, uint64_t hi) {
    if (gpu < WT_MAX_GPUS) {
        g_ka_lo[gpu] = lo;
        g_ka_hi[gpu] = hi;
    }
}

void wtrace_register_kernel(uint64_t code_va, const char *name) {
    if (!code_va || !name) return;
    for (uint32_t i = 0; i < g_n_knames; i++) {
        if (g_knames[i].code_va == code_va) {
            g_knames[i].name = name;
            return;
        }
    }
    if (g_n_knames < WT_MAX_KNAMES) {
        g_knames[g_n_knames].code_va = code_va;
        g_knames[g_n_knames].name = name;
        g_n_knames++;
    }
}

int wtrace_init(uint32_t n_gpus) {
    if (n_gpus == 0 || n_gpus > WT_MAX_GPUS) return 0;
    g_n_gpus = n_gpus;
    g_wtrace_on = 0;
    g_wtrace_paused = 0;
    g_flushed = 0;
    g_exhausted = 0;
    g_exhaust_step = 0;
    g_window_closed = 0;
    g_n_launches = 0;
    g_n_host_evs = 0;
    g_seq = 0;
    g_launches_overflow = 0;
    g_host_overflow = 0;
    g_sig_req_start = 0;
    g_sig_req_stop = 0;
    g_sig_armed = 0;
    g_boundary_driven = 0;
    g_boundary_active = 0;
    g_boundary_steps = 0;
    g_boundary_seen = 0;
    g_host_depth = 0;

    wt_load_environ();
    const char *v_kprof = wt_getenv("PLASM_KPROF");
    if (v_kprof && v_kprof[0] && !wt_streq(v_kprof, "0")) {
        wt_stderr_str("[wtrace] ERROR: PLASM_KPROF is forbidden in trace build\n");
        return -22;
    }
    const char *v_mode = wt_getenv("PLASM_WTRACE");
    g_mode = wt_parse_u32(v_mode, 0);
    if (g_mode == 0) return 0;

    g_start_step = wt_parse_u32(wt_getenv("PLASM_WTRACE_START_STEP"), (g_mode >= 2u) ? 0u : 1u);
    g_num_steps  = wt_parse_u32(wt_getenv("PLASM_WTRACE_STEPS"), 8u);
    g_sig_mode   = wt_parse_u32(wt_getenv("PLASM_WTRACE_SIG"), 0u);
    g_arena_mb   = wt_parse_u32(wt_getenv("PLASM_WTRACE_ARENA_MB"), 128u);
    if (g_arena_mb < 1u) g_arena_mb = 1u;
    if (g_arena_mb > 512u) g_arena_mb = 512u;
    g_max_waves  = wt_parse_u32(wt_getenv("PLASM_WTRACE_MAX_WAVES"), 16384u);
    if (g_max_waves < 1u) g_max_waves = 1u;

    const char *v_out = wt_getenv("PLASM_WTRACE_OUT");
    wt_strcpy_lim(g_out_path, (v_out && v_out[0]) ? v_out : "plasm_wtrace.bin", sizeof(g_out_path));

    const char *v_waves = wt_getenv("PLASM_WTRACE_WAVES");
    if (v_waves && wt_streq(v_waves, "none")) {
        g_waves_enabled = 0;
        g_waves_path[0] = '\0';
    } else if (v_waves && v_waves[0]) {
        g_waves_enabled = 1;
        wt_strcpy_lim(g_waves_path, v_waves, sizeof(g_waves_path));
    } else {
        g_waves_enabled = 1;
        wt_strcpy_lim(g_waves_path, g_out_path, sizeof(g_waves_path) - 16);
        size_t l = wt_strlen(g_waves_path);
        const char *suf = ".waves.csv";
        size_t sl = wt_strlen(suf);
        if (l + sl + 1 < sizeof(g_waves_path)) {
            wt_memcpy(g_waves_path + l, suf, sl + 1);
        }
    }

    const char *v_raw = wt_getenv("PLASM_WTRACE_RAW");
    if (v_raw && wt_streq(v_raw, "none")) {
        g_raw_enabled = 0;
        g_raw_path[0] = '\0';
    } else if (v_raw && v_raw[0]) {
        g_raw_enabled = 1;
        wt_strcpy_lim(g_raw_path, v_raw, sizeof(g_raw_path));
    } else {
        g_raw_enabled = 1;
        wt_strcpy_lim(g_raw_path, g_out_path, sizeof(g_raw_path) - 16);
        size_t l = wt_strlen(g_raw_path);
        const char *suf = ".raw.bin";
        size_t sl = wt_strlen(suf);
        if (l + sl + 1 < sizeof(g_raw_path)) {
            wt_memcpy(g_raw_path + l, suf, sl + 1);
        }
    }

    /* Pre-allocate and pre-fault host tables ONCE so capture incurs zero page faults */
    size_t l_bytes = (size_t)WT_MAX_LAUNCHES * sizeof(WtLaunch);
    size_t h_bytes = (size_t)WT_MAX_HOST_EVS * sizeof(WtHostEv);
    g_launches = (WtLaunch *)wt_mmap_anon(l_bytes);
    g_host_evs = (WtHostEv *)wt_mmap_anon(h_bytes);
    if (!g_launches || !g_host_evs) {
        wt_stderr_str("[wtrace] ERROR: host mmap failed\n");
        return -1;
    }
    for (size_t off = 0; off < l_bytes; off += 4096) ((volatile uint8_t *)g_launches)[off] = 0;
    for (size_t off = 0; off < h_bytes; off += 4096) ((volatile uint8_t *)g_host_evs)[off] = 0;

    /* Allocate and pre-zero per-GPU VRAM stamp arenas ONCE before capture */
    uint64_t arena_bytes = (uint64_t)g_arena_mb * 1024ULL * 1024ULL;
    g_arena_cap = (uint32_t)(arena_bytes / 16ULL);
    for (uint32_t g = 0; g < g_n_gpus; g++) {
        g_arena_cur[g] = 0;
        uint64_t va = kfd_mgpu_alloc_vram(g, arena_bytes, KFD_ALLOC_VRAM_PUBLIC);
        if (!va) {
            wt_stderr_str("[wtrace] ERROR: VRAM arena alloc failed\n");
            return -2;
        }
        g_arena_va[g] = va;
        wt_memset_zero64((void *)(uintptr_t)va, (size_t)arena_bytes);
    }
    __asm__ volatile("sfence" ::: "memory");

    /* Pre-capture K_CALIB sample #1 (one per GPU) */
    for (uint32_t g = 0; g < g_n_gpus; g++) {
        wt_sample_calib(&g_calib0[g], g);
    }

    if (g_sig_mode) wt_install_sigusr2();

    g_wtrace_on = 1;
    wt_stderr_str("[wtrace] enabled mode="); wt_stderr_u64(g_mode);
    wt_stderr_str(" start_step="); wt_stderr_u64(g_start_step);
    wt_stderr_str(" steps="); wt_stderr_u64(g_num_steps);
    wt_stderr_str(" arena_mb="); wt_stderr_u64(g_arena_mb);
    wt_stderr_str(" max_waves="); wt_stderr_u64(g_max_waves);
    wt_stderr_str(" out="); wt_stderr_str(g_out_path);
    wt_stderr_str("\n");
    return 1;
}

/*
 * O(1) enqueue hook called from kfd_mgpu.asm .enq_common BEFORE doorbell ring.
 * ZERO VRAM reads, ZERO clears, ZERO ioctls, ZERO syscalls.
 */
void wtrace_on_enqueue(uint32_t gpu, uint64_t code_va, uint64_t ka_va,
                       uint32_t grid_x, uint32_t block_x, uint32_t flags,
                       uint32_t tag, uint32_t step) {
    if (gpu >= g_n_gpus) return;
    int in_cb_ka = (ka_va >= g_ka_lo[gpu] + 64ULL && ka_va < g_ka_hi[gpu]);

    /* Defensively ensure prefix is zero whenever not stamping */
    if (!g_wtrace_on || !wt_in_window(step)) {
        if (in_cb_ka) {
            *(volatile uint64_t *)(uintptr_t)(ka_va - 16ULL) = 0ULL;
            *(volatile uint64_t *)(uintptr_t)(ka_va - 8ULL)  = 0ULL;
        }
        return;
    }

    uint32_t bx = block_x ? block_x : 1u;
    uint32_t wpg = (bx + 31u) >> 5;
    uint64_t n_groups = ((uint64_t)grid_x + (uint64_t)bx - 1ULL) / (uint64_t)bx;
    uint64_t n_waves64 = n_groups * (uint64_t)wpg;
    uint32_t n_waves = (n_waves64 > 0xFFFFFFFFULL) ? 0xFFFFFFFFu : (uint32_t)n_waves64;

    uint32_t status = WT_ST_OK;
    uint32_t stamp_off = 0xFFFFFFFFu;

    if (!in_cb_ka) {
        status = WT_ST_NO_STAMP;
    } else if (g_exhausted) {
        status = WT_ST_EXHAUSTED;
        *(volatile uint64_t *)(uintptr_t)(ka_va - 16ULL) = 0ULL;
        *(volatile uint64_t *)(uintptr_t)(ka_va - 8ULL)  = 0ULL;
    } else if (n_waves == 0 || n_waves64 > (uint64_t)g_max_waves) {
        status = WT_ST_DROPPED_LARGE;
        *(volatile uint64_t *)(uintptr_t)(ka_va - 16ULL) = 0ULL;
        *(volatile uint64_t *)(uintptr_t)(ka_va - 8ULL)  = 0ULL;
    } else if ((uint64_t)g_arena_cur[gpu] + n_waves64 > (uint64_t)g_arena_cap) {
        /* Latch exhaustion across all GPUs to avoid partial-capture bias */
        g_exhausted = 1;
        g_exhaust_step = step;
        status = WT_ST_DROPPED_OOM;
        *(volatile uint64_t *)(uintptr_t)(ka_va - 16ULL) = 0ULL;
        *(volatile uint64_t *)(uintptr_t)(ka_va - 8ULL)  = 0ULL;
    } else {
        stamp_off = g_arena_cur[gpu];
        g_arena_cur[gpu] += n_waves;
        uint64_t stamp_base = g_arena_va[gpu] + (uint64_t)stamp_off * 16ULL;
        *(volatile uint64_t *)(uintptr_t)(ka_va - 16ULL) = stamp_base;
        *(volatile uint32_t *)(uintptr_t)(ka_va - 8ULL)  = wpg;
        *(volatile uint32_t *)(uintptr_t)(ka_va - 4ULL)  = n_waves;
    }

    uint32_t idx = g_n_launches;
    if (idx < WT_MAX_LAUNCHES) {
        WtLaunch *L = &g_launches[idx];
        L->code_va   = code_va;
        L->enq_tsc   = wt_rdtsc();
        L->gpu       = gpu;
        L->step      = step;
        L->tag       = tag;
        L->flags     = flags;
        L->grid_x    = grid_x;
        L->block_x   = block_x;
        L->wpg       = wpg;
        L->n_waves   = n_waves;
        L->stamp_off = stamp_off;
        L->status    = status;
        L->seq       = g_seq++;
        g_n_launches = idx + 1u;
    } else {
        g_launches_overflow++;
        /* Also suppress stamping if we cannot record launch metadata */
        if (in_cb_ka && status == WT_ST_OK) {
            *(volatile uint64_t *)(uintptr_t)(ka_va - 16ULL) = 0ULL;
            *(volatile uint64_t *)(uintptr_t)(ka_va - 8ULL)  = 0ULL;
        }
    }
}

static void wt_host_record(const char *name, uint32_t flag) {
    if (!g_wtrace_on || !name) return;
    uint32_t step = g_prof_step;
    if (flag == 1u) {
        /* Never emit a dangling end without a matching begin; always close open begins. */
        if (g_host_depth == 0u) return;
        g_host_depth--;
    } else {
        if (!wt_in_window(step)) return;
        if (flag == 0u) g_host_depth++;
    }
    wt_track_string(name);
    uint32_t idx = g_n_host_evs;
    if (idx < WT_MAX_HOST_EVS) {
        WtHostEv *H = &g_host_evs[idx];
        H->tsc      = wt_rdtsc();
        H->name_ptr = (uint64_t)(uintptr_t)name;
        H->step     = step;
        H->tag      = g_prof_tag;
        H->flag     = flag;
        H->pad      = 0;
        g_n_host_evs = idx + 1u;
    } else {
        g_host_overflow++;
    }
}

void wtrace_host_begin(const char *name) { wt_host_record(name, 0u); }
void wtrace_host_end(const char *name)   { wt_host_record(name, 1u); }
void wtrace_host_mark(const char *name)  { wt_host_record(name, 2u); }

/* ---- tools/prof v1 record emitters (ONLY called post-capture in flush/fini!) ---- */

static void wt_emit_qwords(WtWriter *w, const uint64_t *q, size_t nq) {
    wt_w_bytes(w, q, nq * 8u);
}

static void wt_emit_var_rec(WtWriter *w, uint32_t kind, uint64_t key, const void *payload, size_t nbytes) {
    uint64_t hdr[3];
    hdr[0] = (uint64_t)kind;
    hdr[1] = key;
    hdr[2] = (uint64_t)nbytes;
    wt_emit_qwords(w, hdr, 3);
    wt_w_bytes(w, payload, nbytes);
    size_t pad = ((nbytes + 7u) & ~7u) - nbytes;
    if (pad) {
        uint64_t z = 0;
        wt_w_bytes(w, &z, pad);
    }
}

static void wt_emit_calib(WtWriter *w, const WtCalib *c) {
    if (!c->valid) return;
    uint64_t q[9];
    q[0] = (uint64_t)WT_K_CALIB | ((uint64_t)(c->gpu & 0xFFu) << 8);
    q[1] = c->dev_ticks;
    q[2] = c->host_raw;
    q[3] = c->host_boot;
    q[4] = c->host_freq;
    q[5] = c->mono0;
    q[6] = c->mono1;
    q[7] = c->tsc0;
    q[8] = c->tsc1;
    wt_emit_qwords(w, q, 9);
}

/*
 * Post-capture harvest & write. MUST be called ONLY when all GPUs are idle/synced
 * (from wtrace_fini or explicitly outside a timed benchmark loop).
 */
void wtrace_flush_now(void) {
    if (!g_wtrace_on || g_flushed) return;
    /* Permanently stop capture before harvest so no further stamps or events can occur. */
    g_wtrace_on = 0;
    g_window_closed = 1;
    g_boundary_active = 0;
    g_flushed = 1;

    /* Post-capture K_CALIB sample #2 (one per GPU) */
    for (uint32_t g = 0; g < g_n_gpus; g++) {
        wt_sample_calib(&g_calib1[g], g);
    }

    int64_t fd = wt_sc3(SYS_open, (int64_t)g_out_path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) {
        wt_stderr_str("[wtrace] ERROR: cannot open output file: ");
        wt_stderr_str(g_out_path);
        wt_stderr_str("\n");
        return;
    }

    int64_t wfd = -1;
    static uint8_t waves_io_buf[WT_IO_BUF_SZ];
    WtWriter wbin, wcsv;
    wt_w_init(&wbin, (int)fd, g_io_buf, sizeof(g_io_buf));
    if (g_waves_enabled && g_waves_path[0]) {
        wfd = wt_sc3(SYS_open, (int64_t)g_waves_path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    }
    wt_w_init(&wcsv, (int)wfd, waves_io_buf, sizeof(waves_io_buf));

    /* 1. K_HEADER */
    uint64_t hdr[8];
    hdr[0] = (uint64_t)WT_K_HEADER;
    /* Magic 'PLASMPRF' little-endian */
    hdr[1] = 0x4652504D53414C50ULL;
    hdr[2] = WT_FILE_VERSION;
    hdr[3] = (uint64_t)g_n_gpus;
    hdr[4] = (uint64_t)g_arena_cap;
    hdr[5] = 0ULL;
    hdr[6] = (uint64_t)wt_sc1(SYS_getpid, 0);
    hdr[7] = (uint64_t)g_mode;
    wt_emit_qwords(&wbin, hdr, 8);

    /* 2. K_BACKEND */
    const char *bname = "gfx1250-kfd-wtrace";
    wt_emit_var_rec(&wbin, WT_K_BACKEND, 100000000ULL, bname, wt_strlen(bname));

    /* 3. K_KNAME */
    for (uint32_t i = 0; i < g_n_knames; i++) {
        wt_emit_var_rec(&wbin, WT_K_KNAME, g_knames[i].code_va,
                        g_knames[i].name, wt_strlen(g_knames[i].name));
    }

    /* 4. K_STRING */
    for (uint32_t i = 0; i < g_n_strs; i++) {
        wt_emit_var_rec(&wbin, WT_K_STRING, (uint64_t)(uintptr_t)g_strs[i],
                        g_strs[i], wt_strlen(g_strs[i]));
    }

    /* 5. K_CALIB (both pre-capture and post-capture samples for each GPU) */
    for (uint32_t g = 0; g < g_n_gpus; g++) {
        wt_emit_calib(&wbin, &g_calib0[g]);
        wt_emit_calib(&wbin, &g_calib1[g]);
    }

    /* 6. K_HOST */
    for (uint32_t i = 0; i < g_n_host_evs; i++) {
        const WtHostEv *H = &g_host_evs[i];
        uint64_t q[4];
        q[0] = (uint64_t)WT_K_HOST | ((uint64_t)(H->flag & 0xFFu) << 16) | ((uint64_t)H->tag << 32);
        q[1] = H->tsc;
        q[2] = H->name_ptr;
        q[3] = (uint64_t)H->step;
        wt_emit_qwords(&wbin, q, 4);
    }

    /* 7. Harvest VRAM stamp arena ONCE -> K_DISPATCH + .waves.csv */
    if (wfd >= 0) {
        wt_w_str(&wcsv,
            "idx,gpu,step,phase,layer,aux,kernel,grid_x,block_x,wpg,n_waves,n_written,"
            "valid,status,min_start,last_start,first_end,max_end,launch_skew_ticks,"
            "tail_skew_ticks,dur_ticks,enq_tsc,flags\n");
    }

    uint64_t n_valid = 0, n_invalid = 0;
    uint64_t n_drop_large = 0, n_drop_oom = 0, n_drop_exh = 0, n_no_stamp = 0;

    for (uint32_t i = 0; i < g_n_launches; i++) {
        WtLaunch *L = &g_launches[i];
        uint32_t n_written = 0;
        uint32_t n_bad_order = 0;
        uint32_t n_half = 0;
        uint64_t min_s = ~0ULL, max_s = 0ULL;
        uint64_t min_e = ~0ULL, max_e = 0ULL;
        uint32_t final_status = L->status;
        uint32_t valid = 0;

        if (L->status == WT_ST_OK && L->stamp_off != 0xFFFFFFFFu && L->n_waves > 0) {
            const volatile uint64_t *slots =
                (const volatile uint64_t *)(uintptr_t)(g_arena_va[L->gpu] + (uint64_t)L->stamp_off * 16ULL);
            for (uint32_t w = 0; w < L->n_waves; w++) {
                uint64_t s = slots[w * 2u + 0u];
                uint64_t e = slots[w * 2u + 1u];
                if (s == 0ULL && e == 0ULL) continue;
                if (s == 0ULL || e == 0ULL) {
                    n_half++;
                    continue;
                }
                if (e < s) {
                    n_bad_order++;
                    continue;
                }
                n_written++;
                if (s < min_s) min_s = s;
                if (s > max_s) max_s = s;
                if (e < min_e) min_e = e;
                if (e > max_e) max_e = e;
            }
            if (n_written == L->n_waves && n_bad_order == 0 && n_half == 0) {
                valid = 1;
                final_status = WT_ST_OK;
                n_valid++;

                /* Emit valid K_DISPATCH record */
                uint64_t q[7];
                q[0] = (uint64_t)WT_K_DISPATCH
                     | ((uint64_t)(L->gpu & 0xFFu) << 8)
                     | ((uint64_t)(L->flags & 0xFFu) << 16)
                     | ((uint64_t)L->tag << 32);
                q[1] = min_s;
                q[2] = max_e;
                q[3] = L->code_va;
                q[4] = L->enq_tsc;
                q[5] = (uint64_t)L->step | ((uint64_t)L->grid_x << 32);
                q[6] = (uint64_t)(L->block_x & 0xFFFFu);
                wt_emit_qwords(&wbin, q, 7);
            } else {
                valid = 0;
                final_status = (n_bad_order > 0) ? WT_ST_BAD_ORDER : WT_ST_MISSING_WAVES;
                n_invalid++;
            }
        } else {
            if (L->status == WT_ST_DROPPED_LARGE) n_drop_large++;
            else if (L->status == WT_ST_DROPPED_OOM) n_drop_oom++;
            else if (L->status == WT_ST_EXHAUSTED) n_drop_exh++;
            else n_no_stamp++;
        }

        if (wfd >= 0) {
            uint32_t layer = L->tag & 0xFFu;
            uint32_t phase = (L->tag >> 8) & 0xFFu;
            uint32_t aux   = (L->tag >> 16) & 0xFFFFu;
            uint64_t ms = valid ? min_s : 0ULL;
            uint64_t ls = valid ? max_s : 0ULL;
            uint64_t fe = valid ? min_e : 0ULL;
            uint64_t me = valid ? max_e : 0ULL;
            uint64_t lskew = valid ? (ls - ms) : 0ULL;
            uint64_t tskew = valid ? (me - fe) : 0ULL;
            uint64_t dur   = valid ? (me - ms) : 0ULL;

            wt_w_u64_dec(&wcsv, i); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->gpu); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->step); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, phase); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, layer); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, aux); wt_w_str(&wcsv, ",");
            wt_w_str(&wcsv, wt_find_kname(L->code_va)); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->grid_x); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->block_x); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->wpg); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->n_waves); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, n_written); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, valid); wt_w_str(&wcsv, ",");
            wt_w_str(&wcsv, wt_status_str(final_status)); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, ms); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, ls); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, fe); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, me); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, lskew); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, tskew); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, dur); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->enq_tsc); wt_w_str(&wcsv, ",");
            wt_w_u64_dec(&wcsv, L->flags); wt_w_str(&wcsv, "\n");
        }
    }

    /* 8. K_STATS */
    uint64_t total_dropped = n_drop_large + n_drop_oom + n_drop_exh + n_no_stamp +
                             n_invalid + g_launches_overflow;
    uint64_t st[4];
    st[0] = (uint64_t)WT_K_STATS;
    st[1] = total_dropped;
    st[2] = wt_rdtsc();
    st[3] = (uint64_t)g_prof_step;
    wt_emit_qwords(&wbin, st, 4);

    wt_w_flush(&wbin);
    wt_sc1(SYS_close, fd);
    if (wfd >= 0) {
        wt_w_flush(&wcsv);
        wt_sc1(SYS_close, wfd);
    }

    /* 9. Dump complete raw launch table + used per-GPU wave arenas for offline analysis */
    uint64_t raw_total = 0;
    if (g_raw_enabled && g_raw_path[0]) {
        int64_t rfd = wt_sc3(SYS_open, (int64_t)g_raw_path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
        if (rfd >= 0) {
            WtWriter wraw;
            wt_w_init(&wraw, (int)rfd, g_io_buf, sizeof(g_io_buf));
            uint64_t rhdr[4];
            rhdr[0] = 0x5741524D53414C50ULL; /* "PLASMRAW" little-endian */
            rhdr[1] = 1ULL | ((uint64_t)g_n_gpus << 32);
            rhdr[2] = (uint64_t)g_n_launches;
            rhdr[3] = (uint64_t)sizeof(WtLaunch);
            wt_emit_qwords(&wraw, rhdr, 4);
            for (uint32_t g = 0; g < g_n_gpus; g++) {
                uint64_t u = (uint64_t)g_arena_cur[g];
                wt_w_bytes(&wraw, &u, 8);
            }
            if (g_n_launches > 0) {
                wt_w_bytes(&wraw, g_launches, (size_t)g_n_launches * sizeof(WtLaunch));
            }
            for (uint32_t g = 0; g < g_n_gpus; g++) {
                uint64_t used_slots = (uint64_t)g_arena_cur[g];
                const volatile uint64_t *src = (const volatile uint64_t *)(uintptr_t)g_arena_va[g];
                uint64_t chunk[1024]; /* 8 KiB copy chunk for clean uncached BAR reads */
                uint64_t rem_q = used_slots * 2ULL;
                uint64_t off_q = 0;
                while (rem_q > 0) {
                    uint64_t take = rem_q > 1024ULL ? 1024ULL : rem_q;
                    for (uint64_t j = 0; j < take; j++) chunk[j] = src[off_q + j];
                    wt_w_bytes(&wraw, chunk, (size_t)(take * 8ULL));
                    off_q += take;
                    rem_q -= take;
                }
            }
            wt_w_flush(&wraw);
            raw_total = wraw.total;
            wt_sc1(SYS_close, rfd);
        }
    }

    uint64_t max_arena_bytes = 0;
    for (uint32_t g = 0; g < g_n_gpus; g++) {
        uint64_t b = (uint64_t)g_arena_cur[g] * 16ULL;
        if (b > max_arena_bytes) max_arena_bytes = b;
    }

    wt_stderr_str("[wtrace] wrote "); wt_stderr_str(g_out_path);
    wt_stderr_str(" ("); wt_stderr_u64(wbin.total);
    wt_stderr_str(" B, raw="); wt_stderr_u64(raw_total);
    wt_stderr_str(" B): launches="); wt_stderr_u64(g_n_launches);
    wt_stderr_str(" valid="); wt_stderr_u64(n_valid);
    wt_stderr_str(" invalid="); wt_stderr_u64(n_invalid);
    wt_stderr_str(" drop_large="); wt_stderr_u64(n_drop_large);
    wt_stderr_str(" drop_oom="); wt_stderr_u64(n_drop_oom);
    wt_stderr_str(" drop_exh="); wt_stderr_u64(n_drop_exh);
    wt_stderr_str(" host_evs="); wt_stderr_u64(g_n_host_evs);
    wt_stderr_str(" arena_gpu0_B="); wt_stderr_u64((uint64_t)g_arena_cur[0] * 16ULL);
    wt_stderr_str(" arena_max_B="); wt_stderr_u64(max_arena_bytes);
    wt_stderr_str("/"); wt_stderr_u64((uint64_t)g_arena_cap * 16ULL);
    if (g_exhausted) {
        wt_stderr_str(" EXHAUSTED_AT_STEP="); wt_stderr_u64(g_exhaust_step);
    }
    wt_stderr_str("\n");
}

/* Open a fresh capture window for a named step-bench case (keeps prior arena records). */
void wtrace_begin_case(uint32_t expected_steps) {
    if (!g_wtrace_on) return;
    g_wtrace_paused = 0u;
    g_boundary_driven = 1u;
    g_boundary_active = 0u;
    g_boundary_steps = 0u;
    g_boundary_seen = 0u;
    g_window_closed = 0u;
    g_start_step = 1u;
    if (expected_steps > 0u) g_num_steps = expected_steps;
}

/* Close the current named step-bench case and verify expected complete steps were captured. */
int wtrace_end_case(uint32_t expected_steps) {
    if (!g_wtrace_on) return 0;
    uint32_t done = g_boundary_steps + (g_boundary_active ? 1u : 0u);
    g_boundary_active = 0u;
    g_window_closed = 1u;
    g_wtrace_paused = 1u;
    if (expected_steps > 0u && done != expected_steps) {
        wt_stderr_str("[wtrace] ERROR: case captured "); wt_stderr_u64(done);
        wt_stderr_str(" complete steps, expected "); wt_stderr_u64(expected_steps);
        wt_stderr_str("\n");
        return -1;
    }
    return 0;
}

/* idle hold after a GPU wait timeout called from kfd_mgpu_fini if final sync times out:
 * NO harvest, NO teardown, NO exit. */
void wtrace_fault_hold(void) {
    struct wt_sigaction sa;
    sa.sa_handler = SIG_IGN_PTR;
    sa.sa_flags = 0;
    sa.sa_restorer = NULL;
    sa.sa_mask = 0;
    wt_sc4(SYS_rt_sigaction, SIGHUP,  (int64_t)&sa, 0, 8);
    wt_sc4(SYS_rt_sigaction, SIGINT,  (int64_t)&sa, 0, 8);
    wt_sc4(SYS_rt_sigaction, SIGTERM, (int64_t)&sa, 0, 8);
    wt_stderr_str("WAIT FAILED in kfd_mgpu_fini; holding idle (idle hold after a GPU wait timeout)\n");
    for (;;) wt_sc1(SYS_pause, 0);
}

void wtrace_fini(void) {
    wtrace_flush_now();
    if (g_io_err) {
        wt_stderr_str("[wtrace] ERROR: short write or I/O error while writing trace files\n");
    }
    g_wtrace_on = 0;
}
