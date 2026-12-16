/*
 * test_c1_prot_none_cpu.c - PROT_NONE host-access guard test for C1 multi-slot cache
 *
 * Maps every non-KFD_MEM_PUBLIC (device-only) allocation with PROT_NONE via mmap()
 * so any accidental host read or write to device-only VRAM (or to an exec buffer
 * missing KFD_MEM_PUBLIC) immediately traps with SIGSEGV on CPU without a GPU.
 *
 * Exercises the real GPU-path code in c1_cache.c (c1_kv_select_slot,
 * c1_kv_copy_prefix_gpu) and dspark_draft.c (dspark_select_slot,
 * dspark_get_ring_pools, forward_dspark_draft_7) end to end.
 */
#define _GNU_SOURCE
#include "c1_cache.h"
#include "chunk_packet.h"
#include "dspark_host.h"

#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#define N_GPUS        4u
#define N_LAYERS      60u
#define KSLOT_BYTES   4096u
#define KFD_MEM_PUB   0x20000000u

/* Symbols normally exported by minimax_main.asm & safetensors_minimax.asm */
const uint8_t g_prefix_copy_bin[512] = {0xAA, 0xBB, 0xCC, 0xDD};
const uint64_t g_prefix_copy_len = sizeof(g_prefix_copy_bin);

uint32_t g_cache_slots = 4u;
uint64_t g_kv_k_pool[N_GPUS];
uint64_t g_kv_v_pool[N_GPUS];
uint64_t g_kv_ik_pool[N_GPUS];
uint64_t g_kv_layer_stride_b = 4ULL * 1048576ULL * 256ULL;
uint64_t g_karg_base[N_GPUS];
uint64_t g_patch_rope[N_GPUS * N_LAYERS];
uint64_t g_patch_gqa[N_GPUS * N_LAYERS];
int32_t g_last_block = 10;
int32_t g_last_splits = 64;

uint64_t g_chunk_ib[N_GPUS];
uint64_t g_chunk_code[N_GPUS];
uint32_t g_chunk_dw[2];

uint64_t g_kcode_va[N_GPUS];
uint64_t g_dspark_kcode_base[N_GPUS];
uint64_t g_dspark_prefill_off = 22u * KSLOT_BYTES;
uint64_t g_hidden[N_GPUS];
uint64_t g_normed[N_GPUS];
uint64_t g_q_buf[N_GPUS];
uint64_t g_k_buf[N_GPUS];
uint64_t g_v_buf[N_GPUS];
uint64_t g_attn_out[N_GPUS];
uint64_t g_p_attn[N_GPUS];
uint64_t g_p_ffn[N_GPUS];
uint64_t g_act_buf[N_GPUS];
uint64_t g_lm_logits[N_GPUS];
uint64_t g_dspark_aux[N_GPUS];
uint64_t g_c1_aux_slots[N_GPUS * C1_MAX_CACHE_SLOTS];
uint64_t g_patch_aux[N_GPUS * 5u];
uint64_t g_replay_errors;

uint64_t g_embed_tokens_vram[N_GPUS];
uint64_t g_lm_head[N_GPUS];
uint64_t g_dspark_fc[N_GPUS];
uint64_t g_dspark_hidden_norm[N_GPUS];
uint64_t g_dspark_final_norm[N_GPUS];
uint64_t g_dspark_conf_w[N_GPUS];
uint64_t g_dspark_conf_b[N_GPUS];
uint64_t g_dspark_markov_w1[N_GPUS];
uint64_t g_dspark_markov_w2[N_GPUS];

/* Mock layer records (size 0x140 bytes, matching MiniMaxLayer) */
static uint8_t g_layers[N_GPUS][65][0x140];

void *st_get_layer(uint32_t gpu, uint32_t layer_idx) {
    assert(gpu < N_GPUS && layer_idx < 65u);
    return g_layers[gpu][layer_idx];
}

/* Track all allocations and enforce PROT_NONE whenever KFD_MEM_PUBLIC is NOT set! */
static uint32_t g_prot_none_allocs;
static uint32_t g_public_allocs;

