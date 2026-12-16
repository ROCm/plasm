// Convert a recorded scalar body once per rank. The 64-row stream uses
// the same weights and KV history. Per-step patches touch only positions,
// the score grid, token IDs and the shared per-row metadata.
#include "chunk_packet.h"

#ifdef MM_DSPARK
enum { M = 64, STRIDE = 6144 * 2, SLOT = 4096, KERNELS = 22, TILES = (M * 4 + 32 * 15) / 16 };
#else
enum { M = 64, STRIDE = 6144 * 2, SLOT = 4096, KERNELS = 21, TILES = (M * 4 + 32 * 15) / 16 };
#endif
enum {
    LINEAR = 2,
    GQA = 7,
    GATE = 12,
    UP = 13,
    DOWN = 14,
    MERGE = 16,
    SCORE = 17,
    TOPK = 18,
    PLAN = 19
};
static uintptr_t ptr(const uint32_t *a, unsigned offset) {
    return a[offset / 4] | ((uintptr_t)a[offset / 4 + 1] << 32);
}
static void put(uint32_t *a, unsigned offset, uintptr_t v) {
    a[offset / 4] = v;
    a[offset / 4 + 1] = v >> 32;
}

static unsigned linear(uint32_t *x, const uint32_t *a) {
    unsigned count = a[8] == 2048 && a[9] == 6144 ? 5 : 1;
    put(x, 0, (uintptr_t)(x + 16));
    put(x, 8, ptr(a, 24));
    x[4] = M;
    x[5] = a[9];
    x[6] = STRIDE;
    x[7] = count;
    x[8] = 0;
    for (unsigned i = 0; i < count; i++) {
        uint32_t *desc = x + 16 + 8 * i;
        const uint32_t *src = a + (i ? 4 + 8 * i : 0);
        for (unsigned j = 0; j < 6; j++)
            desc[j] = src[j];
        desc[6] = src[i ? 6 : 8];
        desc[7] = STRIDE;
        if (!desc[6] || desc[6] % 64)
            return 0;
        x[8] += desc[6] / 64;
    }
    return x[8] * 128;
}

// Scratch consists of 128 KiB of aligned kernarg storage per rank.
// Each layer consumes at most 1216 bytes.
int chunk_stream(Packet *out, const Packet *base, unsigned count, uint32_t *storage,
                 uintptr_t meta) {
    uint32_t *end = storage + 32768, *attn = NULL;
    for (unsigned i = 0; i < count; i++) {
        Packet *p = out + i;
        *p = base[i];
        unsigned kid = (p->code - base->code) / SLOT;
        if (kid >= KERNELS)
            return 1;
        p->code += 2 * KERNELS * SLOT;
        p->grid *= M;
        const uint32_t *a = p->args;
        unsigned words = 0;
        switch (kid) {
        case LINEAR:
            words = 64;
            break;
        case GATE:
        case GQA:
            words = 32;
            break;
        case SCORE:
        case TOPK:
        case PLAN:
            words = 16;
            break;
        case MERGE:
            if (!attn)
                return 1;
            p->args = attn;
            attn = NULL;
            continue;
        case UP:
        case DOWN:
            p->grid = TILES * (kid == UP ? 192 : 384) * 128;
            p->lds = kid == UP ? 8192 : 4096;
            continue;
        default:
            continue;
        }
        if ((size_t)(end - storage) < words)
            return 1;
        uint32_t *x = storage;
        storage += words;
        for (unsigned j = 0; j < words; j++)
            x[j] = 0;
        p->args = x;
        switch (kid) {
        case LINEAR:
            p->grid = linear(x, a);
            if (!p->grid)
                return 1;
            p->block = 128;
            p->lds = 6400;
            break;
        case GATE:
            for (unsigned j = 0; j < 12; j++)
                x[j] = a[j];
            x[12] = M;
            x[13] = a[12];
            x[14] = a[13];
            x[15] = x[16] = STRIDE;
            p->grid = (x[13] / 64) * 128;
            p->block = 128;
            p->lds = 6400;
            break;
        case GQA:
            for (unsigned j = 0; j < 24; j++)
                x[j] = a[j];
            x[18] = M;
            x[21] = 64;
            p->grid = M * 64 * 16 * 32;
            attn = x;
            break;
        case SCORE:
            put(x, 0, ptr(a, 64));
            put(x, 8, ptr(a, 72));
            put(x, 16, ptr(a, 80));
            put(x, 24, meta);
            x[10] = M;
            x[11] = STRIDE;
            x[12] = 8192 * 4;
            x[13] = 8192;
            p->grid = p->block = 128;
            p->lds = 4096;
            break;
        case TOPK:
            put(x, 0, ptr(a, 56));
            put(x, 8, ptr(a, 80));
            put(x, 16, meta);
            x[6] = M;
            x[7] = 8192 * 4;
            break;
        case PLAN:
            put(x, 0, ptr(a, 0));
            put(x, 8, ptr(a, 8));
            x[4] = M;
            x[5] = M / 32;
            p->grid = p->block = M;
            p->lds = 4096;
            break;
        }
    }
    return attn != NULL;
}
