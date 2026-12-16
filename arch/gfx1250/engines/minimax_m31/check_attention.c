// No model weights. Drive the production packet recorder, position and grid
// patches, and replay_range. Only the four attention packets are submitted.
#include "replay_fixture.h"

extern Packet *g_ib_va[RANKS];
extern unsigned g_ib_dw;
extern uintptr_t g_patch_score[RANKS], g_kcode_va[RANKS];
extern unsigned char g_prefill;
extern void write_cstr(const char *);
extern void write_u64(uint64_t);

enum { DIM = 128, HEADS = 16, STRIDE = 6144, TOKENS = 4224 };
#ifdef MM_BF16_ACT
typedef uint16_t act;
static act pack(float x) {
    union {
        float f;
        uint32_t u;
    } bits = {x};
    return bits.u >> 16; // The test inputs are exactly representable.
}
static inline float unpack(act x) {
    union {
        uint32_t u;
        float f;
    } bits = {(uint32_t)x << 16};
    return bits.f;
}
#else
typedef float act;
static act pack(float x) { return x; }
static inline float unpack(act x) { return x; }
#endif

typedef struct {
    act *out, *q, *k, *v;
    unsigned pos, heads, kv_heads, splits;
    float *partials;
    unsigned *blocks;
    act *iq, *ik;
    float *scores;
    unsigned *error;
} Args;
_Static_assert(sizeof(Args) == 96 && offsetof(Args, ik) == 72, "attention ABI");

static Args *prepare(unsigned g) {
    const unsigned ids[] = {SCORE, TOPK, GQA, MERGE};
    uintptr_t offset = g_patch_score[g] - (uintptr_t)g_ib_va[g] - offsetof(Packet, grid);
    CHECK(offset == g_patch_score[0] - (uintptr_t)g_ib_va[0] - offsetof(Packet, grid));
    CHECK(offset % 64 == 0 && offset / 64 >= 2 && offset / 64 + 4 <= g_ib_dw / 16);
    Packet *p = g_ib_va[g] + offset / 64;
    for (unsigned stream = 0; stream < 2; stream++) {
        Packet *packets = p + stream * 2048;
        for (unsigned i = 0; i < 4; i++) {
            CHECK(packets[i].code == g_kcode_va[g] + (stream * KERNELS + ids[i]) * SLOT);
            CHECK(packets[i].args == p->args + (MM_CHUNK_GQA && i >= 2 ? 32 : 0));
            CHECK(packets[i].header == 0x0b02);
        }
    }
    Args *a = (Args *)p->args;
    CHECK(a->heads == HEADS && a->kv_heads == 1);
    CHECK((uintptr_t)a->q == address(p[-1].args, 0));
    CHECK((uintptr_t)a->k == layers[g][0][26] && (uintptr_t)a->v == layers[g][0][27]);
    CHECK((uintptr_t)a->iq == address(p[-1].args, 208));
    CHECK((uintptr_t)a->ik == layers[g][0][38] && (uintptr_t)a->ik == address(p[-1].args, 224));
    CHECK((uintptr_t)a->ik != address(p[-1].args, 216));

    // Zero attention logits. Block 0 contributes only to the dense result.
    // Index score equals block ID, so sparse attention drops block 0.
    for (unsigned row = 0; row < ROWS; row++) {
        for (unsigned i = 0; i < HEADS * DIM; i++)
            a->q[row * STRIDE + i] = 0;
#ifdef MM_INT8_INDEX_K
        int8_t *iq8 = (int8_t *)a->iq + (size_t)row * (STRIDE * sizeof(act));
        for (unsigned d = 0; d < DIM; d++)
            iq8[d] = (d == 0) ? 127 : 0;
#else
        for (unsigned d = 0; d < DIM; d++)
            a->iq[row * STRIDE + d] = pack(d == 0);
#endif
    }
    for (unsigned t = 0; t < TOKENS; t++) {
        for (unsigned d = 0; d < DIM; d++) {
            unsigned i = t * DIM + d;
            a->k[i] = 0;
            a->v[i] = pack((g + 1) * (t < 128 ? 2 : 1));
#ifndef MM_INT8_INDEX_K
            a->ik[i] = pack(d == 0 ? t / 128 : 0);
#endif
        }
#ifdef MM_INT8_INDEX_K
        unsigned blk = t >> 7;
        unsigned in_blk = t & 127u;
        uint8_t *blk_base = (uint8_t *)a->ik + (size_t)blk * 16896u;
        int8_t *k_tok = (int8_t *)(blk_base + (size_t)in_blk * DIM);
        for (unsigned d = 0; d < DIM; d++)
            k_tok[d] = (d == 0 && blk > 0) ? 1 : 0;
        float *sc = (float *)(blk_base + 16384u);
        sc[in_blk] = (float)blk / 127.0f;
#endif
    }
    return a;
}

#ifndef MM_CPU_ONLY
// The test never enters the serving path.
int serve_c1(void) { return 1; }

static void verify(const Args *a, unsigned g, unsigned pos, unsigned row) {
    unsigned complete = pos / 128;
    if (complete >= 16) {
        for (unsigned b = 0; b < complete; b++)
            CHECK(a->scores[row * 8192 + b] == (float)b);
        for (unsigned i = 0; i < 16; i++)
            CHECK(a->blocks[row * 16 + i] == (i == 15 ? complete : complete - 1 - i));
    }
    float expected = (g + 1) * (complete < 16 ? 1.0f + 128.0f / (pos + row + 1) : 1.0f);
    for (unsigned i = 0; i < HEADS * DIM; i++) {
        float delta = unpack(a->out[row * STRIDE + i]) - expected;
        float tol = expected * (sizeof(act) == 2 ? 0.004f : 0.00001f);
        CHECK(delta >= -tol && delta <= tol);
    }
}
#endif

int check_attention(void) {
    Args *args[RANKS];
    unsigned tokens[ROWS] = {0};
    const unsigned positions[] = {2047, 2048, 2049, 2176, 4096};
    for (unsigned g = 0; g < RANKS; g++)
        args[g] = prepare(g);
    for (unsigned rows = 1; rows <= ROWS; rows *= ROWS) {
        g_prefill = rows == ROWS;
        for (unsigned i = 0; i < sizeof positions / sizeof *positions; i++) {
            // Eight rows cannot straddle the boundary at 2048.
            unsigned pos = i == 0 ? 2048 - rows : positions[i];
            write_cstr("attention rows=");
            write_u64(rows);
            write_cstr(" position=");
            write_u64(pos);
            write_cstr("\n");
            for (unsigned g = 0; g < RANKS; g++)
                for (unsigned row = 0; row < rows; row++) {
                    args[g]->out[row * STRIDE] = pack(-1);
                    args[g]->scores[row * 8192] = -1;
                    args[g]->blocks[row * 16] = ~0u;
                }
            forward_one_token((uintptr_t)tokens, pos);
            for (unsigned g = 0; g < RANKS; g++) {
                CHECK(args[g]->pos == pos && args[g]->splits == (i ? 61u : 64u));
#ifndef MM_CPU_ONLY
                for (unsigned row = 0; row < rows; row++)
                    verify(args[g], g, pos, row);
#endif
            }
        }
    }
    return 0;
}
