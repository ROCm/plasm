/*
 * gemm_fp8_m16_n64_sk_parity.c - Standalone 1-GPU parity test harness for
 * k_cb_gemm_fp8_m16_n64_ab_sk (70 Split-K cases covering M=1..16, F32/BF16,
 * fallback paths, exact BF16 RNE ties, and Split-K cancellation order).
 *
 * Usage:
 *   ./gemm_fp8_m16_n64_sk_parity --cpu-self-check
 *   ./gemm_fp8_m16_n64_sk_parity --cand <kernel.bin> [--ref <ref.bin>]
 */
#define _POSIX_C_SOURCE 200809L
#include <inttypes.h>
#include <math.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef uint32_t U;
typedef uint64_t Q;
typedef uint8_t  B;
typedef uint16_t H;

extern int64_t kfd_mgpu_init(int n_gpus);
extern void   *kfd_mgpu_alloc_vram(int gpu, Q size, U flags);
extern int64_t kfd_mgpu_enqueue(int gpu, void *kern_va, void *ka_va,
                                U grid_x, U block_x, U lds_bytes);
extern int64_t kfd_mgpu_sync_all(void);
extern void    kfd_mgpu_fini(void);

#define KFD_ALLOC_VRAM_PUBLIC 0xB0000001u
#define KFD_ALLOC_VRAM_EXEC   0xF0000001u

enum {
    GUARD_BYTES     = 512,
    TAIL_CANARY     = 512,
    KERNEL_LDS      = 34560,
    KERNEL_KA_BYTES = 80,
    KERNEL_BLOCK_X  = 32,
    KA_SLOT_STRIDE  = 256,
    TILE_DONE_BYTES = 4096,
    PARITY_REPEATS  = 2,

    MAX_A_BYTES     = 16u * 10240u,
    MAX_B_BYTES     = 14336u * 8192u,
    MAX_C_BYTES     = 1024u * 1024u,
    MAX_SK_BYTES    = 4u * 1024u * 1024u,
    MAX_SCB_BYTES   = 14336u * 4u,
    MAX_SCA_BYTES   = 256u,

    PAT_RAND        = 0,
    PAT_RNE_TIE     = 1,
    PAT_EDGE        = 2
};

typedef struct __attribute__((packed)) {
    void *C_out;
    void *A;
    void *B;
    U     M;
    U     N;
    U     K;
    U     split_k;
    U     flags;
    U     pad;
    void *scale_B;
    void *scale_A;
    void *sk_partials;
    void *tile_done;
} GemmSkKA;

_Static_assert(sizeof(GemmSkKA) == KERNEL_KA_BYTES, "GemmSkKA must be 80 bytes");

typedef struct {
    const char *name;
    U           M, N, K, sk, flags;
    int         has_sa;
    int         pattern;
} ParityCase;

