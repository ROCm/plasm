// Model the five XOR exchanges and the original versus canonical masks.
#include "reference.h"
static void reduce(const Vector *v, int fixed, int ids[8]) {
    float sel[256];
    for (int i = 0; i < 256; ++i) sel[i] = (float)v->score[i] + v->bias[i];
    for (int k = 0; k < 8; ++k) {
        int a[32], b[32];
        for (int l = 0; l < 32; ++l) {
            a[l] = l;
            for (int e = l+32; e < 256; e += 32)
                if (sel[e] > sel[a[l]]) a[l] = e;
        }
        for (int step = 16; step; step /= 2) {
            for (int l = 0; l < 32; ++l)
                b[l] = sel[a[l^step]] > sel[a[l]] ? a[l^step] : a[l];
            memcpy(a, b, sizeof a);
        }
        ids[k] = a[0];
        for (int l = 0; l < 32; ++l) {
            int win = fixed ? a[0] : a[l];
            if (win % 32 == l) sel[win] = -INFINITY;
        }
    }
}
int main(void) {
    for (int test = 0; test < CASES; ++test) {
        Vector v;
        prepare(&v, test);
        int ids[8], old[8];
        reduce(&v, 1, ids);
        reduce(&v, 0, old);
        assert((memcmp(ids, old, sizeof ids) == 0) == (test == DISTINCT));
        printf("%s original vs canonical", labels[test]);
        for (int i = 0; i < 8; ++i) printf(" %d/%d", old[i], ids[i]);
        puts("");
        for (int kind = 0; kind < COUNT; ++kind) {
            Result r = {0};
            for (int i = 0; i < 32; ++i) r.id[i] = -1;
            for (int i = 0; i < 8; ++i) if (ids[i] < 32) {
                int j = kind <= DIRECT_MAP ? i : (int)r.n;
                r.id[j] = ids[i];
                r.w[j * stride(kind)] = v.target[ids[i]];
                ++r.n;
            }
            assert(!check(kind, &v, &r));
            r.w[0] += 0.01f;
            assert(check(kind, &v, &r));
            r.w[0] -= 0.01f;
            r.id[0] = r.id[1];
            assert(check(kind, &v, &r));
        }
    }
}
