// Convert a recorded scalar body once per rank. The chunk stream uses
// the same weights and KV history. Per-step patches touch only positions,
// the score grid, token IDs and the shared per-row metadata.
#include "chunk_packet.h"

#ifdef MM_DSPARK
enum { M = MM_CHUNK_ROWS, STRIDE = 6144 * 2, SLOT = 4096, KERNELS = 22, TILES = (M * 4 + 32 * 15) / 16 };
#else
enum { M = MM_CHUNK_ROWS, STRIDE = 6144 * 2, SLOT = 4096, KERNELS = 21, TILES = (M * 4 + 32 * 15) / 16 };
#endif
enum {
    LINEAR = 2,
    ROUTER_GEMV = 5,
    GQA = 7,
    GATE = 12,
    UP = 13,
    DOWN = 14,
    REDUCE = 15,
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
        case GATE:
            // Keep the original projection arguments and partition M by 16.
            p->grid = base[i].grid * (M / 16);
            continue;
        case ROUTER_GEMV:
            // 8-wave split-K router handles 8 rows per WG, sharing FP32 weights.
            p->grid = base[i].grid * (M / 8);
            continue;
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
        case REDUCE:
            // Patch MoE fold chunk plan offset/limit when fold is fused into FFN AR.
            if (!(a[34] || a[35]))
                continue;
            words = 48;
            break;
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
            p->grid = p->block = 256;
            p->lds = 1024;
            break;
        case TOPK:
            put(x, 0, ptr(a, 56));
            put(x, 8, ptr(a, 80));
            put(x, 16, meta);
            x[6] = M;
            x[7] = 8192 * 4;
            p->grid = M * 32;
            p->block = 32;
            p->lds = 0;
            break;
        case PLAN:
            put(x, 0, ptr(a, 0));
            put(x, 8, ptr(a, 8));
            x[4] = M;
            x[5] = M / 32;
            p->grid = p->block = M;
            p->lds = 4096;
            break;
        case REDUCE:
            for (unsigned j = 0; j < 44; j++)
                x[j] = a[j];
            x[39] = 4096;
            x[40] = 0x5000;
            break;
        }
    }
    return attn != NULL;
}
