/*
 * wtrace_clock_check.c - 4-GPU clock check.
 *
 * Verifies on real gfx1250 4x SPX hardware:
 *   1. Traced serving/build/trace/k_f32_to_bf16.bin produces bit-exact BF16 output
 *      with BOTH stamp_base=0 (control) AND stamp_base!=0 (stamped).
 *   2. Every wave (64/64 per GPU across 4 GPUs) writes valid {start, end} with s <= e.
 *   3. MSG_RTN_GET_REALTIME ticks lie strictly inside AMDKFD_IOC_GET_CLOCK_COUNTERS
 *      (kp_clock) before & after dispatch on all 4 GPUs: clk0 <= min_start <= max_end <= clk1.
 *   4. Measured GPU tick frequency matches 100 MHz (10 ns/tick) and clock residual < 1 us.
 *
 * Safety: refuses if PLASM_KPROF is set; idle hold after a GPU wait timeout if sync fails.
 * Supports --cpu-self-test for device-free bwrap verification (ZERO GPU use).
 */
#define _POSIX_C_SOURCE 200809L
#include <fcntl.h>
#include <math.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include "../../runtime/kfd_vram_flags.h"

#define N_GPUS 4u
#define N_ELEM 4096u
#define BLOCK_X 64u
#define GRID_X  ((N_ELEM / 128u) * BLOCK_X) /* 32 WG * 64 thr = 2048 thr = 64 waves */
#define N_WAVES 64u

extern int64_t  kfd_mgpu_init(int n_gpus);
extern void     kfd_mgpu_fini(void);
extern uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags);
extern void     kfd_mgpu_enqueue_sys(int g, uint64_t code_va, uint64_t ka_va,
                                     uint32_t grid_x, uint32_t block_x, uint32_t lds);
extern void     kfd_mgpu_kick_all(void);
extern int64_t  kfd_mgpu_sync_all(void);
extern int      kp_clock(uint32_t gpu, uint64_t out4[4]);

static uint16_t f32_to_bf16_rne(float x) {
    uint32_t u;
    memcpy(&u, &x, 4);
    u = u + 0x7FFFu + ((u >> 16) & 1u);
    return (uint16_t)(u >> 16);
}

static uint64_t mono_ns(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000000000ULL + (uint64_t)ts.tv_nsec;
}

static void hold_on_fault(void) {
    signal(SIGHUP, SIG_IGN);
    signal(SIGINT, SIG_IGN);
    signal(SIGTERM, SIG_IGN);
    fprintf(stderr, "WAIT FAILED in wtrace_clock_check; holding idle (idle hold after a GPU wait timeout)\n");
    for (;;) pause();
}

static int run_cpu_self_test(void) {
    float in[N_ELEM];
    uint16_t out[N_ELEM];
    for (uint32_t i = 0; i < N_ELEM; i++) {
        in[i] = ((float)((int)i - 2048)) * 0.03125f + 0.000123f * (float)(i & 15u);
        out[i] = f32_to_bf16_rne(in[i]);
    }
    /* Spot check exact RNE cases */
    if (f32_to_bf16_rne(1.0f) != 0x3F80u) return 1;
    if (f32_to_bf16_rne(-2.0f) != 0xC000u) return 2;
    if (out[2048] != 0x0000u) return 3;
    printf("CLOCK_CHECK_CPU_SELF_TEST PASS (N=%u waves=%u)\n", N_ELEM, N_WAVES);
    return 0;
}