static uint64_t map_guarded(uint64_t size, int host_accessible) {
    /* Cap huge mock device-only pools (e.g. >16 MiB) to 1 page of PROT_NONE while
     * still returning a distinct non-accessible host address that traps on any touch. */
    size_t map_sz = (size > (16u << 20) && !host_accessible) ? 4096u : (size_t)((size + 4095u) & ~4095ULL);
    if (map_sz == 0u)
        map_sz = 4096u;
    int prot = host_accessible ? (PROT_READ | PROT_WRITE) : PROT_NONE;
    void *p = mmap(NULL, map_sz, prot, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    assert(p != MAP_FAILED);
    if (host_accessible)
        g_public_allocs++;
    else
        g_prot_none_allocs++;
    return (uint64_t)(uintptr_t)p;
}

uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags) {
    assert(gpu < N_GPUS);
    int is_public = (flags & KFD_MEM_PUB) != 0u;
    return map_guarded(size, is_public);
}

uint64_t kfd_mgpu_alloc_vram_p2p(uint32_t owner_gpu, uint64_t size) {
    assert(owner_gpu < N_GPUS);
    return map_guarded(size, 1);
}

uint64_t kfd_mgpu_alloc_shared(uint64_t size) {
    return map_guarded(size, 1);
}

uint64_t kfd_mgpu_ib_alloc(uint32_t gpu, uint64_t size) {
    assert(gpu < N_GPUS);
    return map_guarded(size, 1);
}

/* Simple IB recorder stub for dspark_draft.c */
static uint64_t g_ib_cur_va[N_GPUS];
static uint32_t g_ib_cur_pkts[N_GPUS];
static int g_ib_recording[N_GPUS];

void kfd_mgpu_ib_begin(uint32_t gpu, uint64_t ib_va, uint32_t max_bytes) {
    (void)max_bytes;
    g_ib_cur_va[gpu] = ib_va;
    g_ib_cur_pkts[gpu] = 0u;
    g_ib_recording[gpu] = 1;
}

uint32_t kfd_mgpu_ib_end(uint32_t gpu) {
    g_ib_recording[gpu] = 0;
    return g_ib_cur_pkts[gpu] * 16u;
}

typedef struct {
    uint32_t gpu;
    uint64_t desc_va;
    uint64_t ka_va;
    uint32_t grid_x;
    uint32_t block_x;
    uint32_t lds_bytes;
    int is_sys;
} RecordedDispatch;

static RecordedDispatch g_disps[256];
static uint32_t g_n_disps;
static uint32_t g_sync_count;

static void record_enq(uint32_t gpu, uint64_t desc_va, uint64_t ka_va,
                       uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes, int is_sys) {
    if (g_ib_recording[gpu]) {
        Packet *p = (Packet *)(uintptr_t)(g_ib_cur_va[gpu] + (uint64_t)g_ib_cur_pkts[gpu] * 64u);
        memset(p, 0, sizeof(*p));
        p->block = (uint16_t)block_x;
        p->grid = grid_x;
        p->lds = lds_bytes;
        p->code = (uintptr_t)desc_va;
        p->args = (uint32_t *)(uintptr_t)ka_va;
        g_ib_cur_pkts[gpu]++;
        return;
    }
    assert(g_n_disps < 256u);
    g_disps[g_n_disps++] = (RecordedDispatch){gpu, desc_va, ka_va, grid_x, block_x, lds_bytes, is_sys};
}

void kfd_mgpu_enqueue_sys(uint32_t gpu, uint64_t desc_va, uint64_t ka_va,
                          uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes) {
    record_enq(gpu, desc_va, ka_va, grid_x, block_x, lds_bytes, 1);
}

void kfd_mgpu_enqueue(uint32_t gpu, uint64_t desc_va, uint64_t ka_va,
                      uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes) {
    record_enq(gpu, desc_va, ka_va, grid_x, block_x, lds_bytes, 0);
}

void kfd_mgpu_enqueue_norel(uint32_t gpu, uint64_t desc_va, uint64_t ka_va,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes) {
    record_enq(gpu, desc_va, ka_va, grid_x, block_x, lds_bytes, 0);
}

void kfd_mgpu_enqueue_ib(uint32_t gpu, uint64_t ib_va, uint32_t ib_dw_count) {
    (void)gpu; (void)ib_va; (void)ib_dw_count;
}

int64_t kfd_mgpu_sync_all(void) {
    g_sync_count++;
    return 0;
}

extern int forward_dspark_draft_7(
    uint32_t last_token, uint32_t ctx_start, uint32_t ctx_count, uint32_t query_start_pos,
    uint32_t cur_slot_idx, uint32_t clr_slot_idx, uint32_t poll_limit,
    uint32_t out_draft[7], float out_conf[7], uint32_t out_timeout[4]);