static const ParityCase PARITY_CASES[] = {
    /* Full M=1..8 sweep on N=512, K=8192 (sk=8) & N=8192, K=10240 (sk=4) */
    { "kv_m1_f32",          1,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m1_bf16",         1,   512,  8192, 8, 1, 1, PAT_RAND },
    { "kv_m2_f32",          2,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m2_bf16",         2,   512,  8192, 8, 1, 1, PAT_RAND },
    { "kv_m3_f32",          3,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m3_bf16",         3,   512,  8192, 8, 1, 1, PAT_RAND },
    { "kv_m4_f32",          4,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m4_bf16",         4,   512,  8192, 8, 1, 1, PAT_RAND },
    { "kv_m5_f32",          5,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m5_bf16",         5,   512,  8192, 8, 1, 1, PAT_RAND },
    { "kv_m6_f32",          6,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m6_bf16",         6,   512,  8192, 8, 1, 1, PAT_RAND },
    { "kv_m7_f32",          7,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m7_bf16",         7,   512,  8192, 8, 1, 1, PAT_RAND },
    { "kv_m8_f32",          8,   512,  8192, 8, 0, 1, PAT_RAND },
    { "kv_m8_bf16",         8,   512,  8192, 8, 1, 1, PAT_RAND },

    { "fc_m1_bf16",         1,  8192, 10240, 4, 1, 1, PAT_RAND },
    { "fc_m2_f32",          2,  8192, 10240, 4, 0, 1, PAT_RAND },
    { "fc_m3_bf16",         3,  8192, 10240, 4, 1, 1, PAT_RAND },
    { "fc_m4_f32",          4,  8192, 10240, 4, 0, 1, PAT_RAND },
    { "fc_m4_bf16",         4,  8192, 10240, 4, 1, 1, PAT_RAND },
    { "fc_m5_f32",          5,  8192, 10240, 4, 0, 1, PAT_RAND },
    { "fc_m6_bf16",         6,  8192, 10240, 4, 1, 1, PAT_RAND },
    { "fc_m7_f32",          7,  8192, 10240, 4, 0, 1, PAT_RAND },
    { "fc_m8_f32",          8,  8192, 10240, 4, 0, 1, PAT_RAND },
    { "fc_m8_bf16",         8,  8192, 10240, 4, 1, 1, PAT_RAND },

    /* Block projections at M=8 (F32 + BF16) + non-8 M */
    { "conv_m8_f32",        8,  2048,  8192, 8, 0, 1, PAT_RAND },
    { "conv_m8_bf16",       8,  2048,  8192, 8, 1, 1, PAT_RAND },
    { "qkv_m8_f32",         8,  2560,  8192, 8, 0, 1, PAT_RAND },
    { "qkv_m8_bf16",        8,  2560,  8192, 8, 1, 1, PAT_RAND },
    { "o_m8_f32",           8,  8192,  2048, 4, 0, 1, PAT_RAND },
    { "o_m8_bf16",          8,  8192,  2048, 4, 1, 1, PAT_RAND },
    { "gu_m8_f32",          8, 14336,  8192, 4, 0, 1, PAT_RAND },
    { "gu_m8_bf16",         8, 14336,  8192, 4, 1, 1, PAT_RAND },
    { "dn_m8_f32",          8,  8192,  7168, 4, 0, 1, PAT_RAND },
    { "dn_m8_bf16",         8,  8192,  7168, 4, 1, 1, PAT_RAND },
    { "conv_m4_bf16",       4,  2048,  8192, 8, 1, 1, PAT_RAND },
    { "o_m3_bf16",          3,  8192,  2048, 4, 1, 1, PAT_RAND },
    { "gu_m7_f32",          7, 14336,  8192, 4, 0, 1, PAT_RAND },
    { "dn_m5_f32",          5,  8192,  7168, 4, 0, 1, PAT_RAND },

    /* Fallback paths: M=9, M=16, scale_A=NULL, N%64!=0, sk=2, sk=1 */
    { "fb_kv_m9_f32",       9,   512,  8192, 8, 0, 1, PAT_RAND },
    { "fb_o_m9_bf16",       9,  8192,  2048, 4, 1, 1, PAT_RAND },
    { "fb_kv_m16_f32",     16,   512,  8192, 8, 0, 1, PAT_RAND },
    { "fb_o_m16_bf16",     16,  8192,  2048, 4, 1, 1, PAT_RAND },
    { "fb_nosa_m8_sk4",     8,   512,  2048, 4, 0, 0, PAT_RAND },
    { "fb_nosa_m4_sk8",     4,   512,  2048, 8, 0, 0, PAT_RAND },
    { "fb_n80_m8_sk4_f32",  8,    80,   512, 4, 0, 1, PAT_RAND },
    { "fb_n80_m5_sk8_bf16", 5,    80,  1024, 8, 1, 1, PAT_RAND },
    { "fb_sk2_m8_f32",      8,   512,   512, 2, 0, 1, PAT_RAND },
    { "fb_sk2_m8_bf16",     8,   512,   512, 2, 1, 1, PAT_RAND },
    { "fb_sk1_m8_f32",      8,   512,   256, 1, 0, 1, PAT_RAND },
    { "fb_sk1_m8_bf16",     8,   512,   256, 1, 1, 1, PAT_RAND },

    /* Exact BF16 RNE halfway ties (+ exact CPU reference) */
    { "rne_m1_sk8_bf16",    1,   512,  1024, 8, 1, 1, PAT_RNE_TIE },
    { "rne_m4_sk8_bf16",    4,   512,  1024, 8, 1, 1, PAT_RNE_TIE },
    { "rne_m7_sk8_bf16",    7,   512,  1024, 8, 1, 1, PAT_RNE_TIE },
    { "rne_m8_sk8_bf16",    8,   512,  1024, 8, 1, 1, PAT_RNE_TIE },
    { "rne_m9_sk8_bf16",    9,   512,  1024, 8, 1, 1, PAT_RNE_TIE },
    { "rne_m4_sk4_bf16",    4,   512,  1024, 4, 1, 1, PAT_RNE_TIE },
    { "rne_m8_sk4_bf16",    8,   512,  1024, 4, 1, 1, PAT_RNE_TIE },
    { "rne_m8_sk8_f32",     8,   512,  1024, 8, 0, 1, PAT_RNE_TIE },

    /* Split-K cancellation order edge cases (verifies exact 0..sk-1 order) */
    { "edge_m1_sk8_f32",    1,   512,  1024, 8, 0, 1, PAT_EDGE },
    { "edge_m4_sk8_f32",    4,   512,  1024, 8, 0, 1, PAT_EDGE },
    { "edge_m4_sk8_bf16",   4,   512,  1024, 8, 1, 1, PAT_EDGE },
    { "edge_m7_sk8_f32",    7,   512,  1024, 8, 0, 1, PAT_EDGE },
    { "edge_m8_sk8_f32",    8,   512,  1024, 8, 0, 1, PAT_EDGE },
    { "edge_m8_sk8_bf16",   8,   512,  1024, 8, 1, 1, PAT_EDGE },
    { "edge_m16_sk8_bf16", 16,   512,  1024, 8, 1, 1, PAT_EDGE },
    { "edge_m4_sk4_bf16",   4,   512,  1024, 4, 1, 1, PAT_EDGE },
    { "edge_m8_sk4_f32",    8,   512,  1024, 4, 0, 1, PAT_EDGE },
    { "edge_m8_sk4_bf16",   8,   512,  1024, 4, 1, 1, PAT_EDGE },
};

enum { N_PARITY_CASES = (int)(sizeof(PARITY_CASES) / sizeof(PARITY_CASES[0])) };

static inline U f32_to_u32(float f) { U u; memcpy(&u, &f, 4); return u; }
static inline float u32_to_f32(U u) { float f; memcpy(&f, &u, 4); return f; }
static inline H f32_bits_to_bf16_rne(U u) {
    return (H)((u + 0x7FFFu + ((u >> 16) & 1u)) >> 16);
}
static inline U read_u32(const B *p) { U v; memcpy(&v, p, 4); return v; }

static Q rng64_state = 0xE91F45779E3779B9ULL;
static Q rnd64(void) {
    Q x = rng64_state;
    x ^= x << 13; x ^= x >> 7; x ^= x << 17;
    rng64_state = x;
    return x;
}

static void fill_rand_fp8(B *dst, size_t n_bytes) {
    size_t n_q = n_bytes / 8u;
    Q *qdst = (Q *)dst;
    for (size_t i = 0; i < n_q; i++) {
        Q r = rnd64();
        qdst[i] = (r & 0x9F9F9F9F9F9F9F9FULL) | 0x2020202020202020ULL;
    }
    for (size_t i = n_q * 8u; i < n_bytes; i++) {
        B r = (B)(rnd64() & 0xFFu);
        dst[i] = (B)((r & 0x9Fu) | 0x20u);
    }
}

static float rand_scale(void) {
    U r = (U)(rnd64() & 0xFFFFFFFFu);
    float mag = 0.053f + (float)((r >> 1) & 1023u) * 0.00029f;
    return (r & 1u) ? -mag : mag;
}

static float fp8_e4m3_to_f32(B x) {
    int sign = (x >> 7) & 1;
    int exp  = (x >> 3) & 15;
    int man  = x & 7;
    float v;
    if (exp == 0) v = ldexpf((float)man, -9);
    else if (exp == 15 && man == 7) return u32_to_f32(0x7FC00000u);
    else v = ldexpf(1.0f + (float)man / 8.0f, exp - 7);
    return sign ? -v : v;
}

static const U RNE_TIE_TABLE[16] = {
    0x3F808000u, 0x3F818000u, 0xBF808000u, 0xBF818000u,
    0x3F807FFFu, 0x3F808001u, 0xBF807FFFu, 0xBF808001u,
    0x3F817FFFu, 0x3F818001u, 0x3F7F8000u, 0x3F7F7FFFu,
    0xBF7F8000u, 0x04808000u, 0x04818000u, 0x7E7F8000u,
};

static void build_rne_tie_inputs(U M, U N, U K, U sk,
                                 B *A_out, B *B_out, float *scB_out, float *scA_out,
                                 U *cpu_ref_f32) {
    U slice_k = K / sk;
    memset(A_out, 0, (size_t)M * K);
    memset(B_out, 0, (size_t)N * K);
    for (U m = 0; m < M; m++) {
        B a_val = (m & 1u) ? 0xB8u : 0x38u;
        for (U s = 0; s < sk; s++) A_out[(size_t)m * K + (size_t)s * slice_k] = a_val;
        float sgn = ((m & 2u) ? -1.0f : 1.0f) * ((m & 1u) ? -1.0f : 1.0f);
        scA_out[m] = sgn / (float)sk;
    }
    for (U n = 0; n < N; n++) {
        for (U s = 0; s < sk; s++) B_out[(size_t)n * K + (size_t)s * slice_k] = 0x38u;
        if (n == N - 2u) scB_out[n] = u32_to_f32(0x00000000u);
        else if (n == N - 1u) scB_out[n] = u32_to_f32(0x80000000u);
        else scB_out[n] = u32_to_f32(RNE_TIE_TABLE[n & 15u]);
    }
    if (cpu_ref_f32) {
        for (U m = 0; m < M; m++) {
            float sum = ((m & 1u) ? -1.0f : 1.0f) * (float)sk;
            for (U n = 0; n < N; n++) {
                float scaled = sum * (scB_out[n] * scA_out[m]);
                cpu_ref_f32[(size_t)m * N + n] = f32_to_u32(scaled);
            }
        }
    }
}

static void build_edge_inputs(U M, U N, U K, U sk,
                              B *A_out, B *B_out, float *scB_out, float *scA_out) {
    U slice_k = K / sk;
    memset(A_out, 0, (size_t)M * K);
    memset(B_out, 0, (size_t)N * K);
    for (U m = 0; m < M; m++) {
        for (U s = 0; s < sk; s++) {
            B *row = A_out + (size_t)m * K + (size_t)s * slice_k;
            if (s == 0u) memset(row, 0x7Eu, slice_k < 128u ? slice_k : 128u);
            else if (s == 1u) { row[0] = 0x30u; row[1] = 0x01u; row[2] = 0x81u; row[3] = 0x80u; }
            else if (s == 2u) memset(row, 0xFEu, slice_k < 128u ? slice_k : 128u);
            else if (s == 3u) { row[0] = (m & 1u) ? 0xBCu : 0x3Cu; row[1] = 0x01u; }
            else { row[0] = (s & 1u) ? 0xA8u : 0x28u; row[1] = (m & 1u) ? 0x80u : 0x00u; }
        }
        static const U sca_edge[8] = {
            0x3F800000u, 0xBF800000u, 0x3E800000u, 0xBF000000u,
            0x358637BDu, 0xC0400000u, 0x3F008000u, 0xBF408000u
        };
        scA_out[m] = u32_to_f32(sca_edge[m & 7u]);
    }
    for (U n = 0; n < N; n++) {
        for (U s = 0; s < sk; s++) {
            B *row = B_out + (size_t)n * K + (size_t)s * slice_k;
            if (s == 0u || s == 2u) {
                B b_big = ((n & 7u) == 0u) ? 0x7Eu : (((n & 7u) == 1u) ? 0xFEu : 0x38u);
                memset(row, b_big, slice_k < 128u ? slice_k : 128u);
            } else if (s == 1u) {
                row[0] = 0x38u; row[1] = 0x01u; row[2] = 0x81u; row[3] = 0x80u;
            } else {
                row[0] = ((n & 3u) == 0u) ? 0x38u : (((n & 3u) == 1u) ? 0xB8u : 0x3Cu);
                row[1] = 0x01u;
            }
        }
        switch (n & 7u) {
        case 0u: scB_out[n] = 1.0f; break;
        case 1u: scB_out[n] = -1.0f; break;
        case 2u: scB_out[n] = u32_to_f32(0x00000000u); break;
        case 3u: scB_out[n] = u32_to_f32(0x80000000u); break;
        case 4u: scB_out[n] = 1e-5f; break;
        case 5u: scB_out[n] = -1e-5f; break;
        case 6u: scB_out[n] = ((n >> 3) & 1u) ? 1e20f : 16.0f; break;
        default: scB_out[n] = u32_to_f32(RNE_TIE_TABLE[(n >> 3) % 15u]); break;
        }
    }
}

static void compute_cpu_ref(const ParityCase *tc, const B *A, const B *B_w,
                            const float *scB, const float *scA, float *out_f32) {
    U slice_k = tc->K / tc->sk;
    for (U m = 0; m < tc->M; m++) {
        for (U n = 0; n < tc->N; n++) {
            float acc = 0.0f;
            for (U s = 0; s < tc->sk; s++) {
                double slice_sum = 0.0;
                const B *ar = A + (size_t)m * tc->K + (size_t)s * slice_k;
                const B *br = B_w + (size_t)n * tc->K + (size_t)s * slice_k;
                for (U k = 0; k < slice_k; k++) {
                    if (ar[k] && br[k]) slice_sum += (double)fp8_e4m3_to_f32(ar[k]) *
                                                     (double)fp8_e4m3_to_f32(br[k]);
                }
                acc += (float)slice_sum;
            }
            float sc = tc->has_sa ? (scB[n] * scA[m]) : scB[n];
            out_f32[(size_t)m * tc->N + n] = acc * sc;
        }
    }
}

static int run_cpu_self_check(void) {
    /* Verify all 70 parity cases satisfy kernel ABI invariants */
    if (N_PARITY_CASES != 70) {
        fprintf(stderr, "EXPECTED 70 PARITY CASES, GOT %d\n", N_PARITY_CASES);
        return 1;
    }
    for (int i = 0; i < N_PARITY_CASES; i++) {
        const ParityCase *tc = &PARITY_CASES[i];
        if (tc->M < 1u || tc->M > 16u || (tc->N % 16u) != 0u ||
            tc->sk == 0u || (tc->sk & (tc->sk - 1u)) != 0u ||
            (tc->K % (128u * tc->sk)) != 0u) {
            fprintf(stderr, "INVALID CASE %s\n", tc->name);
            return 1;
        }
        if ((size_t)tc->M * tc->K > MAX_A_BYTES ||
            (size_t)tc->N * tc->K > MAX_B_BYTES ||
            (size_t)tc->M * tc->N * 4u > MAX_C_BYTES ||
            (size_t)tc->sk * tc->M * tc->N * 4u > MAX_SK_BYTES) {
            fprintf(stderr, "BUFFER OVERFLOW ON CASE %s\n", tc->name);
            return 1;
        }
    }
    /* Verify exact BF16 RNE tie-to-even rounding on every table entry */
    static const H exp_bf16[16] = {
        0x3F80u, 0x3F82u, 0xBF80u, 0xBF82u,
        0x3F80u, 0x3F81u, 0xBF80u, 0xBF81u,
        0x3F81u, 0x3F82u, 0x3F80u, 0x3F7Fu,
        0xBF80u, 0x0480u, 0x0482u, 0x7E80u
    };
    for (int i = 0; i < 16; i++) {
        H got = f32_bits_to_bf16_rne(RNE_TIE_TABLE[i]);
        if (got != exp_bf16[i]) {
            fprintf(stderr, "RNE TIE FAIL idx=%d got=0x%04x exp=0x%04x\n",
                    i, (unsigned)got, (unsigned)exp_bf16[i]);
            return 1;
        }
    }
    /* Verify FP8 E4M3 decode on key values (1.0, -1.0, min subnormal, max normal) */
    if (fp8_e4m3_to_f32(0x38u) != 1.0f || fp8_e4m3_to_f32(0xB8u) != -1.0f ||
        fp8_e4m3_to_f32(0x7Eu) != 448.0f || fp8_e4m3_to_f32(0x01u) != ldexpf(1.0f, -9)) {
        fprintf(stderr, "FP8 DECODE FAIL\n");
        return 1;
    }
    /* Verify RNE tie generator + CPU reference agreement on a small synthetic case */
    B A_buf[8 * 1024], B_buf[64 * 1024];
    float scB[64], scA[8], ref_eval[8 * 64];
    U ref_bits[8 * 64];
    ParityCase synth = { "cpu_rne", 8, 64, 1024, 8, 1, 1, PAT_RNE_TIE };
    build_rne_tie_inputs(synth.M, synth.N, synth.K, synth.sk, A_buf, B_buf, scB, scA, ref_bits);
    compute_cpu_ref(&synth, A_buf, B_buf, scB, scA, ref_eval);
    for (U i = 0; i < synth.M * synth.N; i++) {
        if (f32_to_u32(ref_eval[i]) != ref_bits[i]) {
            fprintf(stderr, "CPU RNE REF MISMATCH at %u: 0x%08x != 0x%08x\n",
                    i, f32_to_u32(ref_eval[i]), ref_bits[i]);
            return 1;
        }
    }
    printf("CPU_SELF_CHECK PASS cases=%d\n", N_PARITY_CASES);
    return 0;
}

typedef struct { B *p; size_t n; } Buf;
static Buf g_allocs[32];
static unsigned g_n_allocs = 0;

static Buf reserve_vram(size_t n) {
    B *a = (B *)kfd_mgpu_alloc_vram(0, n + 2u * GUARD_BYTES, KFD_ALLOC_VRAM_PUBLIC);
    if (!a) return (Buf){0};
    memset(a, 0xB7, GUARD_BYTES);
    memset(a + GUARD_BYTES + n, 0xC5, GUARD_BYTES);
    return g_allocs[g_n_allocs++] = (Buf){a + GUARD_BYTES, n};
}

static int guards_ok(void) {
    B pre[GUARD_BYTES], post[GUARD_BYTES];
    for (unsigned i = 0; i < g_n_allocs; i++) {
        memcpy(pre, g_allocs[i].p - GUARD_BYTES, GUARD_BYTES);
        memcpy(post, g_allocs[i].p + g_allocs[i].n, GUARD_BYTES);
        for (int j = 0; j < GUARD_BYTES; j++) {
            if (pre[j] != 0xB7u || post[j] != 0xC5u) return 0;
        }
    }
    return 1;
}

static void *load_kernel_file(const char *path) {
    FILE *fp = fopen(path, "rb");
    if (!fp) { perror(path); return NULL; }
    if (fseek(fp, 0, SEEK_END) != 0) { fclose(fp); return NULL; }
    long fsz = ftell(fp);
    if (fsz <= 256 || fseek(fp, 0, SEEK_SET) != 0) { fclose(fp); return NULL; }
    B *tmp = (B *)malloc((size_t)fsz);
    if (!tmp) { fclose(fp); return NULL; }
    if (fread(tmp, 1, (size_t)fsz, fp) != (size_t)fsz) { free(tmp); fclose(fp); return NULL; }
    fclose(fp);
    if (read_u32(tmp + 0) != KERNEL_LDS || read_u32(tmp + 8) != KERNEL_KA_BYTES ||
        read_u32(tmp + 16) != 256u) {
        fprintf(stderr, "BAD DESCRIPTOR in %s\n", path);
        free(tmp);
        return NULL;
    }
    size_t asz = ((size_t)fsz + 8191u) & ~4095u;
    void *va = kfd_mgpu_alloc_vram(0, asz, KFD_ALLOC_VRAM_EXEC);
    if (!va) { free(tmp); return NULL; }
    memset(va, 0, asz);
    memcpy(va, tmp, (size_t)fsz);
    atomic_thread_fence(memory_order_seq_cst);
    int bad = memcmp(va, tmp, (size_t)fsz);
    free(tmp);
    return bad ? NULL : va;
}

static int run_gpu_parity(const char *cand_path, const char *ref_path) {
    if (kfd_mgpu_init(1) < 0) { fprintf(stderr, "kfd_mgpu_init(1) failed\n"); return 1; }
    void *code_cand = load_kernel_file(cand_path);
    void *code_ref  = ref_path ? load_kernel_file(ref_path) : NULL;
    if (!code_cand || (ref_path && !code_ref)) { kfd_mgpu_fini(); return 1; }

    Buf A_b   = reserve_vram(MAX_A_BYTES);
    Buf B_b   = reserve_vram(MAX_B_BYTES);
    Buf scB_b = reserve_vram(MAX_SCB_BYTES);
    Buf scA_b = reserve_vram(MAX_SCA_BYTES);
    Buf C_c   = reserve_vram(MAX_C_BYTES + TAIL_CANARY);
    Buf sk_c  = reserve_vram(MAX_SK_BYTES + TAIL_CANARY);
    Buf td_c  = reserve_vram(TILE_DONE_BYTES);
    Buf ka_c  = reserve_vram(KA_SLOT_STRIDE);
    Buf C_r   = ref_path ? reserve_vram(MAX_C_BYTES + TAIL_CANARY) : (Buf){0};
    Buf sk_r  = ref_path ? reserve_vram(MAX_SK_BYTES + TAIL_CANARY) : (Buf){0};
    Buf td_r  = ref_path ? reserve_vram(TILE_DONE_BYTES) : (Buf){0};
    Buf ka_r  = ref_path ? reserve_vram(KA_SLOT_STRIDE) : (Buf){0};

    B *host_A = (B *)malloc(MAX_A_BYTES);
    B *host_B = (B *)malloc(MAX_B_BYTES);
    float *host_scB = (float *)malloc(MAX_SCB_BYTES);
    float *host_scA = (float *)malloc(MAX_SCA_BYTES);
    U *rne_ref = (U *)malloc(MAX_C_BYTES);
    float *cpu_f32 = (float *)malloc(MAX_C_BYTES);
    B *got_c = (B *)malloc(MAX_C_BYTES + TAIL_CANARY);
    B *got_r = (B *)malloc(MAX_C_BYTES + TAIL_CANARY);

    int ok = 1;
    for (int ci = 0; ci < N_PARITY_CASES && ok; ci++) {
        const ParityCase *tc = &PARITY_CASES[ci];
        int is_bf16 = (tc->flags & 1u) && tc->has_sa;
        size_t c_bytes = (size_t)tc->M * tc->N * (is_bf16 ? 2u : 4u);
        U n_tiles = ((tc->M + 15u) / 16u) * ((tc->N + 63u) / 64u);
        U grid_x = n_tiles * tc->sk * KERNEL_BLOCK_X;

        if (tc->pattern == PAT_RNE_TIE) {
            build_rne_tie_inputs(tc->M, tc->N, tc->K, tc->sk, host_A, host_B, host_scB, host_scA, rne_ref);
        } else if (tc->pattern == PAT_EDGE) {
            build_edge_inputs(tc->M, tc->N, tc->K, tc->sk, host_A, host_B, host_scB, host_scA);
        } else {
            fill_rand_fp8(host_A, (size_t)tc->M * tc->K);
            fill_rand_fp8(host_B, (size_t)tc->N * tc->K);
            for (U n = 0; n < tc->N; n++) host_scB[n] = rand_scale();
            for (U m = 0; m < tc->M; m++) host_scA[m] = rand_scale();
        }
        memcpy(A_b.p, host_A, (size_t)tc->M * tc->K);
        memcpy(B_b.p, host_B, (size_t)tc->N * tc->K);
        memcpy(scB_b.p, host_scB, (size_t)tc->N * 4u);
        memcpy(scA_b.p, host_scA, (size_t)tc->M * 4u);
        memset(td_c.p, 0, TILE_DONE_BYTES);
        if (ref_path) memset(td_r.p, 0, TILE_DONE_BYTES);

        for (int rep = 0; rep < PARITY_REPEATS && ok; rep++) {
            memset(C_c.p, 0x5A, c_bytes + TAIL_CANARY);
            GemmSkKA ka = { C_c.p, A_b.p, B_b.p, tc->M, tc->N, tc->K, tc->sk, tc->flags, 0u,
                            scB_b.p, tc->has_sa ? scA_b.p : NULL, sk_c.p, td_c.p };
            memcpy(ka_c.p, &ka, sizeof(ka));
            if (ref_path) {
                memset(C_r.p, 0xA5, c_bytes + TAIL_CANARY);
                GemmSkKA kar = { C_r.p, A_b.p, B_b.p, tc->M, tc->N, tc->K, tc->sk, tc->flags, 0u,
                                 scB_b.p, tc->has_sa ? scA_b.p : NULL, sk_r.p, td_r.p };
                memcpy(ka_r.p, &kar, sizeof(kar));
            }
            atomic_thread_fence(memory_order_seq_cst);
            if (kfd_mgpu_enqueue(0, code_cand, ka_c.p, grid_x, KERNEL_BLOCK_X, KERNEL_LDS) < 0 ||
                (ref_path && kfd_mgpu_enqueue(0, code_ref, ka_r.p, grid_x, KERNEL_BLOCK_X, KERNEL_LDS) < 0) ||
                kfd_mgpu_sync_all() < 0) {
                fprintf(stderr, "DISPATCH FAIL %s\n", tc->name);
                ok = 0; break;
            }
            memcpy(got_c, C_c.p, c_bytes + TAIL_CANARY);
            for (size_t t = 0; t < TAIL_CANARY; t++) {
                if (got_c[c_bytes + t] != 0x5Au) { fprintf(stderr, "TAIL CORRUPT %s\n", tc->name); ok = 0; break; }
            }
            U td_host[1024];
            memcpy(td_host, td_c.p, TILE_DONE_BYTES);
            for (U t = 0; t < n_tiles; t++) {
                if (td_host[t] != 0u) { fprintf(stderr, "TILE_DONE NONZERO %s tile=%u\n", tc->name, t); ok = 0; break; }
            }
            if (ref_path && ok) {
                memcpy(got_r, C_r.p, c_bytes);
                if (memcmp(got_c, got_r, c_bytes) != 0) {
                    fprintf(stderr, "BIT DIFF vs REF on %s rep=%d\n", tc->name, rep);
                    ok = 0;
                }
            }
            if (tc->pattern == PAT_RNE_TIE && ok) {
                for (U idx = 0; idx < tc->M * tc->N; idx++) {
                    if (is_bf16) {
                        H got = ((const H *)got_c)[idx];
                        H exp = f32_bits_to_bf16_rne(rne_ref[idx]);
                        if (got != exp) { fprintf(stderr, "RNE BF16 DIFF %s idx=%u\n", tc->name, idx); ok = 0; break; }
                    } else {
                        U got = ((const U *)got_c)[idx];
                        if (got != rne_ref[idx]) { fprintf(stderr, "RNE F32 DIFF %s idx=%u\n", tc->name, idx); ok = 0; break; }
                    }
                }
            } else if (!ref_path && tc->pattern == PAT_RAND && tc->K <= 2048u && ok) {
                compute_cpu_ref(tc, host_A, host_B, host_scB, host_scA, cpu_f32);
                for (U idx = 0; idx < tc->M * tc->N; idx++) {
                    float exp_f = cpu_f32[idx];
                    float got_f = is_bf16 ? u32_to_f32((U)((const H *)got_c)[idx] << 16) : ((const float *)got_c)[idx];
                    float tol = is_bf16 ? (fabsf(exp_f) * 2e-2f + 1e-3f) : (fabsf(exp_f) * 1e-3f + 1e-4f);
                    if (fabsf(got_f - exp_f) > tol) {
                        fprintf(stderr, "CPU REF DIFF %s idx=%u got=%g exp=%g\n", tc->name, idx, got_f, exp_f);
                        ok = 0; break;
                    }
                }
            }
        }
        if (ok) printf("[PASS] %-20s M=%2u N=%5u K=%5u sk=%u fl=%u sa=%d\n",
                       tc->name, tc->M, tc->N, tc->K, tc->sk, tc->flags, tc->has_sa);
    }

    int gok = guards_ok();
    printf("PARITY=%s GUARDS=%s cases=%d\n", ok ? "PASS" : "FAIL", gok ? "PASS" : "FAIL", N_PARITY_CASES);
    free(host_A); free(host_B); free(host_scB); free(host_scA);
    free(rne_ref); free(cpu_f32); free(got_c); free(got_r);
    kfd_mgpu_fini();
    return (ok && gok) ? 0 : 1;
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--cpu-self-check") == 0) {
        return run_cpu_self_check();
    }
    const char *cand = NULL, *ref = NULL;
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--cand") == 0 && i + 1 < argc) cand = argv[++i];
        else if (strcmp(argv[i], "--ref") == 0 && i + 1 < argc) ref = argv[++i];
        else { fprintf(stderr, "Usage: %s --cpu-self-check | --cand <bin> [--ref <bin>]\n", argv[0]); return 64; }
    }
    if (!cand) { fprintf(stderr, "Missing --cand <bin>\n"); return 64; }
    return run_gpu_parity(cand, ref);
}