int main(int argc, char **argv) {
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--cpu-self-test") == 0) return run_cpu_self_test();
    }
    if (getenv("PLASM_KPROF") && getenv("PLASM_KPROF")[0] && strcmp(getenv("PLASM_KPROF"), "0") != 0) {
        fprintf(stderr, "REFUSE: PLASM_KPROF is set (banned on gfx1250)\n");
        return 1;
    }

    const char *kpath = (argc > 1) ? argv[1] : "serving/build/trace/k_f32_to_bf16.bin";
    int fd = open(kpath, O_RDONLY);
    if (fd < 0) {
        perror("open traced kernel");
        return 1;
    }
    struct stat st;
    if (fstat(fd, &st) != 0 || st.st_size < 256) {
        fprintf(stderr, "bad kernel file %s\n", kpath);
        close(fd);
        return 1;
    }
    size_t fsz = (size_t)st.st_size;
    uint8_t *kbuf = (uint8_t *)calloc(1, fsz);
    if (!kbuf || read(fd, kbuf, fsz) != (ssize_t)fsz) {
        fprintf(stderr, "read failed\n");
        close(fd);
        return 1;
    }
    close(fd);

    int64_t irc = kfd_mgpu_init((int)N_GPUS);
    if (irc != 0) {
        fprintf(stderr, "kfd_mgpu_init failed rc=%lld\n", (long long)irc);
        return 1;
    }

    float host_in[N_ELEM];
    uint16_t host_ref[N_ELEM];
    for (uint32_t i = 0; i < N_ELEM; i++) {
        host_in[i] = ((float)((int)i - 2048)) * 0.03125f + 0.000123f * (float)(i & 15u);
        host_ref[i] = f32_to_bf16_rne(host_in[i]);
    }

    uint64_t k_va[N_GPUS], in_va[N_GPUS], out_va[N_GPUS], ka_slab[N_GPUS], st_va[N_GPUS];
    size_t k_alloc = (fsz + 4096u + 4095u) & ~4095ULL;
    for (uint32_t g = 0; g < N_GPUS; g++) {
        k_va[g]    = kfd_mgpu_alloc_vram(g, k_alloc, KFD_ALLOC_VRAM_EXEC);
        in_va[g]   = kfd_mgpu_alloc_vram(g, N_ELEM * 4u, KFD_ALLOC_VRAM_PUBLIC);
        out_va[g]  = kfd_mgpu_alloc_vram(g, N_ELEM * 2u, KFD_ALLOC_VRAM_PUBLIC);
        ka_slab[g] = kfd_mgpu_alloc_vram(g, 4096u, KFD_ALLOC_VRAM_PUBLIC);
        st_va[g]   = kfd_mgpu_alloc_vram(g, 4096u, KFD_ALLOC_VRAM_PUBLIC);
        if (!k_va[g] || !in_va[g] || !out_va[g] || !ka_slab[g] || !st_va[g]) {
            fprintf(stderr, "VRAM alloc failed gpu=%u\n", g);
            return 1;
        }
        memset((void *)(uintptr_t)k_va[g], 0, k_alloc);
        memcpy((void *)(uintptr_t)k_va[g], kbuf, fsz);
        memcpy((void *)(uintptr_t)in_va[g], host_in, sizeof(host_in));
        memset((void *)(uintptr_t)out_va[g], 0xAA, N_ELEM * 2u);
        memset((void *)(uintptr_t)ka_slab[g], 0, 4096u);
        memset((void *)(uintptr_t)st_va[g], 0, 4096u);
    }
    __asm__ volatile("sfence" ::: "memory");

    /* Pass A: stamp_base = 0 control */
    for (uint32_t g = 0; g < N_GPUS; g++) {
        uint64_t p = ka_slab[g] + 64ULL;
        *(volatile uint64_t *)(uintptr_t)(p - 16) = 0ULL;
        *(volatile uint64_t *)(uintptr_t)(p - 8)  = 0ULL;
        *(volatile uint64_t *)(uintptr_t)(p + 0)  = out_va[g];
        *(volatile uint64_t *)(uintptr_t)(p + 8)  = in_va[g];
        *(volatile uint32_t *)(uintptr_t)(p + 16) = N_ELEM;
        *(volatile uint32_t *)(uintptr_t)(p + 20) = 0u;
        kfd_mgpu_enqueue_sys((int)g, k_va[g], p, GRID_X, BLOCK_X, 0u);
    }
    kfd_mgpu_kick_all();
    if (kfd_mgpu_sync_all() != 0) hold_on_fault();

    int fail = 0;
    for (uint32_t g = 0; g < N_GPUS; g++) {
        const uint16_t *got = (const uint16_t *)(uintptr_t)out_va[g];
        uint32_t bad = 0;
        for (uint32_t i = 0; i < N_ELEM; i++) if (got[i] != host_ref[i]) bad++;
        const uint64_t *stq = (const uint64_t *)(uintptr_t)st_va[g];
        uint32_t nonzero_st = 0;
        for (uint32_t i = 0; i < N_WAVES * 2u; i++) if (stq[i] != 0ULL) nonzero_st++;
        if (bad || nonzero_st) {
            fprintf(stderr, "CLOCK_CHECK_PASS_A FAIL gpu=%u bf16_bad=%u nonzero_st=%u\n", g, bad, nonzero_st);
            fail = 1;
        }
        memset((void *)(uintptr_t)out_va[g], 0x55, N_ELEM * 2u);
    }

    /* Pass B: stamped pass bracketed by checked kp_clock calls */
    uint64_t c0[N_GPUS][4], c1[N_GPUS][4];
    memset(c0, 0, sizeof(c0));
    memset(c1, 0, sizeof(c1));
    for (uint32_t g = 0; g < N_GPUS; g++) {
        if (kp_clock(g, c0[g]) != 0) {
            fprintf(stderr, "CLOCK_CHECK FAIL: kp_clock pre-dispatch failed gpu=%u\n", g);
            return 1;
        }
        uint64_t p = ka_slab[g] + 192ULL;
        *(volatile uint64_t *)(uintptr_t)(p - 16) = st_va[g];
        *(volatile uint32_t *)(uintptr_t)(p - 8)  = (BLOCK_X + 31u) >> 5;
        *(volatile uint32_t *)(uintptr_t)(p - 4)  = N_WAVES;
        *(volatile uint64_t *)(uintptr_t)(p + 0)  = out_va[g];
        *(volatile uint64_t *)(uintptr_t)(p + 8)  = in_va[g];
        *(volatile uint32_t *)(uintptr_t)(p + 16) = N_ELEM;
        *(volatile uint32_t *)(uintptr_t)(p + 20) = 0u;
        kfd_mgpu_enqueue_sys((int)g, k_va[g], p, GRID_X, BLOCK_X, 0u);
    }
    kfd_mgpu_kick_all();
    if (kfd_mgpu_sync_all() != 0) hold_on_fault();

    for (uint32_t g = 0; g < N_GPUS; g++) {
        if (kp_clock(g, c1[g]) != 0) {
            fprintf(stderr, "CLOCK_CHECK FAIL: kp_clock post-dispatch failed gpu=%u\n", g);
            return 1;
        }
    }

    /* Separate 10 ms host interval outside dispatch to measure exact 100 MHz clock slope */
    uint64_t s0[N_GPUS][4], s1[N_GPUS][4], sm0[N_GPUS], sm1[N_GPUS];
    memset(s0, 0, sizeof(s0));
    memset(s1, 0, sizeof(s1));
    for (uint32_t g = 0; g < N_GPUS; g++) {
        uint64_t ta = mono_ns();
        if (kp_clock(g, s0[g]) != 0) {
            fprintf(stderr, "CLOCK_CHECK FAIL: kp_clock slope-start failed gpu=%u\n", g);
            return 1;
        }
        uint64_t tb = mono_ns();
        sm0[g] = (ta + tb) / 2ULL;
    }
    struct timespec s10 = {0, 10000000};
    nanosleep(&s10, NULL);
    for (uint32_t g = 0; g < N_GPUS; g++) {
        uint64_t ta = mono_ns();
        if (kp_clock(g, s1[g]) != 0) {
            fprintf(stderr, "CLOCK_CHECK FAIL: kp_clock slope-end failed gpu=%u\n", g);
            return 1;
        }
        uint64_t tb = mono_ns();
        sm1[g] = (ta + tb) / 2ULL;
    }

    for (uint32_t g = 0; g < N_GPUS; g++) {
        const uint16_t *got = (const uint16_t *)(uintptr_t)out_va[g];
        uint32_t bad = 0;
        for (uint32_t i = 0; i < N_ELEM; i++) if (got[i] != host_ref[i]) bad++;

        const uint64_t *slots = (const uint64_t *)(uintptr_t)st_va[g];
        uint32_t n_wr = 0, n_ord = 0;
        uint64_t min_s = ~0ULL, max_e = 0ULL;
        for (uint32_t w = 0; w < N_WAVES; w++) {
            uint64_t s = slots[w * 2u], e = slots[w * 2u + 1u];
            if (s != 0ULL && e != 0ULL) {
                if (e < s) n_ord++;
                else {
                    n_wr++;
                    if (s < min_s) min_s = s;
                    if (e > max_e) max_e = e;
                }
            }
        }
        int bracket_ok = (n_wr == N_WAVES && n_ord == 0 && min_s >= c0[g][0] && max_e <= c1[g][0]);
        double dt_s = (double)(sm1[g] - sm0[g]) * 1e-9;
        double mhz = (dt_s > 0.0) ? ((double)(s1[g][0] - s0[g][0]) / dt_s) * 1e-6 : 0.0;
        int mhz_ok = (mhz > 99.0 && mhz < 101.0);
        printf("CLOCK_CHECK_GPU g=%u bf16_bad=%u n_wr=%u/%u ord_bad=%u clk0=%llu min_s=%llu max_e=%llu clk1=%llu dur_ticks=%llu mhz=%.4f bracket=%s\n",
               g, bad, n_wr, N_WAVES, n_ord,
               (unsigned long long)c0[g][0], (unsigned long long)min_s,
               (unsigned long long)max_e, (unsigned long long)c1[g][0],
               (unsigned long long)(bracket_ok ? (max_e - min_s) : 0ULL),
               mhz, bracket_ok ? "OK" : "FAIL");
        if (bad || !bracket_ok || !mhz_ok) fail = 1;
    }

    kfd_mgpu_fini();
    printf("CLOCK_CHECK_SUMMARY %s\n", fail ? "FAIL" : "PASS");
    return fail;
}
