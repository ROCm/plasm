// CPU-only SPX replay test. Run the engine's record, patch and copy paths
// against host memory, with no device initialization, doorbells or GPU waits.
#include "replay_fixture.h"
#include "c1_cache.h"

// Only the fields used by the runtime's packet writer are populated.
typedef struct {
    uint32_t unused[3], queued;
    Packet *ring;
    uint64_t eop, *ptrs, *signal, pad[3], write;
    uint8_t tail[176];
} Context;
_Static_assert(sizeof(Context) == 256 && offsetof(Context, write) == 0x48, "GpuCtx layout");
extern Context g_gpus[];
extern unsigned g_n_gpus, g_n_prompt, g_cache_slots;
extern uint64_t g_kv_k_pool[], g_kv_v_pool[], g_kv_ik_pool[], g_kv_layer_stride_b;
extern uint64_t g_patch_rope[], g_patch_gqa[];
#if MM_DSPARK
extern uint64_t g_dspark_aux[], g_c1_aux_slots[], g_patch_aux[];
#endif
extern unsigned forward_prompt(const unsigned *, unsigned);
#if MM_DSPARK
extern int forward_verify_8(const unsigned *, unsigned, unsigned *);
static unsigned in_verify_8;
#endif

static Packet rings[RANKS][RING];
static uint64_t queues[RANKS][17], signals[RANKS][2];
static unsigned inject_timeout;
static unsigned char arena[(MM_CHUNK_PREFILL ? 256 : 64) << 20] __attribute__((aligned(4096)));
static size_t used;
static unsigned position, steps, wraps;

void *kfd_mgpu_alloc_shared(size_t n) {
    void *p = arena + used;
    used += (n + 4095) & ~(size_t)4095;
    CHECK(used <= sizeof arena);
    return p;
}
void *kfd_mgpu_alloc_vram(unsigned g, size_t n) {
    CHECK(g < RANKS);
    // The attention fixture writes at most eight rows of scratch and
    // 4104 KV positions. Replay only needs distinct addresses for the rest.
    size_t cap = 2u << 20;
#ifndef MM_CHECK_ATTENTION
    if (n > (32u << 20))
        return kfd_mgpu_alloc_shared(4096);
#endif
    return kfd_mgpu_alloc_shared(n > cap ? cap : n);
}
void *kfd_mgpu_alloc_vram_p2p(unsigned g, size_t n) {
    // Unlike KV, the Lamport inbox is initialized in full by the host.
    static unsigned char inbox[RANKS][3 * RANKS * 6144 * 4 * (MM_CHUNK_PREFILL ? MM_CHUNK_ROWS : ROWS)]
        __attribute__((aligned(4096)));
    CHECK(g < RANKS && n == sizeof inbox[g]);
    return inbox[g];
}
void *kfd_mgpu_ib_alloc(unsigned g, size_t n) { return kfd_mgpu_alloc_vram(g, n); }
int kfd_mgpu_init(unsigned n) {
    CHECK(n == RANKS);
    g_n_gpus = n;
    for (unsigned g = 0; g < n; g++) {
        g_gpus[g].ring = rings[g];
        g_gpus[g].write = (1ull << 33) + RING - 3;
        g_gpus[g].ptrs = queues[g];
        g_gpus[g].signal = signals[g];
    }
    return 0;
}
void kfd_mgpu_fini(void) {}
enum { SCRATCH_ROWS = MM_CHUNK_PREFILL ? MM_CHUNK_ROWS : ROWS };
static void check_split(const Packet *p, unsigned kid, unsigned rows) {
    const uint32_t *a = p->args;
    unsigned n = kid == 2 ? a[8] : a[12];
    unsigned k = kid == 2 ? a[9] : a[13];
    if (kid == 2) {
        CHECK(!a[10] && address(a, 24));
        if (n == 2048) {
            CHECK(k == 6144);
            for (unsigned j = 0; j < 4; j++) {
                const uint32_t *proj = a + 12 + j * 8;
                CHECK(address(proj, 0) && proj[6] == 128);
                n += proj[6];
            }
        } else {
            CHECK(n == 6144 && (k == 2048 || k == 3072 || k == 768));
        }
    } else {
        CHECK((n == 3072 || n == 768) && k == 6144);
    }
    CHECK(p->block == 256 && p->lds == (kid == 2 ? 8192u : 16384u));
    CHECK(p->grid == n / 16 * ((rows + 15) / 16) * 256);
}

