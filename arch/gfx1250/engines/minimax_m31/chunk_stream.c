// Convert a recorded scalar body once per rank. The chunk stream uses
// the same weights and KV history. Per-step patches touch only positions,
// the score grid, token IDs and the shared per-row metadata.
#include "chunk_packet.h"
#ifdef MM_TP_EXPERTS
#define ROUTED_EXPERTS 128
#else
#define ROUTED_EXPERTS 32
#endif

#ifdef MM_DSPARK
enum { M = MM_CHUNK_ROWS, STRIDE = 6144 * 2, SLOT = 4096, KERNELS = 22, TILES = (M * 4 + ROUTED_EXPERTS * 15) / 16 };
#else
enum { M = MM_CHUNK_ROWS, STRIDE = 6144 * 2, SLOT = 4096, KERNELS = 21, TILES = (M * 4 + ROUTED_EXPERTS * 15) / 16 };
#endif
enum {
    NORM = 1,
    LINEAR = 2,
    ROUTER_GEMV = 5,
    GQA = 7,
    GATE = 12,
    UP = 13,
    DOWN = 14,
    MERGE = 16,
    SCORE = 17,
    TOPK = 18,
    PLAN = 19,
    FOLD = 20,
    AUX = 21,
    REDUCE = 15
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
unsigned chunk_stream(Packet *out, const Packet *base, unsigned count, uint32_t *storage,
                      uintptr_t meta, uint32_t **score_grids) {
    unsigned emitted = 0, scores = 0;
    uint32_t *reduction = NULL;
    const uint32_t *fold = NULL;
    uint32_t *end = storage + 32768, *attn = NULL;
    for (unsigned i = 0; i < count; i++) {
        unsigned kid = (base[i].code - base->code) / SLOT;
        // For large chunks the reduction consumes the previous fold and writes
        // the next norm. A residual tap can intervene without changing either.
        if (M == 256) {
            if (kid == FOLD) {
                fold = base[i].args;
                continue;
            }
            if (fold && kid != REDUCE)
                return 0;
            if (kid == NORM && reduction) {
                const uint32_t *norm = base[i].args;
                if (ptr(norm, 8) != ptr(reduction, 0))
                    return 0;
                put(reduction, 112, ptr(norm, 0));
                put(reduction, 120, ptr(norm, 16));
                reduction[38] = norm[7];
                reduction = NULL;
                continue;
            }
            if (kid != AUX)
                reduction = NULL;
        }
        Packet *p = out + emitted++;
        *p = base[i];
        if (kid >= KERNELS)
            return 0;
        p->code += 2 * KERNELS * SLOT;
        p->grid *= M;
        const uint32_t *a = p->args;
        unsigned words = 0;
        switch (kid) {
        case LINEAR:
            // Chunk linear workgroups cover two adjacent 16-column panels.
            p->grid = (base[i].grid / 2) * (M / 16);
            p->lds = 16384;
            continue;
        case GATE:
            p->grid = base[i].grid * (M / 16);
            continue;
        case ROUTER_GEMV:
            // 8-wave split-K router handles 8 rows per WG, sharing FP32 weights.
            p->grid = base[i].grid * (M / 8);
            continue;
        case GQA:
            words = 32;
            break;
        case REDUCE:
            if (M != 256)
                continue;
            words = 48;
            break;
        case SCORE:
            // The recorder verifies exactly one score per layer before conversion.
            score_grids[scores++] = &p->grid;
            words = 16;
            break;
        case TOPK:
        case PLAN:
            words = 16;
            break;
        case MERGE:
            if (!attn)
                return 0;
            p->args = attn;
            attn = NULL;
            continue;
        case UP:
        case DOWN:
#ifdef MM_TP_EXPERTS
            p->grid = TILES * (kid == UP ? 48 * 128 : 96 * 64);
            p->block = kid == UP ? 128 : 64;
            p->lds = kid == UP ? 8192 : 0;
#else
            p->grid = TILES * (kid == UP ? 192 : 384) * 128;
            p->lds = kid == UP ? 8192 : 4096;
#endif
            continue;
        default:
            continue;
        }
        if ((size_t)(end - storage) < words)
            return 0;
        uint32_t *x = storage;
        storage += words;
        for (unsigned j = 0; j < words; j++)
            x[j] = 0;
        p->args = x;
        switch (kid) {
        case REDUCE:
            for (unsigned j = 0; j < 28; j++)
                x[j] = a[j];
            if (fold) {
                if (ptr(fold, 0) != ptr(a, 16))
                    return 0;
                put(x, 128, ptr(fold, 8));
                put(x, 136, ptr(fold, 16));
                put(x, 144, ptr(fold, 24));
                x[39] = 4096;
#ifdef MM_TP_EXPERTS
                x[40] = 0x6000;
#else
                x[40] = 0x5000;
#endif
                fold = NULL;
            }
            p->grid = M * 256;
            p->block = 256;
            p->lds = 32;
            reduction = x;
            break;
        case GQA:
            for (unsigned j = 0; j < 24; j++)
                x[j] = a[j];
            x[18] = M;
            x[21] = 64;
            p->grid = M * 64 * 32;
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
            p->grid = M * 512;
            p->block = 512;
            p->lds = 29696;
            break;
        case PLAN:
            put(x, 0, ptr(a, 0));
            put(x, 8, ptr(a, 8));
            x[4] = M;
            x[5] = M / 32;
            p->grid = p->block = M;
#ifdef MM_TP_EXPERTS
            p->lds = 17408;
#else
            p->lds = 4096;
#endif
            break;
        }
    }
    return attn || fold ? 0 : emitted;
}
