// Check the two-stage GQA against an independent double precision softmax.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern long kfd_mgpu_init(unsigned);
extern void *kfd_mgpu_alloc_vram(unsigned, size_t, unsigned);
extern void *kfd_mgpu_alloc_shared(size_t);
extern void kfd_mgpu_enqueue(unsigned, void *, void *, unsigned, unsigned, unsigned);
extern long kfd_mgpu_sync_all(void);
extern void kfd_mgpu_fini(void);
enum { HEADS = 16, DIM = 128, LEN = 2048, RANKS = 4, ROWS = 8, STRIDE = 6144 };
#ifdef MM_BF16_ACT
typedef uint16_t act;
static act pack(float x) {
    uint32_t bits;
    memcpy(&bits, &x, 4);
    return (bits + 0x7fff + ((bits >> 16) & 1)) >> 16;
}
static float unpack(act x) {
    uint32_t bits = (uint32_t)x << 16;
    float y;
    memcpy(&y, &bits, 4);
    return y;
}
#else
typedef float act;
static act pack(float x) { return x; }
static float unpack(act x) { return x; }
#endif
typedef struct {
    act *out, *q, *k, *v;
    unsigned pos, heads, kv_heads, splits;
    float *partial;
    unsigned *blocks;
    act *iq, *ik;
    float *scores;
    unsigned *error;
} Args;
_Static_assert(sizeof(Args) == 96, "kernel ABI");
#ifdef MM_SPX_TP4
enum { MAX_LEN = 1 << 20 };
#else
enum { MAX_LEN = LEN };
#endif
static act q[ROWS * STRIDE], k[MAX_LEN * DIM], v[MAX_LEN * DIM];
static void *alloc(unsigned g, size_t bytes, void *src) {
    void *p = kfd_mgpu_alloc_vram(g, bytes, 0xb0000001u);
    if (!p)
        exit(1);
    if (src)
        memcpy(p, src, bytes);
    return p;
}
static void load(uint8_t *dst, const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f || fread(dst, 1, 4096, f) <= 256 || !feof(f))
        exit(1);
    fclose(f);
}
static void check_row(unsigned n, unsigned heads, unsigned splits, unsigned row, Args host[RANKS]) {
    unsigned ids[16];
    unsigned count = n;
#ifdef MM_SPX_TP4
    if (n > LEN) {
        unsigned current = (n - 1) / 128;
        double scores[8192];
        for (unsigned b = 0; b < current; b++) {
            scores[b] = -INFINITY;
            for (unsigned t = 128 * b; t < 128 * (b + 1); t++) {
                double dot = 0;
                for (unsigned d = 0; d < DIM; d++)
                    dot += (double)unpack(q[row * STRIDE + d]) * unpack(k[t * DIM + d]);
                scores[b] = fmax(scores[b], dot);
            }
            for (unsigned g = 0; g < RANKS; g++) {
                float got = host[g].scores[row * 8192 + b];
                if (!(fabs(got - scores[b]) < 1e-4)) {
                    fprintf(stderr, "index score row=%u block=%u rank=%u got=%g expected=%g\n", row,
                            b, g, got, scores[b]);
                    exit(4);
                }
            }
        }
        ids[15] = current;
        for (unsigned j = 0; j < 15; j++) {
            unsigned best = 0;
            for (unsigned b = 1; b < current; b++)
                if (scores[b] > scores[best])
                    best = b;
            ids[j] = best;
            scores[best] = -INFINITY;
        }
        for (unsigned g = 0; g < RANKS; g++)
            for (unsigned j = 0; j < 16; j++) {
                unsigned got = host[g].blocks[row * 16 + j];
                if (got != ids[j]) {
                    fprintf(stderr, "index n=%u row=%u rank=%u j=%u got=%u expected=%u\n", n, row,
                            g, j, got, ids[j]);
                    exit(5);
                }
            }
        count = 15 * 128 + n - 128 * current;
    }
#endif
    unsigned positions[LEN];
    for (unsigned t = 0; t < count; t++)
        positions[t] = n <= LEN ? t : ids[t / 128] * 128 + t % 128;
    double ref[HEADS * DIM];
    for (unsigned h = 0; h < heads; h++) {
        double s[LEN], peak = -INFINITY, total = 0;
        for (unsigned t = 0; t < count; t++) {
            double dot = 0;
            for (unsigned d = 0; d < DIM; d++)
                dot += (double)unpack(q[row * STRIDE + h * DIM + d]) *
                       unpack(k[positions[t] * DIM + d]);
            s[t] = dot / sqrt(DIM);
            peak = fmax(peak, s[t]);
        }
        for (unsigned t = 0; t < count; t++)
            total += (s[t] = exp(s[t] - peak));
        for (unsigned d = 0; d < DIM; d++) {
            double y = 0;
            for (unsigned t = 0; t < count; t++)
                y += s[t] * unpack(v[positions[t] * DIM + d]);
            ref[h * DIM + d] = y / total;
        }
    }
    double worst = 0;
    for (unsigned g = 0; g < RANKS; g++) {
        act out[HEADS * DIM];
        memcpy(out, host[g].out + row * STRIDE, sizeof(out));
        double err = 0, norm = 0;
        for (unsigned i = 0; i < heads * DIM; i++) {
            double delta = unpack(out[i]) - ref[i];
            err += delta * delta;
            norm += ref[i] * ref[i];
        }
        double rel = sqrt(err / norm);
        if (!(rel < (sizeof(act) == 2 ? 0.003 : 1e-5))) {
            fprintf(stderr, "n=%u rank=%u heads=%u error=%g\n", n, g, heads, rel);
            exit(3);
        }
        worst = fmax(worst, rel);
    }
    printf("heads=%u n=%u splits=%u max relative L2 %.4g\n", heads, n, splits, worst);
}
static void check(unsigned n, unsigned heads, unsigned splits, unsigned rows, Args *args[RANKS],
                  Args host[RANKS], uint8_t *code) {
    for (int g = 0; g < RANKS; g++) {
        memset(host[g].out, 0xff, sizeof(q));
        host[g].pos = n - 1;
        host[g].heads = heads;
        host[g].splits = splits;
        memcpy(args[g], host + g, sizeof(Args));
        if (n > LEN) {
#ifdef MM_BF16_ACT
            kfd_mgpu_enqueue(g, code + 16384, args[g], ((n + rows - 2) / 128) * 256, 256, 512);
            kfd_mgpu_enqueue(g, code + 20480, args[g], rows * 512, 512, 29696);
#else
            kfd_mgpu_enqueue(g, code + 16384, args[g], rows * ((n - 1) / 128) * 256, 256, 32);
            kfd_mgpu_enqueue(g, code + 20480, args[g], rows * 256, 256, 64);
#endif
        }
        kfd_mgpu_enqueue(g, code, args[g], rows * heads * splits * 32, 32, 0);
        // SPX always records the merge, including for the first 32 positions.
        if (heads == HEADS || splits > 1)
            kfd_mgpu_enqueue(g, code + 4096, args[g], rows * heads * 32, 32, 0);
    }
    if (kfd_mgpu_sync_all())
        exit(2);
#ifdef MM_SPX_TP4
    for (int g = 0; g < RANKS; g++)
        if (*host[g].error)
            exit(6);
#endif
    for (unsigned row = 0; row < rows; row++)
        check_row(n + row, heads, splits, row, host);
}
int main(void) {
    if (kfd_mgpu_init(RANKS))
        return 1;
    uint8_t *code = kfd_mgpu_alloc_shared(32768);
    if (!code)
        return 1;
    load(code, "k_gqa_decode.bin");
    load(code + 4096, "k_gqa_merge.bin");
#ifdef MM_SPX_TP4
    load(code + 16384, "k_index_score.bin");
    load(code + 20480, "k_index_topk.bin");
    load(code + 24576, "k_index_score_prefill.bin");
    load(code + 28672, "k_index_topk_prefill.bin");
    load(code + 8192, "k_gqa_decode_prefill.bin");
    load(code + 12288, "k_gqa_merge_prefill.bin");
#endif
    srand(42);
    for (unsigned i = 0; i < MAX_LEN * DIM; i++) {
        if (i < ROWS * STRIDE)
            q[i] = pack(4.0f * rand() / RAND_MAX - 2);
        k[i] = pack(4.0f * rand() / RAND_MAX - 2);
        v[i] = pack(2.0f * rand() / RAND_MAX - 1);
    }
    Args host[RANKS], *args[RANKS];
    for (int g = 0; g < RANKS; g++) {
        host[g] = (Args){alloc(g, sizeof(q), NULL),
                         alloc(g, sizeof(q), q),
                         alloc(g, sizeof(k), k),
                         alloc(g, sizeof(v), v),
                         0,
                         0,
                         1,
                         0,
                         alloc(g, ROWS * 528 * HEADS * (LEN / 32), NULL),
                         NULL,
                         NULL,
                         NULL,
                         NULL,
                         NULL};
#ifdef MM_SPX_TP4
        host[g].error = alloc(g, 4, &(unsigned){0});
        host[g].iq = host[g].q;
        host[g].ik = host[g].k;
        host[g].blocks = alloc(g, ROWS * 64, NULL);
        host[g].scores = alloc(g, ROWS * 8192 * 4, NULL);
#endif
        args[g] = alloc(g, sizeof(Args), NULL);
    }
    unsigned lengths[] = {1, 31, 32, 33, 63, 64, 65, 198, 843, 1025, 2047, 2048};
    for (unsigned h = 8; h <= 16; h *= 2)
        for (unsigned j = 0; j < sizeof(lengths) / sizeof(*lengths); j++)
            check(lengths[j], h, (lengths[j] + 31) / 32, 1, args, host, code);
#ifdef MM_SPX_TP4
    unsigned sparse[] = {2049, 2081, 2176, 2177, 32769, MAX_LEN};
    for (unsigned j = 0; j < sizeof(sparse) / sizeof(*sparse); j++)
        check(sparse[j], HEADS, 61 + ((sparse[j] - 1) % 128) / 32, 1, args, host, code);
    check(2049, HEADS, 61, ROWS, args, host, code + 8192);
    check(8185, HEADS, 64, ROWS, args, host, code + 8192);
    // Exercise eight different queries and causal cutoffs, including the last KV slot.
    unsigned starts[] = {0, 3, 24, 32, 840, 2040};
    for (unsigned j = 0; j < sizeof(starts) / sizeof(*starts); j++)
        check(starts[j] + 1, HEADS, starts[j] / 32 + 1, ROWS, args, host, code + 8192);
#endif
    // Reproduce the fixed DPX replay grid and its null scratch pointer on SPX hardware.
    for (int g = 0; g < RANKS; g++)
        host[g].partial = NULL;
    check(LEN, 8, 1, 1, args, host, code);
    kfd_mgpu_fini();
}