static void check_expert_range(const uint32_t *args, unsigned rank) {
#ifdef MM_TP_EXPERTS
    (void)rank;
    CHECK(args[8] == 0 && args[9] == 128);
#else
    CHECK(args[8] == rank && args[9] == 32);
#endif
}

static void check_tile(Context *ctx, unsigned start, unsigned count, unsigned g) {
#ifdef MM_TP_EXPERTS
    enum { M = MM_CHUNK_ROWS, TILES = M / 4 + 120 };
#else
    enum { M = MM_CHUNK_ROWS, TILES = M / 4 + 30 };
#endif
    const Packet *first = &ctx->ring[start];
    const uint32_t *attention = NULL, *score = NULL, *plan = NULL, *qkv = NULL, *qk = NULL,
                   *router = NULL;
    unsigned layers_seen = 0, ar = 0, plans = 0, rope = 0, linear = 0, gate = 0, aux_taps = 0;
    for (unsigned i = 0; i < count; i++) {
        const Packet *p = &ctx->ring[(start + i) % RING];
        unsigned kid = (p->code - first->code) / SLOT;
        const uint32_t *a = p->args;
        CHECK(kid < KERNELS && p->code == first->code + kid * SLOT);
        CHECK(a && !((uintptr_t)a % 64) && !p->completion && !p->private_bytes);
        CHECK(p->block && p->grid && !(p->grid % p->block));
        switch (kid) {
        case 0:
            CHECK(!i && p->grid == M * 1536 && p->block == 64);
            for (unsigned j = 0; j < M; j++)
                CHECK(a[6 + j] == position + j);
            break;
        case 2:
            check_split(p, kid, M);
            CHECK(a[8] == (linear % 3 ? 6144u : 2048u));
            if (!(linear % 3))
                qkv = a;
            linear++;
            break;
        case 12:
            check_split(p, kid, M);
            CHECK(a[12] == (gate < 3 ? 3072u : 768u));
            gate++;
            break;
        case QK:
            CHECK(qkv && a[14] == position);
            qk = a;
            CHECK(p->grid == M * 32 * 20);
            rope++;
            break;
        case SCORE: {
            unsigned blocks = (position + M - 1) / 128;
            CHECK(p->block == 256 && p->lds == 1024 && p->grid == 256 * (M / 32) * (blocks < 16 ? 1 : blocks));
            CHECK(qk && qkv && address(qkv, 0) == address(qk, 0));
            CHECK(address(qkv, 48) == address(qk, 8) && address(qkv, 80) == address(qk, 16));
            CHECK(address(qkv, 112) == address(qk, 208) && address(qkv, 144) == address(qk, 216));
            CHECK(address(a, 0) == address(qk, 208) && address(a, 8) == address(qk, 224));
            CHECK(a[10] == M && a[11] == 12288 && a[12] == 32768 && a[13] == 8192);
            score = a;
            break;
        }
        case TOPK:
            CHECK(score && address(a, 8) == address(score, 16) &&
                  address(a, 16) == address(score, 24));
            CHECK(a[6] == M && a[7] == 32768 && p->grid == M * 512 && p->block == 512 && p->lds == 29696);
            break;
        case GQA: {
            CHECK(score && !attention && address(a, 48) == address(score, 24));
            CHECK(p->grid == M * 64 * 32 && p->block == 32 && p->lds == 8192 && a[18] == M && a[21] == 64);
            const uint32_t *meta = (const uint32_t *)address(a, 48);
            for (unsigned j = 0; j < M; j++, meta += 4) {
                unsigned t = position + j;
                CHECK(meta[0] == t && !meta[1] && meta[2] == t / 128);
                CHECK(meta[3] == (t < 2048 ? t / 32 + 1 : 61 + (t % 128) / 32));
            }
            attention = a;
            break;
        }
        case MERGE:
            CHECK(a == attention && p->grid == M * 16 * 32 && p->block == 32);
            attention = score = NULL;
            layers_seen++;
            break;
        case ROUTER:
            check_expert_range(a, g);
            router = a;
            break;
#if MM_GROUPED_MOE
        case GROUP:
            CHECK(router && address(a, 8) == address(router, 0));
#ifdef MM_TP_EXPERTS
            CHECK(p->grid == M && p->block == M && p->lds == 17408 && a[4] == M && a[5] == M / 32);
#else
            CHECK(p->grid == M && p->block == M && p->lds == 4096 && a[4] == M && a[5] == M / 32);
#endif
            plan = a;
            plans++;
            break;
#endif
        case GATE_UP:
        case DOWN:
            CHECK(plan && address(a, 48) == address(plan, 0));
#ifdef MM_TP_EXPERTS
            CHECK(p->grid == TILES * (kid == GATE_UP ? 48 * 128 : 384 * 32) && p->block == (kid == GATE_UP ? 128 : 64));
            CHECK(p->lds == (kid == GATE_UP ? 8192 : 0));
#else
            CHECK(p->grid == TILES * (kid == GATE_UP ? 192 : 384) * 128 && p->block == 128);
            CHECK(p->lds == (kid == GATE_UP ? 8192 : 4096));
#endif
            break;
        case FOLD:
            CHECK(M != 256);
            CHECK(plan && address(a, 16) == address(plan, 0) &&
                  address(a, 24) == address(router, 8));
            CHECK(p->grid == M * 1536);
            plan = router = NULL;
            break;
        case REDUCE:
            CHECK(a[23] == g && a[22] == 6144);
            if (M == 256) {
                CHECK(p->grid == M * 256 && p->block == 256 && p->lds == 32);
                CHECK(!!address(a, 112) == (ar + 1 < 2 * LAYERS));
                CHECK(!!address(a, 136) == !!plan);
                if (plan) {
                    CHECK(address(a, 136) == address(plan, 0) && address(a, 144) == address(router, 8));
#ifdef MM_TP_EXPERTS
                    CHECK(a[39] == 4096 && a[40] == 0x6000);
#else
                    CHECK(a[39] == 4096 && a[40] == 0x5000);
#endif
                    plan = router = NULL;
                }
            } else {
                CHECK(p->grid == M * 1536 && p->block == 64 && !p->lds);
            }
            CHECK(a[24] == (ar % 3) * RANKS * 6144 * 4 * M &&
                  a[25] == ((ar + 2) % 3) * RANKS * 6144 * 4 * M);
            ar++;
            break;
#if MM_DSPARK
        case AUX:
            CHECK(p->grid == M * 1536 && p->block == 64 && !p->lds);
            CHECK(a[4] == 6144 && a[5] == 61440 && a[6] == position && a[7] == 16383);
            aux_taps++;
            break;
#endif
        }
    }
    CHECK(layers_seen == LAYERS && gate == LAYERS && linear == LAYERS * 3 && ar == 2 * LAYERS);
    CHECK(rope == LAYERS && plans == LAYERS - 3 && aux_taps == (MM_DSPARK ? 5u : 0u));
}

