// Single-token rank-zero routing vectors shared by CPU and device fixtures.
#include <assert.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef uint32_t U;
typedef uint64_t Q;
typedef unsigned char Byte;
enum { DIRECT, DIRECT_MAP, D16, D8, D8_MAP, PIPE, FUSED, FUSED_DEV, COUNT };
enum { DISTINCT, UNBIASED_TIE, EQUAL_TIE, CROSS_RANK, CASES };
static const char *const labels[] = {"distinct", "tied-selection", "eight-tied", "cross-rank"};
static const float scale = 0.1767766952966369f;
static const int top[] = {0, 1, 2, 4, 7, 11, 19, 25};
typedef struct {
    float sk[768], bias[256];
    double score[256], target[32];
    int local;
} Vector;
typedef struct {
    int id[32];
    float w[256];
    U n;
} Result;

static void prepare(Vector *v, int test) {
    memset(v, 0, sizeof *v);
    for (int i = 0; i < 256; ++i) {
        v->sk[i] = -4;
        v->bias[i] = -1.0f - (float)i / 256;
    }
    // All words sent by the optional pre-expert path represent +1.
    for (int i = 256; i < 768; ++i) v->sk[i] = 1;
    for (int i = 0; i < 8; ++i) {
        int e = (test == CROSS_RANK && i >= 4) ? 32 * (i - 3) + top[i] : top[i];
        v->sk[e] = test >= EQUAL_TIE ? 4 : (float)(i - 2);
        v->bias[e] = test >= EQUAL_TIE ? 1 : (float)(16 - i);
    }
    if (test == UNBIASED_TIE) {
        v->sk[0] = 0; v->sk[1] = 8; v->sk[2] = -8;
    }
    float sel[256];
    for (int i = 0; i < 256; ++i) {
        double s = 1.0 / (1.0 + exp(-v->sk[i] * (double)scale));
        v->score[i] = s;
        if (test == UNBIASED_TIE && i < 3) {
            // A large exactly representable target gives rounding margin.
            v->bias[i] = (float)(48.0 - s);
            assert((float)(s - 2e-7 + v->bias[i]) == 48.0f);
            assert((float)(s + 2e-7 + v->bias[i]) == 48.0f);
        }
        sel[i] = (float)s + v->bias[i];
    }
    // The tie never spans the top-eight cutoff. ID order is immaterial.
    double sum = 1e-15;
    for (int k = 0; k < 8; ++k) {
        int e = 0;
        for (int i = 1; i < 256; ++i) if (sel[i] > sel[e]) e = i;
        assert(sel[e] > 0);
        if (e < 32) {
            v->target[e] = v->score[e];
            ++v->local;
        }
        sum += v->score[e];
        sel[e] = -INFINITY;
    }
    for (int i = 0; i < 32; ++i) v->target[i] /= sum;
    assert(v->local == (test == CROSS_RANK ? 4 : 8));
}

static int stride(int k) { return k <= D16 ? 1 : 8; }
static int slots(int k) { return k <= DIRECT_MAP ? 8 : 32; }
static int has_count(int k) { return k >= D16 && k < FUSED; }
static int check(int kind, const Vector *v, const Result *r) {
    U seen = 0;
    int active = 0;
    if (has_count(kind) && r->n != (U)v->local) return 1;
    for (int i = 0; i < slots(kind); ++i) {
        int e = r->id[i];
        float w = r->w[i * stride(kind)];
        if (e == -1) {
            if (w != 0) return 2;
            continue;
        }
        if (e < 0 || e >= 32 || !isfinite(w)) return 3;
        if ((seen & (1u << e)) || !v->target[e]) return 4;
        if (fabs(w - v->target[e]) > 2e-4) return 5;
        seen |= 1u << e;
        ++active;
    }
    return active == v->local ? 0 : 6;
}