typedef struct __attribute__((packed)) {
    uint64_t src_base0;
    uint64_t dst_base0;
    uint64_t src_base1;
    uint64_t dst_base1;
    uint64_t src_base2;
    uint64_t dst_base2;
    uint64_t layer_stride_b;
    uint32_t n_chunks;
    uint32_t n_layers;
    uint32_t start_row;
    uint32_t total_rows;
    uint32_t chunk_rows;
    uint32_t reserved;
} CopyKaCheck;

int main(void) {
    /* 1. Allocate device-only PROT_NONE buffers for KV/V/IK pools and AUX rings,
     *    and PUBLIC buffers for kernargs and chunk IBs (exact hardware permissions!). */
    for (uint32_t g = 0u; g < N_GPUS; g++) {
        g_kv_k_pool[g] = map_guarded(4096u, 0);   /* PROT_NONE! */
        g_kv_v_pool[g] = map_guarded(4096u, 0);   /* PROT_NONE! */
        g_kv_ik_pool[g] = map_guarded(4096u, 0);  /* PROT_NONE! */
        for (uint32_t s = 0u; s < g_cache_slots; s++) {
            g_c1_aux_slots[g * C1_MAX_CACHE_SLOTS + s] = map_guarded(4096u, 0); /* PROT_NONE! */
        }
        g_dspark_aux[g] = g_c1_aux_slots[g * C1_MAX_CACHE_SLOTS + 0u];
        g_karg_base[g] = map_guarded(512u * 1024u, 1); /* PUBLIC */
        g_kcode_va[g] = 0x10000000ULL + (uint64_t)g * 0x1000000ULL;
        g_dspark_kcode_base[g] = 0x20000000ULL + (uint64_t)g * 0x1000000ULL;
        g_chunk_code[g] = 0x30000000ULL + (uint64_t)g * 0x1000000ULL;
        g_chunk_ib[g] = map_guarded(N_LAYERS * 2u * sizeof(Packet), 1); /* PUBLIC */
        g_chunk_dw[0] = N_LAYERS * 2u * 16u;

        /* Populate rope, gqa, aux, and chunk SCORE/GQA kernargs in PUBLIC karg slab */
        uint64_t cur = g_karg_base[g];
        Packet *pkts = (Packet *)(uintptr_t)g_chunk_ib[g];
        for (uint32_t l = 0u; l < N_LAYERS; l++) {
            g_patch_rope[g * N_LAYERS + l] = cur + 56u;
            cur += 256u;
            g_patch_gqa[g * N_LAYERS + l] = cur + 32u;
            cur += 256u;

            pkts[2u * l].code = (uintptr_t)(g_chunk_code[g] + 17u * KSLOT_BYTES); /* SCORE */
            pkts[2u * l].args = (uint32_t *)(uintptr_t)cur;
            cur += 64u;
            pkts[2u * l + 1u].code = (uintptr_t)(g_chunk_code[g] + 7u * KSLOT_BYTES); /* GQA */
            pkts[2u * l + 1u].args = (uint32_t *)(uintptr_t)cur;
            cur += 128u;
        }
        for (uint32_t tap = 0u; tap < 5u; tap++) {
            g_patch_aux[g * 5u + tap] = cur + 24u;
            cur += 64u;
        }
        g_dspark_conf_b[g] = map_guarded(64u, 1); /* PUBLIC (read once at ds_ensure_init) */
    }
    g_replay_errors = map_guarded(4096u, 1);

    /* 2. Initialize dspark_draft runtime (allocates PROT_NONE ring_k/v pools!) */
    uint32_t out_d[7];
    float out_c[7];
    uint32_t out_to[4];
    assert(forward_dspark_draft_7(42u, 0u, 4u, 4u, 0u, 2u, 1024u, out_d, out_c, out_to) == 0);
    assert(g_prot_none_allocs >= N_GPUS * (3u + 4u + 2u * 4u)); /* KV+V+IK + 4 aux + 2*4 draft rings */

    /* 3. Exercise c1_kv_select_slot across all 4 slots (touches PUBLIC kernargs only;
     *    any host touch of PROT_NONE KV/aux/draft pools immediately traps with SIGSEGV!) */
    for (uint32_t s = 0u; s < g_cache_slots; s++) {
        assert(c1_kv_select_slot(s) == 0);
        assert(g_last_block == -1 && g_last_splits == -1);
    }

    /* 4. Exercise c1_kv_copy_prefix_gpu on non-128-aligned KV + 16384-wrapping AUX + 4096-wrapping DS ring!
     *    First call runs c1_copy_ensure_init() — verifies C1_KFD_VRAM_EXEC has KFD_MEM_PUBLIC! */
    C1CachePlan plan;
    memset(&plan, 0, sizeof(plan));
    plan.slot = 1u;
    plan.copy_from_slot = 0u;
    plan.hit = 25001u;
    plan.copy_kv_tokens = 25001u;
    plan.copy_aux_lo = 16300u;
    plan.copy_aux_hi = 16450u; /* wraps 16384: [16300..16384) (84) + [0..66) (66) */
    plan.copy_ds_lo = 4050u;
    plan.copy_ds_hi = 4135u;   /* wraps 4096: [4050..4096) (46) + [0..39) (39) */
    plan.keep_ds_ring_valid = 4135u;

    g_n_disps = 0u;
    g_sync_count = 0u;
    assert(c1_kv_copy_prefix_gpu(&plan) == 0);
    assert(g_sync_count == 1u);
    /* Expect 5 dispatches per GPU: 1 KV/V/IK + 2 AUX wrap segments + 2 DS wrap segments = 20 total */
    assert(g_n_disps == N_GPUS * 5u);

    for (uint32_t g = 0u; g < N_GPUS; g++) {
        const RecordedDispatch *d_kv = &g_disps[g * 5u + 0u];
        assert(d_kv->gpu == g && d_kv->is_sys == 1 && d_kv->block_x == 32u);
        const CopyKaCheck *ka_kv = (const CopyKaCheck *)(uintptr_t)d_kv->ka_va;
        assert(ka_kv->src_base0 == g_kv_k_pool[g]);
        assert(ka_kv->dst_base0 == g_kv_k_pool[g] + 1048576ULL * 256ULL);
        assert(ka_kv->n_layers == N_LAYERS);
        assert(ka_kv->total_rows == 25001u);
        assert(ka_kv->n_chunks == 25u);

        const CopyKaCheck *ka_aux1 = (const CopyKaCheck *)(uintptr_t)g_disps[g * 5u + 1u].ka_va;
        const CopyKaCheck *ka_aux2 = (const CopyKaCheck *)(uintptr_t)g_disps[g * 5u + 2u].ka_va;
        assert(ka_aux1->n_layers == 1u && ka_aux1->start_row == 16300u * 240u && ka_aux1->total_rows == 84u * 240u);
        assert(ka_aux2->n_layers == 1u && ka_aux2->start_row == 0u && ka_aux2->total_rows == 66u * 240u);

        const CopyKaCheck *ka_ds1 = (const CopyKaCheck *)(uintptr_t)g_disps[g * 5u + 3u].ka_va;
        const CopyKaCheck *ka_ds2 = (const CopyKaCheck *)(uintptr_t)g_disps[g * 5u + 4u].ka_va;
        assert(ka_ds1->n_layers == 5u && ka_ds1->start_row == 4050u && ka_ds1->total_rows == 46u);
        assert(ka_ds2->n_layers == 5u && ka_ds2->start_row == 0u && ka_ds2->total_rows == 39u);
    }

    /* 5. Exercise forward_dspark_draft_7 multichunk wrap across the 16384 physical aux boundary! */
    g_n_disps = 0u;
    assert(forward_dspark_draft_7(42u, 16380u, 8u, 16388u, 1u, 0u, 1024u, out_d, out_c, out_to) == 0);
    assert(g_n_disps > 0u); /* Took multichunk path cleanly across 16384 wrap without touching PROT_NONE! */
    /* Verify bb_ib's last packet is the 64-WG fast batched Markov kernel (8 KiB LDS, 64*128 grid). */
    for (uint32_t g = 0u; g < N_GPUS; g++) {
        assert(g_ib_cur_pkts[g] == 59u);
        const Packet *mk_pkt = (const Packet *)(uintptr_t)(g_ib_cur_va[g] + 58ULL * 64ULL);
        assert(mk_pkt->grid == 64u * 128u && mk_pkt->block == 128u && mk_pkt->lds == 8192u);
    }

    printf("PASS: test_c1_prot_none_cpu (prot_none_allocs=%u, public_allocs=%u, copy_disps=%u)\n",
           g_prot_none_allocs, g_public_allocs, g_n_disps);
    return 0;
}