static unsigned check_rank(unsigned g) {
    Context *ctx = &g_gpus[g];
    unsigned count = ctx->queued;
    CHECK(count && count < RING);
    unsigned start = (ctx->write - count) % RING;
    wraps += start + count >= RING;
    Packet *first = &ctx->ring[start];
    // A rank must never dispatch another GPU's local kernel descriptor.
    if (g) {
        Context *prev = &g_gpus[g - 1];
        Packet *other = &prev->ring[(prev->write - 1 - count) % RING];
        CHECK(first->code != other->code);
    }
    unsigned rows = first->grid / 1536;
    if (MM_CHUNK_PREFILL && position + SCRATCH_ROWS < g_n_prompt
#if MM_DSPARK
        && !in_verify_8
#endif
    ) {
        CHECK(rows == SCRATCH_ROWS);
        check_tile(ctx,start,count,g);
        ctx->queued=0;
        ctx->write++;
        return rows;
    }
    CHECK(rows == 1 || rows == ROWS);
    // A matched prefix can end anywhere. Leave the last row for logits.
#if MM_DSPARK
    if (in_verify_8) {
        if (MM_CHUNK_GQA)
            CHECK(rows == ROWS);
        else
            CHECK(rows == 1 || rows == ROWS);
    } else
#endif
    {
        int can_batch = position + ROWS < g_n_prompt &&
                        (MM_CHUNK_PREFILL || position % 32 <= 32 - ROWS);
        CHECK(rows == (can_batch ? ROWS : 1));
        if (!MM_CHUNK_PREFILL)
            CHECK(position / 32 == (position + rows - 1) / 32);
        if (MM_CHUNK_PREFILL && rows == ROWS) {
            const uint32_t *ids = first->args;
            for (unsigned j = 0; j < rows; ++j)
                CHECK(ids[6 + j] == position + j);
        }
    }
    unsigned last_pos = position + rows - 1;
    unsigned completed = last_pos / 128;
    unsigned splits_lo = position < 2048 ? position / 32 + 1 : 61 + (position % 128) / 32;
    unsigned splits_hi = last_pos < 2048 ? last_pos / 32 + 1 : 61 + (last_pos % 128) / 32;
    unsigned splits = splits_lo > splits_hi ? splits_lo : splits_hi;
    unsigned plans = 0;
    unsigned score = 0, topk = 0, gqa = 0, ar = 0, rope = 0, aux_taps = 0;
    uint32_t *attention = NULL, *qk = NULL;
    for (unsigned i = 0; i < count; i++) {
        Packet *p = &ctx->ring[(start + i) % RING];
        unsigned id = (p->code - first->code) / SLOT;
        uint32_t *a = p->args;
        CHECK(id < KERNELS && (p->code - first->code) % SLOT == 0);
        CHECK(p->setup == 1 && p->gy == 1 && p->gz == 1 && p->by == 1 && p->bz == 1);
        CHECK(p->grid && p->block && p->grid % p->block == 0);
        CHECK(p->args && !((uintptr_t)p->args % 64) && !p->private_bytes && !p->completion);
        if (id == SCORE || id == TOPK || id == GQA || id == MERGE) {
            if (id == SCORE)
                attention = a;
            if (id == GQA || id == MERGE)
                check_gqa_args(a, attention, rows);
            else
                CHECK(a == attention);
            a = attention;
            CHECK(a && a[8] == position && a[11] == splits);
            CHECK(a[9] == 16 && a[10] == 1);
            CHECK(p->header == 0x0b02);
            for (unsigned j = 12; j < 24; j += 2)
                CHECK(a[j] || a[j + 1]);
        }
        if (MM_CHUNK_PREFILL && (id == 2 || id == 12))
            check_split(p, id, rows);
        switch (id) {
#if MM_BF16_ACT
        case 4: // LM head
            CHECK(a[6] == 50016 && a[7] == 6144);
            CHECK(p->grid == (50016 / 16) * 32 && p->block == 32 && !p->lds);
            break;
        case 11: // Local argmax
            CHECK(a[6] == 50016 && a[7] == g * 50016);
            CHECK(p->grid == rows * 512 && p->block == 512 && p->lds == 4096);
            break;
#endif
        case SCORE:
            // Link each consumer to the combined QK + index RoPE output.
            CHECK(score < LAYERS && rope == score + 1 && qk);
            CHECK(i >= 3 && i + 4 < count);
            const Packet *proj = &ctx->ring[(start + i - 2) % RING];
            const Packet *norm = &ctx->ring[(start + i - 3) % RING];
            const Packet *out = &ctx->ring[(start + i + 4) % RING];
            CHECK(proj->code == first->code + 2 * SLOT && out->code == proj->code);
            CHECK(address(proj->args, 24) == address(norm->args, 0));
            CHECK(address(qk, 0) == address(proj->args, 0));
            CHECK(address(qk, 8) == address(proj->args, 48));
            CHECK(address(qk, 16) == address(proj->args, 80));
            CHECK(address(qk, 208) == address(proj->args, 112));
            CHECK(address(qk, 216) == address(proj->args, 144));
            CHECK(address(a, 0) == address(out->args, 24));
            CHECK(address(a, 8) == address(qk, 0));
            CHECK(address(a, 16) == address(qk, 24) && address(a, 16) == layers[g][score][26]);
            CHECK(address(a, 24) == address(qk, 32) && address(a, 24) == layers[g][score][27]);
            CHECK(address(a, 64) == address(qk, 208));
            CHECK(address(a, 72) == address(qk, 224));
            CHECK(address(a, 72) == layers[g][score][38] && address(a, 72) != address(qk, 216));
            // Each scratch region is distinct.
            const unsigned buffers[] = {0, 8, 16, 24, 48, 56, 64, 72, 80, 88};
            for (unsigned u = 0; u < sizeof buffers / sizeof *buffers; u++)
                for (unsigned v = 0; v < u; v++)
                    CHECK(address(a, buffers[u]) != address(a, buffers[v]));
#if MM_BF16_ACT
            CHECK(score == topk && p->block == 256 && p->lds == 512);
            CHECK(p->grid == 256 * (completed < 16 ? 1 : completed));
#else
            CHECK(score == topk && p->block == 256 && p->lds == 32);
            CHECK(p->grid == rows * 256 * (completed < 16 ? 1 : completed));
#endif
            score++;
            break;
        case TOPK:
#if MM_BF16_ACT
            CHECK(score == topk + 1 && p->grid == rows * 512 && p->block == 512 && p->lds == 29696);
#else
            CHECK(score == topk + 1 && p->grid == rows * 256 && p->block == 256 && p->lds == 64);
#endif
            topk++;
            break;
#if MM_DSPARK
        case AUX:
            CHECK(p->grid == rows * 1536 && p->block == 64 && !p->lds);
            CHECK(a[4] == 6144 && a[5] == 61440 && a[6] == position && a[7] == 16383);
            aux_taps++;
            break;
#endif
        case GQA:
            CHECK(topk == gqa + 1 && p->block == 32);
            CHECK(p->grid == rows * (MM_CHUNK_GQA ? 1u : 16u) * 32 * splits);
            CHECK(p->lds == (MM_CHUNK_GQA ? 8192u : 0u));
            gqa++;
            break;
        case MERGE:
            CHECK(p->grid == rows * 16 * 32 && p->block == 32);
            attention = NULL;
            break;
        case QK:
            qk = a;
            CHECK(a[14] == position && a[17] == 1 && a[20] == 0x3f800000);
            CHECK(a[15] == 16u && a[16] == 1);
            CHECK(p->grid == rows * 32 * 20u);
            rope++;
            break;
#if MM_GROUPED_MOE
        case GROUP: {
            CHECK(MM_GROUPED_MOE && i && i + 4 < count);
            CHECK(score == plans + 4 && p->header == 0x0b02);
            CHECK(p->grid == 32 && p->block == 32 && p->lds == 0);
            const Packet *router = &ctx->ring[(start + i - 1) % RING];
            const Packet *gu = &ctx->ring[(start + i + 1) % RING];
            const Packet *dn = &ctx->ring[(start + i + 2) % RING];
            const Packet *fold = &ctx->ring[(start + i + 3) % RING];
            const Packet *reduce = &ctx->ring[(start + i + 4) % RING];
            check_expert_range(router->args, g);
            CHECK(router->code == first->code + ROUTER * SLOT && router->header == 0x0802);
            CHECK(address(router->args, 0) == address(a, 8) && address(router->args, 8) == address(a, 16));
            CHECK(gu->code == first->code + GATE_UP * SLOT && dn->code == first->code + DOWN * SLOT);
            CHECK(gu->header == 0x0b02 && dn->header == 0x0b02 && fold->header == 0x0b02);
#ifdef MM_TP_EXPERTS
            CHECK(gu->grid == rows * 4 * 48 * 128 && gu->block == 128 && gu->lds == 4096);
            CHECK(dn->grid == rows * 4 * 384 * 32 && dn->block == 64 && dn->lds == 0);
#else
            CHECK(gu->grid == rows * 4 * 192 * 128 && gu->block == 128 && gu->lds == 4096);
            CHECK(dn->grid == rows * 4 * 384 * 128 && dn->block == 128 && dn->lds == 2048);
#endif
            CHECK(address(gu->args, 0) == address(dn->args, 40));
            CHECK(address(gu->args, 48) == address(a, 0) && address(dn->args, 48) == address(a, 0));
            for (unsigned w = 0; w < 6; w++)
                CHECK(address(w < 4 ? gu->args : dn->args, 8 * (1 + w % 4)) == layers[g][score - 1][20 + w]);
            CHECK(fold->code == first->code + FOLD * SLOT);
            CHECK(fold->grid == rows * 6144 / 4 && fold->block == 128 && fold->lds == 0);
            CHECK(address(fold->args, 8) == address(dn->args, 0));
            CHECK(address(fold->args, 16) == address(a, 0) && address(fold->args, 24) == address(a, 16));
            CHECK(reduce->code == first->code + REDUCE * SLOT);
            CHECK(address(fold->args, 0) == address(reduce->args, 16));
            uintptr_t buffers[] = {address(a, 0), address(a, 8), address(a, 16), address(gu->args, 0),
                                   address(dn->args, 0), address(fold->args, 0), address(gu->args, 40)};
            for (unsigned j = 0; j < 7; j++) {
                CHECK(buffers[j]);
                for (unsigned k = 0; k < j; k++)
                    CHECK(buffers[j] != buffers[k]);
            }
            plans++;
            break;
        }
#endif
        case REDUCE:
            CHECK(a[23] == g && a[22] == 6144 && p->grid == rows * 1536);
            CHECK(a[24] == (ar % 3) * RANKS * 6144 * 4 * SCRATCH_ROWS &&
                  a[25] == ((ar + 2) % 3) * RANKS * 6144 * 4 * SCRATCH_ROWS);
            ar++;
            break;
        }
    }
    CHECK(plans == (MM_GROUPED_MOE ? LAYERS - 3 : 0));
    CHECK(score == LAYERS && topk == LAYERS && gqa == LAYERS && !attention);
    CHECK(ar == 2 * LAYERS && rope == LAYERS && aux_taps == (MM_DSPARK ? 5u : 0u));
    ctx->queued = 0;
    ctx->write++; // Reserve the system completion barrier slot.
    return rows;
}
// Model progress at a kernel, the completion barrier, and an empty queue.
// Start above 2^32 and cross the physical ring boundary on the first step.
static void timeout_snapshot(unsigned g) {
    Context *ctx = &g_gpus[g];
    uint64_t first = ctx->write - ctx->queued;
    uintptr_t base = ctx->ring[first % RING].code;
    uint64_t score = first;
    unsigned n = 0;
    unsigned target = inject_timeout == 2 ? GROUP : SCORE;
    unsigned occurrence = inject_timeout == 2 ? 2 : 4;
    for (; score < ctx->write; score++) {
        if (ctx->ring[score % RING].code == base + target * SLOT && ++n == occurrence)
            break;
    }
    CHECK(score < ctx->write);
    queues[g][0x38 / 8] = ctx->write + 1;
    queues[g][0x80 / 8] = g < 2 ? score + g : ctx->write + g - 2;
    signals[g][1] = g != 3;
}

int kfd_mgpu_sync_all(void) {
#ifdef MM_CHECK_ATTENTION
    {
        // In the weight-free CPU test, inspect the four submitted packets.
        static const unsigned ids[] = {SCORE, TOPK, GQA, MERGE};
        extern uintptr_t g_kcode_va[RANKS];
        for (unsigned g = 0; g < RANKS; g++) {
            Context *ctx = &g_gpus[g];
            CHECK(ctx->queued == 4);
            for (unsigned i = 0; i < 4; i++) {
                Packet *p = &ctx->ring[(ctx->write - 4 + i) % RING];
                CHECK(p->header == 0x0b02);
                extern unsigned char g_prefill;
                unsigned rows = g_prefill ? ROWS : 1;
                uint32_t *index = ctx->ring[(ctx->write - 4) % RING].args;
                if (i >= 2)
                    check_gqa_args(p->args, index, rows);
                unsigned sparse = index[8] >= 2048;
                unsigned groups = sparse ? index[8] / 128 : 1;
                CHECK(p->code == g_kcode_va[g] + (g_prefill * KERNELS + ids[i]) * SLOT);
#if MM_BF16_ACT
                unsigned grids[] = {groups * 256, 512 * rows, (sparse ? 61 : 64) * (MM_CHUNK_GQA ? 32 : 512) * rows, 512 * rows};
                CHECK(p->grid == grids[i]);
#else
                unsigned grids[] = {groups * 256, 256, (sparse ? 61 : 64) * (MM_CHUNK_GQA ? 32 : 512), 512};
                CHECK(p->grid == rows * grids[i]);
#endif
            }
            ctx->queued = 0;
            ctx->write++;
        }
        return 0;
    }
#endif
    if (inject_timeout) {
        for (unsigned g = 0; g < RANKS; g++)
            timeout_snapshot(g);
        return -1;
    }
#if MM_CHUNK_PREFILL
    // For a partial final tile check its exact start, token IDs, and KV
    // positions on all ranks. Verify and decode never move backwards.
    if (position < g_n_prompt
#if MM_DSPARK
        && !in_verify_8
#endif
    ) {
        unsigned body = g_n_prompt - 1;
        unsigned left = body - position;
        if (SCRATCH_ROWS == 256 && body >= SCRATCH_ROWS && left >= 5 * ROWS && left < SCRATCH_ROWS)
            position = body - SCRATCH_ROWS;
        else if (body >= ROWS && left >= 2 && left < ROWS)
            position = body - ROWS;
    }
#endif
    unsigned rows = check_rank(0);
    for (unsigned g = 1; g < RANKS; g++)
        CHECK(check_rank(g) == rows);
    position += rows;
    steps++;
    return 0;
}
int serve_c1(unsigned port, unsigned max, unsigned vocab, unsigned eos) {
    static unsigned prompt[1048576];
    CHECK(port && max == 1048576 && vocab == 200064 && eos == 200020);
    if (port == 18082 && MM_GROUPED_MOE) {
        inject_timeout = 2;
        g_n_prompt = 9;
        forward_prompt(prompt, 0);
        CHECK(0);
    }
    if (port == 18081) {
        inject_timeout = 1;
        forward_one_token(0, 2048);
        CHECK(0);
    }
    if (MM_CHUNK_PREFILL) {
        for (unsigned j = 0; j < 1048576; j++)
            prompt[j] = j;
        const unsigned points[] = {0,    11,   31,   65,   2017, 2044,
                                   2048, 2080, 2111, 2175, 4095, 1048575 - SCRATCH_ROWS};
        for (unsigned j = 0; j < sizeof(points) / sizeof(*points); j++) {
            position = points[j];
            g_n_prompt = position + SCRATCH_ROWS + 1;
            forward_prompt(prompt, position);
            CHECK(position == g_n_prompt);
        }
    }
    if (MM_CHUNK_PREFILL) {
        const unsigned tails[] = {0, 1, 2, 7, 8, 9, 39, 40, 41, 127, 255, 256, 257, 296};
        const unsigned starts[] = {0, 31, 2044, 4095, 1048278};
        for (unsigned i = 0; i < sizeof starts / sizeof *starts; i++) {
            for (unsigned j = 0; j < sizeof tails / sizeof *tails; j++) {
                position = starts[i];
                g_n_prompt = position + tails[j] + 1;
                forward_prompt(prompt, position);
                CHECK(position == g_n_prompt);
            }
        }
    }
    const unsigned spans[][2] = {
        {0, 27},      {0, 4096},    {2040, 2048},       {2048, 2049}, {2045, 2053}, {2053, 4096},
        {2000, 2176}, {8179, 8193}, {1048444, 1048575}, {11, 22},     {4090, 4095}};
    for (unsigned i = 0; i < sizeof(spans) / sizeof(*spans); i++) {
        position = spans[i][0];
        g_n_prompt = spans[i][1];
        forward_prompt(prompt, position);
        CHECK(position == g_n_prompt);
        forward_one_token(0, position);
        CHECK(position == g_n_prompt + 1);
    }
    // Exercise every unaligned eight-row window on either side of
    // each transition with enough suffix to permit a full batch.
    const unsigned boundaries[] = {32, 128, 2048, 2080, 2176, 4096, 1048544};
    for (unsigned b = 0; b < sizeof(boundaries) / sizeof(*boundaries); b++) {
        for (unsigned lead = 0; lead <= ROWS; lead++) {
            position = boundaries[b] - lead;
            g_n_prompt = position + ROWS + 1;
            forward_prompt(prompt, position);
            CHECK(position == g_n_prompt);
        }
    }
    CHECK(steps > (MM_CHUNK_PREFILL ? 250u : 800u) && wraps > RANKS);
#if MM_DSPARK
    // Verify forward_verify_8 handles 32-token split, 128-token block, and 2048
    // dense->sparse crossings in ONE 8-row replay when MM_CHUNK_GQA is enabled.
    const unsigned v_pos[] = {0, 28, 31, 124, 2044, 2047, 2048, 2076, 8188, 8191, 8192, 32764};
    unsigned v_toks[ROWS] = {10, 20, 30, 40, 50, 60, 70, 80};
    unsigned v_out[ROWS] = {0};
    in_verify_8 = 1;
    for (unsigned i = 0; i < sizeof(v_pos) / sizeof(*v_pos); i++) {
        position = v_pos[i];
        unsigned before = steps;
        CHECK(forward_verify_8(v_toks, position, v_out) == 0);
        CHECK(position == v_pos[i] + ROWS);
        if (MM_CHUNK_GQA)
            CHECK(steps == before + 1);
    }
    in_verify_8 = 0;
#endif
#if MM_BF16_ACT
    // Verify multi-slot KV/index/aux switching across all 4 slots and all 3 replay streams.
    CHECK(g_cache_slots == 4u && g_kv_layer_stride_b == 4ULL * 1048576ULL * 256ULL);
    for (unsigned slot = 1; slot <= 4; slot++) {
        unsigned s = slot & 3u;
        CHECK(c1_kv_select_slot(s) == 0);
        uint64_t soff = (uint64_t)s * 1048576ULL * 256ULL;
#if MM_INT8_INDEX_K
        uint64_t ik_soff = (soff >> 1) + (soff >> 6);
        uint64_t ik_lstride = (g_kv_layer_stride_b >> 1) + (g_kv_layer_stride_b >> 6);
#else
        uint64_t ik_soff = soff;
        uint64_t ik_lstride = g_kv_layer_stride_b;
#endif
        for (unsigned g = 0; g < RANKS; g++) {
            for (unsigned l = 0; l < 60u; l++) {
                uint64_t loff = (uint64_t)l * g_kv_layer_stride_b;
                uint64_t ik_loff = (uint64_t)l * ik_lstride;
                uint64_t ek = g_kv_k_pool[g] + soff + loff;
                uint64_t ev = g_kv_v_pool[g] + soff + loff;
                uint64_t eik = g_kv_ik_pool[g] + ik_soff + ik_loff;
                uintptr_t pr = (uintptr_t)g_patch_rope[g * 60u + l];
                uintptr_t pg = (uintptr_t)g_patch_gqa[g * 60u + l];
                CHECK(*(const uint64_t *)(pr - 32u) == ek);
                CHECK(*(const uint64_t *)(pr - 24u) == ev);
                CHECK(*(const uint64_t *)(pr + 168u) == eik);
                CHECK(*(const uint64_t *)(pg - 16u) == ek);
                CHECK(*(const uint64_t *)(pg - 8u) == ev);
                CHECK(*(const uint64_t *)(pg + 40u) == eik);
#if MM_CHUNK_GQA
                CHECK(*(const uint64_t *)(pg + 112u) == ek);
                CHECK(*(const uint64_t *)(pg + 120u) == ev);
#endif
            }
#if MM_DSPARK
            uint64_t eaux = g_c1_aux_slots[g * C1_MAX_CACHE_SLOTS + s];
            CHECK(eaux && g_dspark_aux[g] == eaux);
            for (unsigned tap = 0; tap < 5u; tap++) {
                uintptr_t pa = (uintptr_t)g_patch_aux[g * 5u + tap];
                CHECK(*(const uint64_t *)(pa - 24u) == eaux + (uint64_t)tap * 6144ULL * 2ULL);
            }
#endif
        }
        // Re-verify chunk + 8-row + scalar packet stream consistency on the switched slot!
        position = 2053;
        g_n_prompt = position + SCRATCH_ROWS + 9;
        forward_prompt(prompt, position);
        CHECK(position == g_n_prompt);
        forward_one_token(0, position);
        CHECK(position == g_n_prompt + 1);
    }
#endif
    return 0;
}
