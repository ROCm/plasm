/*
 * test_t4_engine_replay.c - CPU 60-layer 4-rank replay validator for t4_engine.c
 *
 * Verifies every dispatch packet, kernarg alignment, grid/block/LDS, CoW copy,
 * Lamport 3-slot rotation, compacted LM-head, cross-rank argmax tie-breaking,
 * and batched C4 speculative draft + global monotonic Markov Lamport slot phase.
 */
#define _POSIX_C_SOURCE 200809L
#include "t4_batch.h"
#include "t4_engine.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#define CHECK(cond) do { \
    if (!(cond)) { \
        fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); \
        exit(1); \
    } \
} while (0)

typedef struct {
    uint32_t gpu;
    uint32_t kid;
    uint64_t kernarg_va;
    uint32_t grid_x;
    uint32_t block_x;
    uint32_t lds_bytes;
    int is_sys;
} RecDisp;

extern const uint8_t g_t4_kcode_blob[];
extern const uint64_t g_t4_kcode_bytes;

typedef struct {
    RecDisp *log;
    uint32_t count;
    uint32_t cap;
    uint64_t code_base[4];
    uint32_t per_gpu[4];
    uint32_t cow_seen[4];
    uint32_t ar_seen[4];
    uint32_t ar_unfused_seen[4];
    uint32_t moe_fold_seen[4];
    uint32_t moe_group8_seen[4];
    uint32_t moe_gu8_seen[4];
    uint32_t moe_dn8_seen[4];
    uint32_t moe_fold8_seen[4];
    uint32_t moe_group16_seen[4];
    uint32_t gemm_lin8_seen[4];
    uint32_t gemm_gate8_seen[4];
    uint32_t ar_cur_slots[4][4096];
    uint32_t ar_clr_slots[4][4096];
    uint32_t ar_m_pad[4][4096];
    uint32_t ar_all_seen[4];
    uint64_t ar_all_inbox[4][4096][4];
    uint32_t ar_all_msg_bytes[4][4096];
    uint32_t ar_all_cur_sb[4][4096];
    uint32_t ar_all_clr_sb[4][4096];
    uint32_t ar_all_m_rows[4][4096];
    uint32_t mk_seen[4];
    uint32_t mk_cur_slots[4][256];
    uint32_t mk_clr_slots[4][256];
    uint32_t mk_n_seqs[4][256];
    uint32_t mk_base_last_tok[4][256];
    uint32_t mk_last_tokens[4][256][MM_T4_MK_MAX_SEQS];
    uint64_t mk_tok_ptrs[4][256];
    uint64_t mk_conf_ptrs[4][256];
    uint64_t mk_conf_b_ptrs[4][256];
    uint32_t ds_fc_ind_seen[4];
    uint32_t sync_calls;
    uint32_t ds_agent_seen[4];
    uint32_t aux_seen[4];
    uint32_t lm_head_seen[4];
    uint32_t lm_head_n_head[4];
    uint32_t router_gemv_nobar_seen[4];
    uint32_t router_topk_nobar_seen[4];
    uint32_t batch_disps[4];
    uint32_t vram_meta_checks[4];
    int ib_rec_mode[4];
    uint64_t ib_va[4];
    uint32_t ib_max_dw[4];
    uint32_t ib_dw_count[4];
    uint32_t ib_replay_calls[4];
    uint32_t last_score_max_blocks[4];
    uint32_t last_score_gx[4];
    uint32_t last_gqa_splits[4];
    uint32_t last_gqa_gx[4];
    uint32_t last_am_gx[4];
    T4LayerPtrs layers[4][60];
    T4DraftLayerPtrs dlayers[4][5];
    void *allocs[4096];
    uint32_t n_allocs;
    T4Engine *eng_ptr;
    uint32_t sim_step;
    int inject_ar_timeout_rank;
    int inject_mk_timeout_rank;
    int inject_mk_mismatch_rank;
    uint16_t conf_b_bf16_host[4];
} MockCtx;

static uint64_t mock_alloc_raw(MockCtx *m, uint64_t sz, int allow_stub) {
    if (allow_stub && sz > (128ull << 20))
        sz = 4096u; /* only multi-hundred-MiB uninitialized ring pools are stubbed */
    size_t alloc_sz = (size_t)(sz ? sz : 4096u);
    alloc_sz = (alloc_sz + 4095u) & ~4095u;
    void *p = NULL;
    CHECK(posix_memalign(&p, 4096, alloc_sz) == 0);
    memset(p, 0, alloc_sz);
    CHECK(m->n_allocs < 4096);
    m->allocs[m->n_allocs++] = p;
    return (uint64_t)(uintptr_t)p;
}

static uint64_t mock_alloc(MockCtx *m, uint64_t sz) {
    return mock_alloc_raw(m, sz, 1);
}

static uint64_t cb_alloc_vram(void *ctx, uint32_t g, uint64_t sz, uint32_t fl) {
    (void)g; (void)fl;
    return mock_alloc_raw((MockCtx *)ctx, sz, 1);
}
static uint64_t cb_alloc_p2p(void *ctx, uint32_t g, uint64_t sz) {
    (void)g;
    return mock_alloc_raw((MockCtx *)ctx, sz, 0);
}
static uint64_t cb_alloc_sh(void *ctx, uint64_t sz) {
    return mock_alloc_raw((MockCtx *)ctx, sz, 1);
}

static void check_in_gpu_vram_meta(const T4Engine *e, uint32_t g, uint64_t ptr) {
    CHECK(e != NULL);
    CHECK(e->vram_meta[g] != 0u && e->vram_meta_bytes > 0u);
    CHECK(ptr >= e->vram_meta[g] && ptr < e->vram_meta[g] + e->vram_meta_bytes);
    for (uint32_t o = 0; o < e->cfg.n_gpus; o++) {
        if (o == g)
            continue;
        CHECK(ptr < e->vram_meta[o] || ptr >= e->vram_meta[o] + e->vram_meta_bytes);
    }
}

static void record_dispatch(MockCtx *m, uint32_t g, uint64_t desc_va, uint64_t ka_va,
                            uint32_t gx, uint32_t bx, uint32_t lds, int is_sys) {
    CHECK(g < 4u);
    CHECK((ka_va & 63ull) == 0);
    CHECK(bx > 0 && gx > 0 && (gx % bx) == 0);
    CHECK(desc_va >= m->code_base[g]);
    CHECK(((desc_va - m->code_base[g]) % T4_KSLOT_BYTES) == 0);
    uint32_t kid = (uint32_t)((desc_va - m->code_base[g]) / T4_KSLOT_BYTES);
    CHECK(kid < T4K_COUNT);
    if (m->batch_disps[g] == 0u)
        CHECK(is_sys == 1); /* First dispatch after host VRAM writes MUST have SYSTEM acquire scope */
    m->batch_disps[g]++;
    T4KernelDescInfo dinfo;
    CHECK(t4_parse_kernel_desc(desc_va, &dinfo) == 0);
    CHECK(t4_validate_packet_desc(desc_va, ka_va, dinfo.kernarg_size,
                                  m->eng_ptr->karg_base[g], m->eng_ptr->karg_limit[g],
                                  gx, bx, lds) == 0);
    CHECK(m->count < m->cap);
    m->log[m->count++] = (RecDisp){g, kid, ka_va, gx, bx, lds, is_sys};
    m->per_gpu[g]++;

    const uint32_t *u = (const uint32_t *)(uintptr_t)ka_va;
    const uint64_t *u64 = (const uint64_t *)(uintptr_t)ka_va;
    if (kid == T4K_KV_COW_COPY) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[3]); /* cow_ops */
        m->vram_meta_checks[g]++;
        m->cow_seen[g]++;
    } else if (kid == T4K_EMBED) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[2]); /* tok_ids_ptr */
        m->vram_meta_checks[g]++;
    } else if (kid == T4K_GEMM_LIN8 || kid == T4K_GEMM_LIN) {
        /* Eight waves reduce 16 rows of FP32 partials per output column. */
        CHECK(bx == 256u && (lds == 8192u || lds == 16384u));
        uint32_t cols = lds / (8u * 16u * sizeof(float));
        uint32_t n = u[8], rows = u[10];
        if (n == MM_Q_PER_GPU * MM_HEAD_DIM) {
            for (unsigned i = 0; i < 4; i++)
                n += u[18 + 8 * i];
        }
        CHECK(n % cols == 0 && gx == (n / cols) * ((rows + 15u) / 16u) * bx);
        if (kid == T4K_GEMM_LIN8) {
            CHECK(rows == 8u && cols == 16u);
            m->gemm_lin8_seen[g]++;
        }
    } else if (kid == T4K_GEMM_GATE8) {
        m->gemm_gate8_seen[g]++;
    } else if (kid == T4K_QK_ROPE_KV) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[248 / 8]); /* row_meta */
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[256 / 8]); /* block_table */
        m->vram_meta_checks[g] += 2u;
    } else if (kid == T4K_INDEX_SCORE) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[3]); /* row_meta */
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[4]); /* block_table */
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[8]); /* tile_descs */
        m->vram_meta_checks[g] += 3u;
        m->last_score_max_blocks[g] = u[52 / 4];
        m->last_score_gx[g] = gx;
    } else if (kid == T4K_INDEX_TOPK) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[2]); /* row_meta */
        m->vram_meta_checks[g]++;
    } else if (kid == T4K_GQA_HEADS) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[6]); /* row_meta */
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[7]); /* block_table */
        m->vram_meta_checks[g] += 2u;
        m->last_gqa_splits[g] = u[84 / 4];
        m->last_gqa_gx[g] = gx;
    } else if (kid == T4K_ROUTER_GEMV) {
        CHECK(is_sys == 4); /* NOBAR_NOREL concurrent with Shared Gate+Up */
        m->router_gemv_nobar_seen[g]++;
    } else if (kid == T4K_ROUTER_TOPK) {
        CHECK(is_sys == 3); /* NOBAR concurrent with Shared Down */
        m->router_topk_nobar_seen[g]++;
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[48 / 8]); /* row_meta */
        m->vram_meta_checks[g]++;
#ifdef MM_TP_EXPERTS
        CHECK(u[8] == 0u && u[9] == 128u);
#else
        CHECK(u[8] == g && u[9] == 32u);
#endif
    } else if (kid == T4K_MOE_GROUP) {
        CHECK(gx == bx && bx == 32u * u[5] && u[5] == (u[4] + 31u) / 32u);
        CHECK(lds == MM_MOE_GROUP_LDS);
        m->moe_group16_seen[g]++;
    } else if (kid == T4K_MOE_W4A16_GU) {
        CHECK(gx % ((MM_EXPERT_INTER_GPU / 16u) * 128u) == 0 && bx == 128u && lds == 8192u);
    } else if (kid == T4K_MOE_W4A16_DN) {
        CHECK(gx % MM_MOE_DN_THREADS == 0 && bx == MM_MOE_DN_BLOCK && lds == MM_MOE_DN_LDS);
    } else if (kid == T4K_MOE_FOLD) {
        m->moe_fold_seen[g]++;
    } else if (kid == T4K_MOE_GROUP8) {
        CHECK(gx == 32u && bx == 32u && lds == 0u);
        m->moe_group8_seen[g]++;
    } else if (kid == T4K_MOE_W4A16_GU8) {
        CHECK(gx == 32u * (MM_EXPERT_INTER_GPU / 16u) * 128u && bx == 128u && lds == 4096u);
        m->moe_gu8_seen[g]++;
    } else if (kid == T4K_MOE_W4A16_DN8) {
        CHECK(gx == 32u * MM_MOE_DN_THREADS && bx == MM_MOE_DN_BLOCK && lds == MM_MOE_DN_LDS);
        m->moe_dn8_seen[g]++;
    } else if (kid == T4K_MOE_FOLD8) {
        CHECK(gx == 8u * 12u * 128u && bx == 128u && lds == 0u);
        m->moe_fold8_seen[g]++;
    } else if (kid == T4K_LAMPORT_AR_UNFUSED) {
        m->ar_unfused_seen[g]++;
        uint32_t aidx = m->ar_all_seen[g]++;
        CHECK(aidx < 4096u);
        uint32_t N_tot = u[0x58 / 4];
        uint32_t msg_b = N_tot * 4u;
        CHECK(msg_b > 0u && (N_tot % m->eng_ptr->cfg.hidden) == 0u);
        for (uint32_t r = 0u; r < 4u; r++)
            m->ar_all_inbox[g][aidx][r] = u64[3u + r];
        m->ar_all_msg_bytes[g][aidx] = msg_b;
        m->ar_all_cur_sb[g][aidx] = u[0x60 / 4];
        m->ar_all_clr_sb[g][aidx] = u[0x64 / 4];
        m->ar_all_m_rows[g][aidx] = N_tot / m->eng_ptr->cfg.hidden;
    } else if (kid == T4K_LAMPORT_AR) {
        uint32_t idx = m->ar_seen[g]++;
        CHECK(idx < 4096u);
        if (u64[136 / 8])
            CHECK(u[39] == 4096u && u[40] == MM_MOE_PLAN_OFFSET);
        uint32_t M_pad = u[0xA4 / 4];
        uint32_t N = u[0x58 / 4];
        uint32_t msg_b = N * M_pad * 4u;
        uint32_t slot_stride = 4u * msg_b;
        CHECK(slot_stride > 0);
        m->ar_cur_slots[g][idx] = u[0x60 / 4] / slot_stride;
        m->ar_clr_slots[g][idx] = u[0x64 / 4] / slot_stride;
        m->ar_m_pad[g][idx] = M_pad;
        uint32_t aidx = m->ar_all_seen[g]++;
        CHECK(aidx < 4096u);
        for (uint32_t r = 0u; r < 4u; r++)
            m->ar_all_inbox[g][aidx][r] = u64[3u + r];
        m->ar_all_msg_bytes[g][aidx] = msg_b;
        m->ar_all_cur_sb[g][aidx] = u[0x60 / 4];
        m->ar_all_clr_sb[g][aidx] = u[0x64 / 4];
        m->ar_all_m_rows[g][aidx] = M_pad;
    } else if (kid == T4K_AUX_CAPTURE) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[32 / 8]); /* row_meta */
        m->vram_meta_checks[g]++;
        m->aux_seen[g]++;
    } else if (kid == T4K_LM_HEAD) {
        check_in_gpu_vram_meta(m->eng_ptr, g, u64[32 / 8]); /* head_gather */
        m->vram_meta_checks[g]++;
        m->lm_head_seen[g]++;
        m->lm_head_n_head[g] = u[0x28 / 4];
    } else if (kid == T4K_ARGMAX) {
        m->last_am_gx[g] = gx;
    } else if (kid == T4K_DS_FC) {
        const DsparkFcKernarg *kf = (const DsparkFcKernarg *)(uintptr_t)ka_va;
        if ((kf->flags & 2u) != 0u) {
            check_in_gpu_vram_meta(m->eng_ptr, g, kf->x_ptr); /* vram_ds_aux_ptrs */
            m->vram_meta_checks[g]++;
            m->ds_fc_ind_seen[g]++;
        }
    } else if (kid == T4K_DS_ROPE_RING) {
        const DsparkRopeRingKernarg *kr = (const DsparkRopeRingKernarg *)(uintptr_t)ka_va;
        check_in_gpu_vram_meta(m->eng_ptr, g, kr->pos_ptr);
        m->vram_meta_checks[g]++;
        if (kr->flags == 0u) { /* flags == 0: Mode 0 context ring scatter */
            CHECK(kr->pos_ptr == m->eng_ptr->vram_ds_ctx_pos[g]);
            check_in_gpu_vram_meta(m->eng_ptr, g, kr->q_out_ptr); /* ds_slots */
            check_in_gpu_vram_meta(m->eng_ptr, g, kr->k_out_ptr); /* ds_ring_ktab */
            check_in_gpu_vram_meta(m->eng_ptr, g, kr->v_out_ptr); /* ds_ring_vtab */
            m->vram_meta_checks[g] += 3u;
        } else {
            CHECK(kr->pos_ptr == m->eng_ptr->vram_ds_pos[g]);
        }
        if (is_sys == 2)
            m->ds_agent_seen[g]++;
    } else if (kid == T4K_DS_ATTN) {
        const DsparkAttnKernarg *ka = (const DsparkAttnKernarg *)(uintptr_t)ka_va;
        check_in_gpu_vram_meta(m->eng_ptr, g, ka->reserved3); /* ds_seq_descs */
        m->vram_meta_checks[g]++;
        if (is_sys == 2)
            m->ds_agent_seen[g]++;
    } else if (kid == T4K_DS_MARKOV) {
        const T4DsparkMarkovKernarg *km = (const T4DsparkMarkovKernarg *)(uintptr_t)ka_va;
        uint32_t idx = m->mk_seen[g]++;
        CHECK(idx < 256u);
        CHECK(is_sys == 1);
        m->mk_tok_ptrs[g][idx] = u64[0];
        m->mk_conf_ptrs[g][idx] = u64[1];
        m->mk_conf_b_ptrs[g][idx] = u64[7];
        m->mk_cur_slots[g][idx] = u[0x90 / 4];
        m->mk_clr_slots[g][idx] = u[0x94 / 4];
        m->mk_n_seqs[g][idx] = u[0x9C / 4];
        m->mk_base_last_tok[g][idx] = km->base.last_token;
        for (uint32_t b = 0u; b < MM_T4_MK_MAX_SEQS; b++)
            m->mk_last_tokens[g][idx][b] = km->last_tokens[b];
    }
}

static void emit_or_rec(MockCtx *m, uint32_t g, uint64_t d, uint64_t k,
                        uint32_t gx, uint32_t bx, uint32_t lds, int fence) {
    CHECK(g < 4u);
    if (m->ib_rec_mode[g]) {
        CHECK(m->ib_dw_count[g] + 16u <= m->ib_max_dw[g]);
        uint8_t *pkt = (uint8_t *)(uintptr_t)(m->ib_va[g] + (uint64_t)m->ib_dw_count[g] * 4u);
        memset(pkt, 0, 64u);
        uint16_t hdr = (m->ib_dw_count[g] == 0u) ? 1u : (uint16_t)fence;
        uint16_t setup = 1u;
        uint16_t wg_x = (uint16_t)bx;
        memcpy(pkt + 0x00, &hdr, 2u);
        memcpy(pkt + 0x02, &setup, 2u);
        memcpy(pkt + 0x04, &wg_x, 2u);
        memcpy(pkt + 0x0C, &gx, 4u);
        memcpy(pkt + 0x1C, &lds, 4u);
        memcpy(pkt + 0x20, &d, 8u);
        memcpy(pkt + 0x28, &k, 8u);
        m->ib_dw_count[g] += 16u;
        return;
    }
    record_dispatch(m, g, d, k, gx, bx, lds, fence);
}

static void cb_enq(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    emit_or_rec((MockCtx *)ctx, g, d, k, gx, bx, l, 2);
}
static void cb_enq_nr(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    emit_or_rec((MockCtx *)ctx, g, d, k, gx, bx, l, 0);
}
static void cb_enq_sys(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    emit_or_rec((MockCtx *)ctx, g, d, k, gx, bx, l, 1);
}
static void cb_enq_nb(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    emit_or_rec((MockCtx *)ctx, g, d, k, gx, bx, l, 3);
}
static void cb_enq_nb_nr(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    emit_or_rec((MockCtx *)ctx, g, d, k, gx, bx, l, 4);
}
static uint64_t cb_ib_alloc(void *ctx, uint32_t g, uint64_t bytes) {
    (void)g;
    return mock_alloc((MockCtx *)ctx, bytes);
}
static void cb_ib_begin(void *ctx, uint32_t g, uint64_t ib_va, uint32_t max_bytes) {
    MockCtx *m = (MockCtx *)ctx;
    CHECK(g < 4u);
    m->ib_rec_mode[g] = 1;
    m->ib_va[g] = ib_va;
    m->ib_max_dw[g] = max_bytes >> 2;
    m->ib_dw_count[g] = 0u;
}
static uint32_t cb_ib_end(void *ctx, uint32_t g) {
    MockCtx *m = (MockCtx *)ctx;
    CHECK(g < 4u);
    m->ib_rec_mode[g] = 0;
    m->ib_va[g] = 0u;
    return m->ib_dw_count[g];
}
static void cb_enqueue_ib(void *ctx, uint32_t g, uint64_t ib_va, uint32_t ib_dw_count) {
    MockCtx *m = (MockCtx *)ctx;
    CHECK(g < 4u && ib_va != 0u && (ib_dw_count % 16u) == 0u && ib_dw_count > 0u);
    m->ib_replay_calls[g]++;
    uint32_t n_pkts = ib_dw_count / 16u;
    for (uint32_t i = 0; i < n_pkts; i++) {
        const uint8_t *pkt = (const uint8_t *)(uintptr_t)(ib_va + (uint64_t)i * 64u);
        uint16_t hdr = 0, wg_x = 0;
        uint32_t gx = 0, lds = 0;
        uint64_t desc_va = 0, ka_va = 0;
        memcpy(&hdr, pkt + 0x00, 2u);
        memcpy(&wg_x, pkt + 0x04, 2u);
        memcpy(&gx, pkt + 0x0C, 4u);
        memcpy(&lds, pkt + 0x1C, 4u);
        memcpy(&desc_va, pkt + 0x20, 8u);
        memcpy(&ka_va, pkt + 0x28, 8u);
        record_dispatch(m, g, desc_va, ka_va, gx, (uint32_t)wg_x, lds, (int)hdr);
    }
}

static int64_t cb_sync(void *ctx) {
    MockCtx *m = (MockCtx *)ctx;
    m->sync_calls++;
    T4Engine *e = m->eng_ptr;
    for (uint32_t g = 0; g < 4u; g++)
        m->batch_disps[g] = 0u;
    /* Populate deterministic cross-rank argmax outputs including an exact tie! */
    for (uint32_t g = 0; g < 4u; g++) {
        float *vals = (float *)(uintptr_t)e->sh_argmax_val[g];
        uint32_t *idxs = (uint32_t *)(uintptr_t)e->sh_argmax_idx[g];
        for (uint32_t h = 0; h < 64u; h++) {
            if (h == 0) {
                /* Exact tie between rank 1 and rank 3 -> rank 1 (lower global ID) MUST win! */
                vals[h] = (g == 1 || g == 3) ? 9.5f : 1.0f;
                idxs[h] = g * e->cfg.vocab_local + 77u;
            } else {
                uint32_t win_g = (h + m->sim_step) & 3u;
                vals[h] = (g == win_g) ? (10.0f + (float)h) : 0.5f;
                idxs[h] = g * e->cfg.vocab_local + h + 10u;
            }
        }
    }
    if (e->sh_ds_out_toks) {
        for (uint32_t g = 0; g < e->cfg.n_gpus; g++) {
            uint32_t *dt = (uint32_t *)(uintptr_t)(e->sh_ds_out_toks + (uint64_t)g * e->ds_out_rank_stride_b);
            for (uint32_t i = 0; i < 4u * 7u; i++)
                dt[i] = 4000u + i;
            if (m->inject_mk_mismatch_rank == (int)g)
                dt[0] = 9999u;
        }
    }
    if (m->inject_ar_timeout_rank >= 0) {
        uint32_t *tos = (uint32_t *)(uintptr_t)e->sh_timeout_rec;
        tos[(uint32_t)m->inject_ar_timeout_rank * 4u] = 1u;
    }
    if (m->inject_mk_timeout_rank >= 0 && e->sh_ds_mk_to) {
        uint32_t *mk_to = (uint32_t *)(uintptr_t)e->sh_ds_mk_to;
        mk_to[(uint32_t)m->inject_mk_timeout_rank * 4u] = 1u;
    }
    return 0;
}

static const T4LayerPtrs *cb_layer(void *ctx, uint32_t g, uint32_t l) {
    return &((MockCtx *)ctx)->layers[g][l];
}
static const T4DraftLayerPtrs *cb_dlayer(void *ctx, uint32_t g, uint32_t dl) {
    return &((MockCtx *)ctx)->dlayers[g][dl];
}

/* Simulate 4-rank Lamport push/poll/clear on recorded AR packets [start..end) against
 * per-GPU inbox backing slabs (initialized to MM_LAMPORT_SENTINEL), proving that:
 *   1. Every packet's inbox range lies strictly inside [base[r], base[r] + slab_bytes).
 *   2. Before each collective push, EVERY row (first & last word) in cur_slot on all 4 ranks
 *      still holds SENTINEL (zero stale data from any prior shape!).
 *   3. All 4 ranks push distinct non-sentinel payloads and clear clr_slot rows back to SENTINEL.
 */
static void verify_lamport_wire_seq(const MockCtx *m, const uint64_t *base, uint64_t slab_bytes,
                                    uint32_t start, uint32_t end, uint32_t H) {
    CHECK(end > start);
    for (uint32_t g = 0u; g < 4u; g++)
        CHECK(m->ar_all_seen[g] >= end);

    /* Keep one 32-bit state word per row-endpoint (2 words per 24576-byte row) in shadow memory. */
    uint64_t row_bytes = (uint64_t)H * 4u;
    CHECK((slab_bytes % row_bytes) == 0u);
    uint64_t total_rows = slab_bytes / row_bytes;
    uint32_t *sim[4];
    for (uint32_t r = 0u; r < 4u; r++) {
        sim[r] = (uint32_t *)malloc((size_t)(total_rows * 2u * sizeof(uint32_t)));
        CHECK(sim[r] != NULL);
        for (uint64_t i = 0u; i < total_rows * 2u; i++)
            sim[r][i] = MM_LAMPORT_SENTINEL;
    }

    for (uint32_t c = start; c < end; c++) {
        uint32_t msg_b = m->ar_all_msg_bytes[0][c];
        uint32_t cur_sb = m->ar_all_cur_sb[0][c];
        uint32_t clr_sb = m->ar_all_clr_sb[0][c];
        uint32_t m_rows = m->ar_all_m_rows[0][c];
        CHECK(msg_b == (uint32_t)(m_rows * row_bytes));
        for (uint32_t g = 0u; g < 4u; g++) {
            CHECK(m->ar_all_msg_bytes[g][c] == msg_b);
            CHECK(m->ar_all_cur_sb[g][c] == cur_sb);
            CHECK(m->ar_all_clr_sb[g][c] == clr_sb);
            CHECK(m->ar_all_m_rows[g][c] == m_rows);
            for (uint32_t r = 0u; r < 4u; r++) {
                uint64_t ptr = m->ar_all_inbox[g][c][r];
                CHECK(ptr == m->ar_all_inbox[0][c][r]);
                CHECK(ptr >= base[r] && ptr + 3ull * 4ull * msg_b <= base[r] + slab_bytes);
                CHECK(((ptr - base[r]) % row_bytes) == 0u);
            }
        }
        uint64_t base_row_off[4];
        for (uint32_t r = 0u; r < 4u; r++)
            base_row_off[r] = (m->ar_all_inbox[0][c][r] - base[r]) / row_bytes;
        uint64_t cur_row = cur_sb / row_bytes;
        uint64_t clr_row = clr_sb / row_bytes;
        CHECK(cur_sb % row_bytes == 0u && clr_sb % row_bytes == 0u);

        /* Phase 1: Verify cur_slot is strictly SENTINEL before any rank pushes, then push! */
        for (uint32_t dst = 0u; dst < 4u; dst++) {
            for (uint32_t src = 0u; src < 4u; src++) {
                uint64_t r0 = base_row_off[dst] + cur_row + (uint64_t)src * m_rows;
                for (uint32_t row = 0u; row < m_rows; row++) {
                    uint64_t idx = (r0 + row) * 2u;
                    CHECK(sim[dst][idx + 0u] == MM_LAMPORT_SENTINEL);
                    CHECK(sim[dst][idx + 1u] == MM_LAMPORT_SENTINEL);
                    uint32_t tag = 0x3F800000u ^ ((c & 0xFFu) << 12) ^ (src << 8) ^ row;
                    CHECK(tag != MM_LAMPORT_SENTINEL);
                    sim[dst][idx + 0u] = tag;
                    sim[dst][idx + 1u] = tag ^ 1u;
                }
            }
        }
        /* Phase 2: Clear clr_slot back to SENTINEL on own inbox for all 4 peer slices. */
        for (uint32_t dst = 0u; dst < 4u; dst++) {
            for (uint32_t src = 0u; src < 4u; src++) {
                uint64_t r0 = base_row_off[dst] + clr_row + (uint64_t)src * m_rows;
                for (uint32_t row = 0u; row < m_rows; row++) {
                    uint64_t idx = (r0 + row) * 2u;
                    sim[dst][idx + 0u] = MM_LAMPORT_SENTINEL;
                    sim[dst][idx + 1u] = MM_LAMPORT_SENTINEL;
                }
            }
        }
        /* Phase 3: Poll cur_slot on own inbox -> every row must equal this call's exact payload! */
        for (uint32_t dst = 0u; dst < 4u; dst++) {
            for (uint32_t src = 0u; src < 4u; src++) {
                uint64_t r0 = base_row_off[dst] + cur_row + (uint64_t)src * m_rows;
                for (uint32_t row = 0u; row < m_rows; row++) {
                    uint64_t idx = (r0 + row) * 2u;
                    uint32_t tag = 0x3F800000u ^ ((c & 0xFFu) << 12) ^ (src << 8) ^ row;
                    CHECK(sim[dst][idx + 0u] == tag);
                    CHECK(sim[dst][idx + 1u] == (tag ^ 1u));
                }
            }
        }
    }

    for (uint32_t r = 0u; r < 4u; r++)
        free(sim[r]);
}

int main(void) {
    MockCtx mock;
    memset(&mock, 0, sizeof(mock));
    mock.inject_ar_timeout_rank = -1;
    mock.inject_mk_timeout_rank = -1;
    mock.inject_mk_mismatch_rank = -1;
    mock.cap = 262144u;
    mock.log = (RecDisp *)calloc(mock.cap, sizeof(RecDisp));
    CHECK(mock.log != NULL);

    for (uint32_t g = 0; g < 4u; g++) {
        for (uint32_t l = 0; l < 60u; l++) {
            T4LayerPtrs *lp = &mock.layers[g][l];
            uint64_t base = 0x20000000ull + (uint64_t)g * 0x1000000ull + (uint64_t)l * 0x10000ull;
            lp->input_layernorm = base + 0x100;
            lp->post_attn_layernorm = base + 0x200;
            lp->q_norm = base + 0x300;
            lp->k_norm = base + 0x400;
            lp->q_proj_w = base + 0x500; lp->q_proj_s = base + 0x600;
            lp->k_proj_w = base + 0x700; lp->k_proj_s = base + 0x800;
            lp->v_proj_w = base + 0x900; lp->v_proj_s = base + 0xA00;
            lp->o_proj_w = base + 0xB00; lp->o_proj_s = base + 0xC00;
            lp->mlp_gate_w = base + 0xD00; lp->mlp_gate_s = base + 0xE00;
            lp->mlp_up_w = base + 0xF00; lp->mlp_up_s = base + 0x1000;
            lp->mlp_down_w = base + 0x1100; lp->mlp_down_s = base + 0x1200;
            lp->router_w = base + 0x1300; lp->router_bias = base + 0x1400;
            lp->exp_w1_w = base + 0x1500; lp->exp_w1_s = base + 0x1600;
            lp->exp_w3_w = base + 0x1700; lp->exp_w3_s = base + 0x1800;
            lp->exp_w2_w = base + 0x1900; lp->exp_w2_s = base + 0x1A00;
            lp->kv_cache_k = base + 0x2000;
            lp->kv_cache_v = base + 0x3000;
            lp->index_cache = base + 0x4000;
            lp->iq_w = base + 0x5000; lp->iq_s = base + 0x5100;
            lp->ik_w = base + 0x5200; lp->ik_s = base + 0x5300;
            lp->iq_norm = base + 0x5400; lp->ik_norm = base + 0x5500;
            lp->is_moe = (l >= 3u) ? 1u : 0u;
        }
        for (uint32_t dl = 0; dl < 5u; dl++) {
            T4DraftLayerPtrs *dp = &mock.dlayers[g][dl];
            uint64_t base = 0x50000000ull + (uint64_t)g * 0x1000000ull + (uint64_t)dl * 0x10000ull;
            dp->input_layernorm = base + 0x100;
            dp->post_attn_layernorm = base + 0x200;
            dp->q_norm = base + 0x300; dp->k_norm = base + 0x400;
            dp->q_proj_w = base + 0x500; dp->q_proj_s = base + 0x600;
            dp->k_proj_w = base + 0x700; dp->k_proj_s = base + 0x800;
            dp->v_proj_w = base + 0x900; dp->v_proj_s = base + 0xA00;
            dp->o_proj_w = base + 0xB00; dp->o_proj_s = base + 0xC00;
            dp->mlp_gate_w = base + 0xD00; dp->mlp_gate_s = base + 0xE00;
            dp->mlp_up_w = base + 0xF00; dp->mlp_up_s = base + 0x1000;
            dp->mlp_down_w = base + 0x1100; dp->mlp_down_s = base + 0x1200;
        }
    }

    /* Init T4Runtime (pool=256 pages, max_reqs=8, max_pages_req=64) */
    T4Config rcfg = {256u, 8u, 64u, 256u, 128u, 16u, 200020u, 0u};
    size_t arena_sz = t4_runtime_arena_bytes(&rcfg);
    void *arena = calloc(1, arena_sz);
    CHECK(arena != NULL);
    T4Runtime rt;
    CHECK(t4_runtime_init(&rt, &rcfg, arena, arena_sz) == 0);

    T4EngineConfig ecfg;
    memset(&ecfg, 0, sizeof(ecfg));
    ecfg.n_gpus = 4u;
    ecfg.n_layers = 60u;
    ecfg.n_dense_layers = 3u;
    ecfg.hidden = 6144u;
    ecfg.q_per_gpu = 16u;
    ecfg.kv_per_gpu = 1u;
    ecfg.dense_inter_gpu = 3072u;
    ecfg.shared_inter_gpu = 768u;
    ecfg.experts_per_gpu = MM_EXPERTS_PER_GPU;
    ecfg.vocab_local = 50016u;
    ecfg.max_rows = 256u;
    ecfg.max_reqs = 8u;
    ecfg.max_pages_req = 64u;
    ecfg.kv_pool_pages = 256u;
    ecfg.aux_ring_slots = 64u;
#if MM_DSPARK
    ecfg.enable_dspark = 1u;
#else
    ecfg.enable_dspark = 0u;
#endif
    ecfg.n_draft_leases = rt.n_leases;
    ecfg.draft_ring_slots = 4096u;
    ecfg.draft_cos_max_pos = 4096u;
    ecfg.tap_layers[0] = 3u; ecfg.tap_layers[1] = 17u; ecfg.tap_layers[2] = 31u;
    ecfg.tap_layers[3] = 45u; ecfg.tap_layers[4] = 59u;
    ecfg.kv_layer_stride_b = 256ull * 32768ull;
    for (uint32_t g = 0; g < 4u; g++) {
        uint64_t code_va = mock_alloc(&mock, g_t4_kcode_bytes + 4096u);
        memcpy((void *)(uintptr_t)code_va, g_t4_kcode_blob, (size_t)g_t4_kcode_bytes);
        mock.code_base[g] = code_va;
        for (uint32_t k = 0; k < T4K_COUNT; k++)
            ecfg.kcode_va[g][k] = code_va + (uint64_t)k * T4_KSLOT_BYTES;
#if !MM_DSPARK
        ecfg.kcode_va[g][T4K_DS_FC] = 0;
        ecfg.kcode_va[g][T4K_DS_MARKOV] = 0;
#endif
#ifndef MM_TP_EXPERTS
        ecfg.kcode_va[g][T4K_MOE_GROUP8] = 0;
        ecfg.kcode_va[g][T4K_MOE_W4A16_GU8] = 0;
        ecfg.kcode_va[g][T4K_MOE_W4A16_DN8] = 0;
        ecfg.kcode_va[g][T4K_MOE_FOLD8] = 0;
#endif
        ecfg.embed_vram[g] = 0x30000000ull + g * 0x1000u;
        ecfg.final_norm_vram[g] = 0x31000000ull + g * 0x1000u;
        ecfg.lm_head_vram[g] = 0x32000000ull + g * 0x1000u;
        ecfg.kv_k_pool[g] = 0x40000000ull + g * 0x100000ull;
        ecfg.kv_v_pool[g] = 0x41000000ull + g * 0x100000ull;
        ecfg.kv_ik_pool[g] = 0x42000000ull + g * 0x100000ull;
        ecfg.ds_fc[g] = 0x60000000ull + g * 0x1000u;
        ecfg.ds_hidden_norm[g] = 0x61000000ull + g * 0x1000u;
        ecfg.ds_final_norm[g] = 0x62000000ull + g * 0x1000u;
        mock.conf_b_bf16_host[g] = 0x3E00u; /* 0.125f in BF16 */
        ecfg.ds_conf_w[g] = 0x63000000ull + g * 0x1000u;
        ecfg.ds_conf_b_bf16[g] = (uint64_t)(uintptr_t)&mock.conf_b_bf16_host[g];
        ecfg.ds_markov_w1[g] = 0x65000000ull + g * 0x1000u;
        ecfg.ds_markov_w2[g] = 0x66000000ull + g * 0x1000u;
    }

    T4BackendOps ops = {
        &mock, cb_alloc_vram, cb_alloc_p2p, cb_alloc_sh,
        cb_enq, cb_enq_nr, cb_enq_sys, cb_enq_nb, cb_enq_nb_nr, cb_sync, cb_layer, cb_dlayer,
        cb_ib_alloc, cb_ib_begin, cb_ib_end, cb_enqueue_ib
    };
    T4Engine eng;
    CHECK(t4_engine_init(&eng, &ecfg, &ops) == 0);
    mock.eng_ptr = &eng;

    /* Verify every per-shape Lamport ring was pre-filled with SENTINEL at init, then
     * hardware-protect ar_inbox/ds_ar_inbox as PROT_READ so ANY hot-path CPU write
     * across shape transitions triggers SIGSEGV immediately! */
    for (uint32_t g = 0u; g < 4u; g++) {
        CHECK(eng.ar_inbox_bytes > 0u && (eng.ar_inbox_bytes & 4095u) == 0u);
        const uint32_t *ar_w = (const uint32_t *)(uintptr_t)eng.ar_inbox[g];
        CHECK(ar_w[0] == MM_LAMPORT_SENTINEL);
        CHECK(ar_w[eng.ar_inbox_bytes / 4u - 1u] == MM_LAMPORT_SENTINEL);
        for (uint32_t s = 0u; s < eng.ar_n_shapes; s++)
            CHECK(ar_w[eng.ar_shape_off[s] / 4u] == MM_LAMPORT_SENTINEL);
        CHECK(mprotect((void *)(uintptr_t)eng.ar_inbox[g], (size_t)eng.ar_inbox_bytes, PROT_READ) == 0);
#if MM_DSPARK
        CHECK(eng.ds_ar_inbox_bytes > 0u && (eng.ds_ar_inbox_bytes & 4095u) == 0u);
        const uint32_t *ds_w = (const uint32_t *)(uintptr_t)eng.ds_ar_inbox[g];
        CHECK(ds_w[0] == MM_LAMPORT_SENTINEL);
        CHECK(ds_w[eng.ds_ar_inbox_bytes / 4u - 1u] == MM_LAMPORT_SENTINEL);
        for (uint32_t d = 0u; d < eng.ds_ar_n_shapes; d++)
            CHECK(ds_w[eng.ds_ar_shape_off[d] / 4u] == MM_LAMPORT_SENTINEL);
        CHECK(mprotect((void *)(uintptr_t)eng.ds_ar_inbox[g], (size_t)eng.ds_ar_inbox_bytes, PROT_READ) == 0);
#endif
    }

    /* Verify RoPE inv_freq[0..31] matches exact IEEE-754 10000000^(-2*i/64) bit-for-bit */
    for (uint32_t i = 0; i < 32u; i++) {
        float expected = (float)pow(10000000.0, -2.0 * (double)i / 64.0);
        uint32_t got_bits = 0, exp_bits = 0;
        memcpy(&got_bits, &eng.inv_freq[i], 4);
        memcpy(&exp_bits, &expected, 4);
        CHECK(got_bits == exp_bits);
    }
#if MM_DSPARK
    /* Verify 1-element BF16 confidence bias was widened to FP32 in dedicated VRAM buffer */
    for (uint32_t g = 0; g < 4u; g++) {
        CHECK(eng.ds_conf_b_f32[g] != ecfg.ds_conf_b_bf16[g]);
        CHECK(*(const uint32_t *)(uintptr_t)eng.ds_conf_b_f32[g] == 0x3E000000u);
    }
#endif

    /* Admit C=4 mixed workload: 3 verify-8 decodes (pos 31, 127, 2300) + 1 prefill (18 toks) => M_valid=42, M_pad=48!
     * Also simulate a shared partial page on seq 0 so CoW copy triggers! */
    uint32_t tok_a[2300];
    for (uint32_t i = 0; i < 2300u; i++) tok_a[i] = 100u + i;
    int s0 = t4_admit_preloaded_decode(&rt, tok_a, 31u, 32u, 8u, 7001u);
    int s1 = t4_admit_preloaded_decode(&rt, tok_a, 127u, 32u, 8u, 7002u);
    int s2 = t4_admit_preloaded_decode(&rt, tok_a, 2300u, 32u, 8u, 7003u);
    int s3 = t4_admit_request(&rt, tok_a, 18u, 32u, 8u, 0u);
    CHECK(s0 >= 0 && s1 >= 0 && s2 >= 0 && s3 >= 0);
    /* Force ref_cnt=2 on seq 0's partial page 0 so CoW copy emits 1 T4CowCopyOp! */
    uint32_t p0 = t4_get_phys_page(&rt, (uint32_t)s0, 0u);
    kv_pool_retain(&rt.full_pool, p0);

    T4StepPlan plan;
    CHECK(t4_build_step(&rt, &plan) == 0);
    CHECK(plan.m_valid == 42u);
    CHECK(plan.m_pad == 48u);       /* non-power-of-2! */
    CHECK(plan.n_cow_ops == 1u);
    CHECK(plan.n_head == 25u);      /* 8 + 8 + 8 + 1 final prefill token! */

    uint32_t head_toks[T4_TOKEN_BUDGET];
    CHECK(t4_engine_exec_step(&eng, &rt, &plan, head_toks, NULL) == 0);

    /* Verify exact tie-break at head 0 (rank 1 vs rank 3 -> rank 1 wins!) */
    CHECK(head_toks[0] == 1u * 50016u + 77u);

    /* Verify ALL 4 ranks received IDENTICAL dispatch counts, 1 CoW, aux taps, 120 ARs, 1 LM-head! */
    for (uint32_t g = 0; g < 4u; g++) {
        CHECK(mock.per_gpu[g] == mock.per_gpu[0]);
        CHECK(mock.cow_seen[g] == 1u);
        CHECK(mock.aux_seen[g] == (ecfg.enable_dspark ? 5u : 0u));
        CHECK(mock.lm_head_seen[g] == 1u);
        CHECK(mock.lm_head_n_head[g] == 25u);
        CHECK(mock.router_gemv_nobar_seen[g] == 57u); /* 57 MoE layers overlapped */
        CHECK(mock.router_topk_nobar_seen[g] == 57u);
        CHECK(mock.ar_seen[g] == 120u); /* 2 ARs x 60 layers */
        for (uint32_t c = 0; c < 120u; c++) {
            CHECK(mock.ar_m_pad[g][c] == 48u);
            CHECK(mock.ar_cur_slots[g][c] == (c % 3u));
            CHECK(mock.ar_clr_slots[g][c] == ((c + 2u) % 3u));
        }
    }

    /* Verify exact small-M (M_pad=8 < 32) target path exercises T4K_GEMM_LIN8/GATE8 (PIPE_QKV/UNROLL=2),
     * unfused 24-WG/row AR + k_moe_fold + RMSNorm, fixed-M_pad IB record + in-place patch + replay,
     * and passes every replayed packet against its real compiled 64-byte HSA descriptor.
     * Also verify incremental block-table delta writes: s0's pages are unchanged -> 0 new writes,
     * then mutating one page writes exactly 1 entry across all 4 GPUs! */
    CHECK(eng.stat_ib_misses == 0u && eng.stat_ib_hits == 0u); /* CoW step bypassed IB cache */
    uint64_t bt_w_after_step1 = eng.stat_bt_writes;
    CHECK(bt_w_after_step1 > 0u);
    t4_cancel_request(&rt, (uint32_t)s1);
    t4_cancel_request(&rt, (uint32_t)s2);
    t4_cancel_request(&rt, (uint32_t)s3);
    CHECK(t4_build_step(&rt, &plan) == 0);
    CHECK(plan.m_valid == 8u && plan.m_pad == 8u);
    CHECK(t4_engine_exec_step(&eng, &rt, &plan, head_toks, NULL) == 0);
    CHECK(eng.stat_ib_misses == 1u && eng.stat_ib_hits == 0u);
    CHECK(eng.stat_bt_writes == bt_w_after_step1); /* unchanged pages: 0 VRAM writes! */
    for (uint32_t g = 0; g < 4u; g++) {
        CHECK(mock.ib_replay_calls[g] == 1u);
        CHECK(mock.gemm_lin8_seen[g] == 180u);  /* QKV + O + Down across 60 layers */
        CHECK(mock.gemm_gate8_seen[g] == 60u);  /* Dense/Shared Gate+Up across 60 layers */
        CHECK(mock.ar_unfused_seen[g] == 120u); /* 2 ARs x 60 layers */
#ifdef MM_TP_EXPERTS
        CHECK(mock.moe_group8_seen[g] == 57u);  /* m_valid=8, M_pad=8 -> 8-row TP4 fast path! */
        CHECK(mock.moe_gu8_seen[g] == 57u);
        CHECK(mock.moe_dn8_seen[g] == 57u);
        CHECK(mock.moe_fold8_seen[g] == 57u);
        CHECK(mock.moe_fold_seen[g] == 0u);
#else
        CHECK(mock.moe_fold_seen[g] == 57u);    /* 57 MoE layers */
#endif
        CHECK(mock.vram_meta_checks[g] > 500u); /* every kernel-read table verified in local VRAM */
        CHECK(((const uint32_t *)(uintptr_t)eng.vram_tok_ids[g])[0] == plan.tok_ids[0]);
        const uint32_t *vbt = (const uint32_t *)(uintptr_t)eng.vram_block_table[g];
        CHECK(vbt[(uint64_t)s0 * ecfg.max_pages_req + 0u] == rt.bt_full[(uint64_t)s0 * ecfg.max_pages_req + 0u]);
    }
    /* Force a single page change (CoW / page swap) on s0 -> MUST write exactly 1 block-table entry
     * AND replay from cached IB! */
    uint32_t orig_s0_p0 = rt.bt_full[(uint64_t)s0 * ecfg.max_pages_req + 0u];
    rt.bt_full[(uint64_t)s0 * ecfg.max_pages_req + 0u] = orig_s0_p0 ^ 1u;
    CHECK(t4_engine_exec_step(&eng, &rt, &plan, head_toks, NULL) == 0);
    CHECK(eng.stat_ib_misses == 1u && eng.stat_ib_hits == 1u);
    CHECK(eng.stat_bt_writes == bt_w_after_step1 + 1u);
    for (uint32_t g = 0; g < 4u; g++) {
        const uint32_t *vbt = (const uint32_t *)(uintptr_t)eng.vram_block_table[g];
        CHECK(vbt[(uint64_t)s0 * ecfg.max_pages_req + 0u] == (orig_s0_p0 ^ 1u));
    }
    /* Restore page and mutate grid_splits + n_head on IB hit -> MUST patch GQA + LM-head + Argmax in-place! */
    rt.bt_full[(uint64_t)s0 * ecfg.max_pages_req + 0u] = orig_s0_p0;
    T4StepPlan patched_plan = plan;
    patched_plan.grid_splits = 4u;
    patched_plan.n_head = 3u;
    CHECK(t4_engine_exec_step(&eng, &rt, &patched_plan, head_toks, NULL) == 0);
    CHECK(eng.stat_ib_misses == 1u && eng.stat_ib_hits == 2u);
    CHECK(eng.stat_bt_writes == bt_w_after_step1 + 2u);
    for (uint32_t g = 0; g < 4u; g++) {
        CHECK(mock.ib_replay_calls[g] == 3u);
        CHECK(mock.last_gqa_splits[g] == 4u);
        CHECK(mock.last_gqa_gx[g] == 8u * 4u * 32u);
        CHECK(mock.lm_head_n_head[g] == 3u);
        CHECK(mock.last_am_gx[g] == 3u * 512u);
    }
    /* Exercise IB record + score-patch hit (has_score=1: max_score_blocks 16 -> 20, n_score_tiles 1 -> 2). */
    T4StepPlan score_plan = plan;
    score_plan.max_score_blocks = 16u;
    score_plan.n_score_tiles = 1u;
    score_plan.score_tiles[0] = (T4ScoreTileDesc){0u, 8u, (uint32_t)s0, 16u};
    CHECK(t4_engine_exec_step(&eng, &rt, &score_plan, head_toks, NULL) == 0);
    CHECK(eng.stat_ib_misses == 2u && eng.stat_ib_hits == 2u);
    score_plan.max_score_blocks = 20u;
    score_plan.n_score_tiles = 2u;
    score_plan.score_tiles[0] = (T4ScoreTileDesc){0u, 4u, (uint32_t)s0, 20u};
    score_plan.score_tiles[1] = (T4ScoreTileDesc){4u, 4u, (uint32_t)s0, 20u};
    CHECK(t4_engine_exec_step(&eng, &rt, &score_plan, head_toks, NULL) == 0);
    CHECK(eng.stat_ib_misses == 2u && eng.stat_ib_hits == 3u);
    for (uint32_t g = 0; g < 4u; g++) {
        CHECK(mock.ib_replay_calls[g] == 5u);
        CHECK(mock.last_score_max_blocks[g] == 20u);
        CHECK(mock.last_score_gx[g] == 2u * 20u * 256u);
    }
    /* Verify large fixed-M_pad steps (M_pad=128 and M_pad=256) record and replay cleanly in IB cache. */
    {
        T4StepPlan big_plan = plan;
        big_plan.m_valid = 128u;
        big_plan.m_pad = 128u;
        for (uint32_t r = 0; r < 128u; r++) {
            big_plan.tok_ids[r] = 100u + r;
            big_plan.row_meta[r] = plan.row_meta[0];
        }
        CHECK(t4_engine_exec_step(&eng, &rt, &big_plan, head_toks, NULL) == 0);
        CHECK(eng.stat_ib_misses == 3u && eng.stat_ib_hits == 3u);
        CHECK(t4_engine_exec_step(&eng, &rt, &big_plan, head_toks, NULL) == 0);
        CHECK(eng.stat_ib_misses == 3u && eng.stat_ib_hits == 4u);

        big_plan.m_valid = 256u;
        big_plan.m_pad = 256u;
        for (uint32_t r = 128u; r < 256u; r++) {
            big_plan.tok_ids[r] = 100u + r;
            big_plan.row_meta[r] = plan.row_meta[0];
        }
        CHECK(t4_engine_exec_step(&eng, &rt, &big_plan, head_toks, NULL) == 0);
        CHECK(eng.stat_ib_misses == 4u && eng.stat_ib_hits == 4u);
        CHECK(t4_engine_exec_step(&eng, &rt, &big_plan, head_toks, NULL) == 0);
        CHECK(eng.stat_ib_misses == 4u && eng.stat_ib_hits == 5u);
        for (uint32_t g = 0; g < 4u; g++)
            CHECK(mock.ib_replay_calls[g] == 9u);
    }
#ifdef MM_TP_EXPERTS
    /* Verify IB cache separates (M_pad=8, m_valid=8 -> moe_mode=1) from (M_pad=8, m_valid=4 -> moe_mode=0)
     * and (M_pad=16, m_valid=16 -> moe_mode=0) so k_moe_group8 never sees padded seq_slot=-1 rows! */
    {
        uint32_t g16_before = mock.moe_group16_seen[0];
        uint32_t g8_before = mock.moe_group8_seen[0];
        uint64_t misses_before = eng.stat_ib_misses;
        uint64_t hits_before = eng.stat_ib_hits;
        T4StepPlan partial8 = plan;
        partial8.m_valid = 4u;
        partial8.m_pad = 8u;
        for (uint32_t r = 4u; r < 8u; r++)
            partial8.row_meta[r].seq_slot = T4_INVALID_SLOT;
        CHECK(t4_engine_exec_step(&eng, &rt, &partial8, head_toks, NULL) == 0);
        CHECK(eng.stat_ib_misses == misses_before + 1u); /* distinct moe_mode=0 IB slot! */
        CHECK(mock.moe_group16_seen[0] == g16_before + 57u);
        CHECK(mock.moe_group8_seen[0] == g8_before);

        T4StepPlan full16 = plan;
        full16.m_valid = 16u;
        full16.m_pad = 16u;
        for (uint32_t r = 8u; r < 16u; r++) {
            full16.tok_ids[r] = 200u + r;
            full16.row_meta[r] = plan.row_meta[0];
        }
        CHECK(t4_engine_exec_step(&eng, &rt, &full16, head_toks, NULL) == 0);
        CHECK(eng.stat_ib_misses == misses_before + 2u); /* distinct M_pad=16 IB slot! */
        CHECK(mock.moe_group16_seen[0] == g16_before + 114u);
        CHECK(mock.moe_group8_seen[0] == g8_before);
        /* Re-running m_valid=8, M_pad=8 MUST hit the cached moe_mode=1 IB slot! */
        CHECK(t4_engine_exec_step(&eng, &rt, &plan, head_toks, NULL) == 0);
        CHECK(eng.stat_ib_hits == hits_before + 1u);
        CHECK(mock.moe_group8_seen[0] == g8_before + 57u);
    }
#endif

#if MM_DSPARK
    /* Re-admit 3 more decodes to verify batched draft at C=1, C=2, C=3, C=4 (all 71 pkts + 1 sync!)
     * and monotonic global Markov Lamport slot rotation! */
    s1 = t4_admit_preloaded_decode(&rt, tok_a, 127u, 32u, 8u, 7002u);
    s2 = t4_admit_preloaded_decode(&rt, tok_a, 2300u, 32u, 8u, 7003u);
    s3 = t4_admit_preloaded_decode(&rt, tok_a, 512u, 32u, 8u, 7004u);
    CHECK(s1 >= 0 && s2 >= 0 && s3 >= 0);
    uint32_t dslots[4] = {(uint32_t)s0, (uint32_t)s1, (uint32_t)s2, (uint32_t)s3};

    /* Verify steady-state single-launch packet count (71 pkts/GPU, 1 sync_all) at C=1, C=2, C=4! */
    uint32_t test_cs[3] = {1u, 2u, 4u};
    for (uint32_t ci = 0; ci < 3u; ci++) {
        uint32_t nc = test_cs[ci];
        for (uint32_t i = 0; i < nc; i++) {
            T4SeqState *sq = &rt.seqs[dslots[i]];
            sq->draft_projected_end = (sq->seq_len >= 5u) ? (sq->seq_len - 5u) : 0u;
        }
        uint32_t pkts_before = mock.per_gpu[0];
        uint32_t syncs_before = mock.sync_calls;
        uint32_t mk_before = mock.mk_seen[0];
        CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, nc) == 0);
        /* 17 (Phase 0 batched) + 68 (Phase 1, M_draft<32 unfused AR+norm + 5 split-KV merges) + 1 (Phase 2 batched) = 86 pkts, 1 sync_all! */
        CHECK(mock.per_gpu[0] - pkts_before == 86u);
        CHECK(mock.sync_calls - syncs_before == 1u);
        CHECK(mock.mk_seen[0] - mk_before == 1u);
        CHECK(mock.mk_n_seqs[0][mk_before] == nc);
    }

    /* Run 2 more rounds at C=3 (M_draft=21 < 32 uses unfused 24-WG/row AR) to verify
     * monotonic slots, draft IB cache hit, and in-place Markov anchor patching on hit! */
    CHECK(eng.stat_ds_ib_misses == 3u && eng.stat_ds_ib_hits == 0u);
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == 0);
    CHECK(eng.stat_ds_ib_misses == 4u && eng.stat_ds_ib_hits == 0u);
    uint32_t orig_s0_anchor = rt.seqs[s0].pending_anchor;
    rt.seqs[s0].pending_anchor = 7777u;
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == 0);
    CHECK(eng.stat_ds_ib_misses == 4u && eng.stat_ds_ib_hits == 1u);
    rt.seqs[s0].pending_anchor = orig_s0_anchor;
    for (uint32_t g = 0; g < 4u; g++) {
#ifdef MM_TP_EXPERTS
        CHECK(mock.ar_unfused_seen[g] == 960u + 50u); /* 8 small-M target steps x 120 + 5 draft rounds x 10 */
#else
        CHECK(mock.ar_unfused_seen[g] == 600u + 50u); /* 5 small-M target steps x 120 + 5 draft rounds x 10 */
#endif
        CHECK(mock.ds_agent_seen[g] > 0u);            /* draft RoPE/Attn use AGENT fence */
        CHECK(mock.ds_fc_ind_seen[g] == 3u);          /* 3 rounds had unprojected ctx rows */
        CHECK(mock.mk_seen[g] == 5u);
        CHECK(mock.mk_base_last_tok[g][3] == orig_s0_anchor);
        CHECK(mock.mk_base_last_tok[g][4] == 7777u);  /* patched in-place on draft IB hit! */
        CHECK(mock.mk_last_tokens[g][4][0] == 7777u);
        for (uint32_t i = 0; i < 5u; i++) {
            CHECK(mock.mk_cur_slots[g][i] == (i % 3u));
            CHECK(mock.mk_clr_slots[g][i] == ((i + 2u) % 3u));
            CHECK(mock.mk_conf_b_ptrs[g][i] == eng.ds_conf_b_f32[g]);
            for (uint32_t h = g + 1u; h < 4u; h++) {
                CHECK(mock.mk_tok_ptrs[g][i] != mock.mk_tok_ptrs[h][i]);
                CHECK(mock.mk_conf_ptrs[g][i] != mock.mk_conf_ptrs[h][i]);
            }
        }
    }
    CHECK(rt.markov_call_idx == 5u);

    /* Verify C=5..8 fit in ONE batched Markov launch (MM_T4_MK_MAX_SEQS=8) with 0 Phase-0 syncs */
    int s4 = t4_admit_preloaded_decode(&rt, tok_a, 256u, 32u, 8u, 7005u);
    CHECK(s4 >= 0);
    uint32_t dslots5[5] = {(uint32_t)s0, (uint32_t)s1, (uint32_t)s2, (uint32_t)s3, (uint32_t)s4};
    for (uint32_t i = 0; i < 5u; i++) {
        T4SeqState *sq = &rt.seqs[dslots5[i]];
        sq->draft_projected_end = (sq->seq_len >= 4u) ? (sq->seq_len - 4u) : 0u;
    }
    {
        uint32_t pkts_b = mock.per_gpu[0];
        uint32_t syncs_b = mock.sync_calls;
        uint32_t mk_b = mock.mk_seen[0];
        CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots5, 5u) == 0);
        CHECK(mock.per_gpu[0] - pkts_b == 81u); /* 17 + 63 (fused AR M_draft=35 + 5 split-KV merges) + 1 Markov launch */
        CHECK(mock.sync_calls - syncs_b == 1u);
        CHECK(mock.mk_seen[0] - mk_b == 1u);
        CHECK(mock.mk_n_seqs[0][mk_b] == 5u);
    }

    /* Exercise C=6..8 (single 8-seq Markov launch, including IB cache hit patching all 8 anchors). */
    uint32_t slots[8];
    for (uint32_t i = 0; i < 5u; ++i)
        slots[i] = dslots5[i];
    for (uint32_t n = 6u; n <= 8u; ++n) {
        int added = t4_admit_preloaded_decode(&rt, tok_a, 32u * n, 32u, 8u, 7000u + n);
        CHECK(added >= 0);
        slots[n - 1u] = (uint32_t)added;
        for (uint32_t i = 0; i < n; ++i) {
            T4SeqState *seq = &rt.seqs[slots[i]];
            seq->draft_projected_end = seq->seq_len - 4u;
        }
        uint32_t start = mock.mk_seen[0];
        uint32_t syncs = mock.sync_calls;
        CHECK(t4_engine_exec_batched_draft(&eng, &rt, slots, n) == 0);
        CHECK(mock.sync_calls == syncs + 1u);
        for (uint32_t g = 0; g < 4u; ++g) {
            CHECK(mock.mk_seen[g] == start + 1u);
            CHECK(mock.mk_n_seqs[g][start] == n);
            CHECK(mock.mk_cur_slots[g][start] == start % 3u);
            CHECK(mock.mk_clr_slots[g][start] == (start + 2u) % 3u);
        }
        if (n == 8u) {
            /* Repeat C=8 immediately to verify draft IB cache hit patches all 8 anchors in place */
            uint32_t hits_b = eng.stat_ds_ib_hits;
            uint32_t mk_hit = mock.mk_seen[0];
            for (uint32_t i = 0; i < 8u; ++i) {
                rt.seqs[slots[i]].pending_anchor = 8800u + i;
                rt.seqs[slots[i]].draft_projected_end = rt.seqs[slots[i]].seq_len;
            }
            CHECK(t4_engine_exec_batched_draft(&eng, &rt, slots, 8u) == 0);
            CHECK(eng.stat_ds_ib_hits == hits_b + 1u);
            for (uint32_t g = 0; g < 4u; ++g) {
                CHECK(mock.mk_seen[g] == mk_hit + 1u);
                CHECK(mock.mk_base_last_tok[g][mk_hit] == 8800u);
                for (uint32_t b = 0; b < 8u; ++b)
                    CHECK(mock.mk_last_tokens[g][mk_hit][b] == 8800u + b);
            }
        }
    }

    /* Verify draft fail-closed on rank-2 AR timeout (-22), rank-3 Markov timeout (-23),
     * and cross-rank draft token disagreement (-24). */
    mock.inject_ar_timeout_rank = 2;
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == -22);
    mock.inject_ar_timeout_rank = -1;
    mock.inject_mk_timeout_rank = 3;
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == -23);
    mock.inject_mk_timeout_rank = -1;
    mock.inject_mk_mismatch_rank = 1;
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == -24);
    mock.inject_mk_mismatch_rank = -1;
    /* Clean draft round after timeout/mismatch zeros prior timeout records and succeeds */
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == 0);

    /* Reject out-of-range anchor token (-26) and out-of-range input token (-27) fail-closed */
    uint32_t saved_anchor = rt.seqs[s0].pending_anchor;
    rt.seqs[s0].pending_anchor = 0xFFFFFFFFu;
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == -26);
    rt.seqs[s0].pending_anchor = 200064u;
    CHECK(t4_engine_exec_batched_draft(&eng, &rt, dslots, 3u) == -26);
    rt.seqs[s0].pending_anchor = saved_anchor;

    T4StepPlan bad_plan = plan;
    bad_plan.m_valid = 1u;
    bad_plan.m_pad = 16u;
    bad_plan.tok_ids[0] = 0xFFFFFFFFu;
    CHECK(t4_engine_exec_step(&eng, &rt, &bad_plan, head_toks, NULL) == -27);
    bad_plan.tok_ids[0] = 200064u;
    CHECK(t4_engine_exec_step(&eng, &rt, &bad_plan, head_toks, NULL) == -27);
#endif

    /* Negative descriptor validation tests: undersized kernargs, wrong LDS, bad alignment/bounds/grid/header */
    {
        uint64_t ar_desc = ecfg.kcode_va[0][T4K_LAMPORT_AR];
        uint64_t gqa_desc = ecfg.kcode_va[0][T4K_GQA_HEADS];
        uint64_t ka_base = eng.karg_base[0];
        uint64_t ka_lim = eng.karg_limit[0];
        CHECK(t4_validate_packet_desc(ar_desc, ka_base, 176u, ka_base, ka_lim, 256u, 256u, 32u) == 0);
        CHECK(t4_validate_packet_desc(ar_desc, ka_base, 128u, ka_base, ka_lim, 256u, 256u, 32u) == -32);
        CHECK(t4_validate_packet_desc(ar_desc, ka_base, 176u, ka_base, ka_lim, 256u, 256u, 0u) == -34);
        CHECK(t4_validate_packet_desc(gqa_desc, ka_base, 96u, ka_base, ka_lim, 32u, 32u, 0u) == -34);
        CHECK(t4_validate_packet_desc(ar_desc, ka_base + 8u, 176u, ka_base, ka_lim, 256u, 256u, 32u) == -31);
        CHECK(t4_validate_packet_desc(ar_desc, ka_lim - 64u, 176u, ka_base, ka_lim, 256u, 256u, 32u) == -33);
        CHECK(t4_validate_packet_desc(ar_desc, ka_base, 176u, ka_base, ka_lim, 256u, 48u, 32u) == -35);
        CHECK(t4_validate_packet_desc(ar_desc, ka_base, 176u, ka_base, ka_lim, 300u, 256u, 32u) == -36);
        uint8_t bad_desc[64] __attribute__((aligned(64)));
        memset(bad_desc, 0, sizeof(bad_desc));
        CHECK(t4_validate_packet_desc((uint64_t)(uintptr_t)bad_desc, ka_base, 176u, ka_base, ka_lim, 256u, 256u, 32u) == -30);

        /* Negative expert layout tag check: corrupted tag in GU or DN must fail closed with -12 */
        uint8_t *bad_blob = NULL;
        CHECK(posix_memalign((void **)&bad_blob, 4096, (size_t)g_t4_kcode_bytes) == 0);
        memcpy(bad_blob, g_t4_kcode_blob, (size_t)g_t4_kcode_bytes);
        bad_blob[(size_t)T4K_MOE_W4A16_GU * T4_KSLOT_BYTES + 64u] ^= 0xFFu;
        T4EngineConfig bad_cfg = ecfg;
        bad_cfg.kcode_va[0][T4K_MOE_W4A16_GU] = (uint64_t)(uintptr_t)(bad_blob + (size_t)T4K_MOE_W4A16_GU * T4_KSLOT_BYTES);
        T4Engine bad_eng;
        CHECK(t4_engine_init(&bad_eng, &bad_cfg, &ops) == -12);
        memcpy(bad_blob, g_t4_kcode_blob, (size_t)g_t4_kcode_bytes);
        bad_blob[(size_t)T4K_MOE_W4A16_DN * T4_KSLOT_BYTES + 64u] ^= 0xFFu;
        bad_cfg = ecfg;
        bad_cfg.kcode_va[0][T4K_MOE_W4A16_DN] = (uint64_t)(uintptr_t)(bad_blob + (size_t)T4K_MOE_W4A16_DN * T4_KSLOT_BYTES);
        CHECK(t4_engine_init(&bad_eng, &bad_cfg, &ops) == -12);
        free(bad_blob);
    }

    /* Explicit shape-transition stale-data check across 8 -> 1 -> 8 -> 4 (and back):
     *   - Verify (M_pad = 64 -> 8 -> 64 -> 32 -> 64 -> 8 -> 32) on 60-layer engine
     *   - Draft (n_seqs = 8 -> 1 -> 8 -> 4 -> 8 -> 1 -> 4, 10 calls/step where 10 % 3 == 1!)
     *   - Non-multiple-of-3 verify engine (n_layers = 1, 2 calls/step) with IB cache on 8 -> 1 -> 8 -> 4
     * All run while ar_inbox/ds_ar_inbox remain mprotect(PROT_READ) (zero hot-path CPU fills!). */
    {
        uint32_t seq_m[7] = {64u, 8u, 64u, 32u, 64u, 8u, 32u};
        uint32_t ar_start = mock.ar_all_seen[0];
        for (uint32_t si = 0u; si < 7u; si++) {
            T4StepPlan sp = plan;
            sp.m_valid = seq_m[si];
            sp.m_pad = seq_m[si];
            for (uint32_t r = 0u; r < seq_m[si]; r++) {
                sp.tok_ids[r] = 300u + r;
                sp.row_meta[r] = plan.row_meta[0];
            }
            CHECK(t4_engine_exec_step(&eng, &rt, &sp, head_toks, NULL) == 0);
        }
        uint32_t ar_end = mock.ar_all_seen[0];
        CHECK(ar_end - ar_start == 7u * 120u);
        verify_lamport_wire_seq(&mock, eng.ar_inbox, eng.ar_inbox_bytes, ar_start, ar_end, ecfg.hidden);
        /* Confirm disjoint shape base VAs for 8, 32, 64 */
        uint64_t va64 = mock.ar_all_inbox[0][ar_start + 0u * 120u][0];
        uint64_t va8  = mock.ar_all_inbox[0][ar_start + 1u * 120u][0];
        uint64_t va32 = mock.ar_all_inbox[0][ar_start + 3u * 120u][0];
        CHECK(va64 == eng.ar_inbox[0] + eng.ar_shape_off[4]);
        CHECK(va8  == eng.ar_inbox[0] + eng.ar_shape_off[0]);
        CHECK(va32 == eng.ar_inbox[0] + eng.ar_shape_off[2]);
        CHECK(va8 < va32 && va32 < va64);
    }
#if MM_DSPARK
    {
        uint32_t seq_c[7] = {8u, 1u, 8u, 4u, 8u, 1u, 4u};
        uint32_t ds_start = mock.ar_all_seen[0];
        uint64_t ds_hits_before = eng.stat_ds_ib_hits;
        uint32_t c8_before = eng.ds_ar_call_idx[7];
        uint32_t c1_before = eng.ds_ar_call_idx[0];
        uint32_t c4_before = eng.ds_ar_call_idx[3];
        for (uint32_t si = 0u; si < 7u; si++) {
            uint32_t nc = seq_c[si];
            for (uint32_t i = 0u; i < nc; i++)
                rt.seqs[slots[i]].draft_projected_end = rt.seqs[slots[i]].seq_len;
            CHECK(t4_engine_exec_batched_draft(&eng, &rt, slots, nc) == 0);
        }
        uint32_t ds_end = mock.ar_all_seen[0];
        CHECK(ds_end - ds_start == 7u * 10u);
        CHECK(eng.stat_ds_ib_hits >= ds_hits_before + 4u); /* 8, 1, 4 all hit cached draft IBs! */
        CHECK(eng.ds_ar_call_idx[7] == c8_before + 30u);
        CHECK(eng.ds_ar_call_idx[0] == c1_before + 20u);
        CHECK(eng.ds_ar_call_idx[3] == c4_before + 20u);
        /* Verify 4-rank Lamport wire state machine on 8 -> 1 -> 8 -> 4 with 10 % 3 == 1 phase shift! */
        verify_lamport_wire_seq(&mock, eng.ds_ar_inbox, eng.ds_ar_inbox_bytes,
                                ds_start, ds_end, ecfg.hidden);
    }
#endif
    /* Non-multiple-of-3 layer count (n_layers = 1 => 2 ARs/step, phase shifts mod 3 every step)
     * with IB cache enabled across 8 -> 1 -> 8 -> 4 -> 8 -> 1 -> 8! */
    {
        T4EngineConfig cfg1 = ecfg;
        cfg1.n_layers = 1u;
        cfg1.n_dense_layers = 1u;
        cfg1.enable_dspark = 0u;
        cfg1.max_rows = 64u;
        T4Engine eng1;
        CHECK(t4_engine_init(&eng1, &cfg1, &ops) == 0);
        for (uint32_t g = 0u; g < 4u; g++)
            CHECK(mprotect((void *)(uintptr_t)eng1.ar_inbox[g], (size_t)eng1.ar_inbox_bytes, PROT_READ) == 0);
        T4Engine *saved_eng = mock.eng_ptr;
        mock.eng_ptr = &eng1;
        uint32_t seq1[7] = {64u, 8u, 64u, 32u, 64u, 8u, 64u};
        uint32_t s1_start = mock.ar_all_seen[0];
        for (uint32_t si = 0u; si < 7u; si++) {
            T4StepPlan sp = plan;
            sp.m_valid = seq1[si];
            sp.m_pad = seq1[si];
            for (uint32_t r = 0u; r < seq1[si]; r++) {
                sp.tok_ids[r] = 400u + r;
                sp.row_meta[r] = plan.row_meta[0];
            }
            CHECK(t4_engine_exec_step(&eng1, &rt, &sp, head_toks, NULL) == 0);
        }
        uint32_t s1_end = mock.ar_all_seen[0];
        CHECK(s1_end - s1_start == 7u * 2u);
        CHECK(eng1.ar_call_idx[4] == 8u); /* 64 ran 4 times x 2 ARs */
        CHECK(eng1.ar_call_idx[0] == 4u); /*  8 ran 2 times x 2 ARs */
        CHECK(eng1.ar_call_idx[2] == 2u); /* 32 ran 1 time  x 2 ARs */
        CHECK(eng1.stat_ib_misses == 3u && eng1.stat_ib_hits == 4u);
        verify_lamport_wire_seq(&mock, eng1.ar_inbox, eng1.ar_inbox_bytes,
                                s1_start, s1_end, cfg1.hidden);
        for (uint32_t g = 0u; g < 4u; g++)
            CHECK(mprotect((void *)(uintptr_t)eng1.ar_inbox[g], (size_t)eng1.ar_inbox_bytes,
                           PROT_READ | PROT_WRITE) == 0);
        mock.eng_ptr = saved_eng;
    }

    /* 16-sequence and 32-sequence scaling validation (max_reqs=32, max_rows=1024,
     * bucket-64 Lamport rings above 256 = 29 shapes / 2.81 GiB, draft 224 rows = 32 shapes / 1.02 GiB):
     * verifies M_pad=640 (16x8 + 512 prefill), M_pad=256 (32x8), M_pad=1024 (32x8 + 768 prefill),
     * 32->16->1->32->8->16 join/leave transitions, and 16/32-seq batched draft (4 and 8 Markov launches)
     * with ds_ib_cache replay under mprotect(PROT_READ)! */
    {
        T4Config rcfg32 = {49152u, 32u, 1200u, 1024u, 512u, 64u, 200020u, 0u};
        size_t arena32_sz = t4_runtime_arena_bytes(&rcfg32);
        void *arena32 = calloc(1, arena32_sz);
        CHECK(arena32 != NULL);
        T4Runtime rt32;
        CHECK(t4_runtime_init(&rt32, &rcfg32, arena32, arena32_sz) == 0);

        T4EngineConfig cfg32 = ecfg;
        cfg32.n_layers = 2u;       /* 1 dense + 1 MoE, 4 ARs/step (4 % 3 == 1 phase shift!) */
        cfg32.n_dense_layers = 1u;
        cfg32.max_rows = 1024u;
        cfg32.max_reqs = 32u;
        cfg32.max_pages_req = 1200u;
        cfg32.kv_pool_pages = 49152u;
        cfg32.n_draft_leases = 64u;
        T4Engine eng32;
        CHECK(t4_engine_init(&eng32, &cfg32, &ops) == 0);
        CHECK(eng32.ar_n_shapes == 29u); /* 8, 16..256 (step 16), 320..1024 (step 64) */
        CHECK(eng32.ar_inbox_bytes == 3ull * 4ull * 10248ull * ecfg.hidden * 4u); /* exact 2.81 GiB */
#if MM_DSPARK
        CHECK(eng32.ds_ar_n_shapes == 32u); /* n_seqs = 1..32 -> M_draft = 7..224 */
        CHECK(eng32.ds_ar_inbox_bytes == 3ull * 4ull * 3696ull * ecfg.hidden * 4u); /* exact 1.02 GiB */
#endif
        for (uint32_t g = 0u; g < 4u; g++) {
            CHECK(mprotect((void *)(uintptr_t)eng32.ar_inbox[g], (size_t)eng32.ar_inbox_bytes, PROT_READ) == 0);
#if MM_DSPARK
            CHECK(mprotect((void *)(uintptr_t)eng32.ds_ar_inbox[g], (size_t)eng32.ds_ar_inbox_bytes, PROT_READ) == 0);
#endif
        }
        T4Engine *saved_eng = mock.eng_ptr;
        mock.eng_ptr = &eng32;

        uint32_t slots32[32];
        for (uint32_t i = 0u; i < 32u; i++) {
            uint32_t pos = 31u + (i * 73u);
            int sl = t4_admit_preloaded_decode(&rt32, tok_a, pos, 32u, 8u, 9000u + i);
            CHECK(sl >= 0);
            slots32[i] = (uint32_t)sl;
        }
        /* Verify shapes across join/leave: 256 (C=32), 640 (C=16+512pf), 8 (C=1), 1024 (C=32+768pf), 128 (C=16), 256 (C=32) */
        uint32_t seq32_m[6] = {256u, 640u, 8u, 1024u, 128u, 256u};
        uint32_t ar32_start = mock.ar_all_seen[0];
        for (uint32_t si = 0u; si < 6u; si++) {
            T4StepPlan sp;
            memset(&sp, 0, sizeof(sp));
            sp.m_valid = seq32_m[si];
            sp.m_pad = seq32_m[si];
            sp.grid_splits = 2u;
            sp.n_head = (seq32_m[si] <= 256u) ? seq32_m[si] : 256u;
            for (uint32_t r = 0u; r < sp.m_valid; r++) {
                sp.tok_ids[r] = 100u + (r % 1000u);
                sp.row_meta[r].pos = 31u + (r % 32u);
                sp.row_meta[r].seq_slot = slots32[r % 32u];
                sp.row_meta[r].score_blocks = 0u;
                sp.row_meta[r].n_splits = 2u;
            }
            for (uint32_t h = 0u; h < sp.n_head; h++) {
                sp.head_gather[h].batch_row = h;
                sp.head_gather[h].seq_slot = slots32[h % 32u];
                sp.head_gather[h].verify_idx = h & 7u;
                sp.head_gather[h].is_decode = 1u;
            }
            CHECK(t4_engine_exec_step(&eng32, &rt32, &sp, head_toks, NULL) == 0);
        }
        uint32_t ar32_end = mock.ar_all_seen[0];
        CHECK(ar32_end - ar32_start == 6u * 4u);
        CHECK(eng32.stat_ib_misses == 5u && eng32.stat_ib_hits == 1u);
        verify_lamport_wire_seq(&mock, eng32.ar_inbox, eng32.ar_inbox_bytes,
                                ar32_start, ar32_end, cfg32.hidden);
        /* Confirm disjoint shape base VAs for 8, 128, 256, 640, 1024 */
        CHECK(mock.ar_all_inbox[0][ar32_start + 0u * 4u][0] == eng32.ar_inbox[0] + eng32.ar_shape_off[16]); /* 256 */
        CHECK(mock.ar_all_inbox[0][ar32_start + 1u * 4u][0] == eng32.ar_inbox[0] + eng32.ar_shape_off[22]); /* 640 */
        CHECK(mock.ar_all_inbox[0][ar32_start + 2u * 4u][0] == eng32.ar_inbox[0] + eng32.ar_shape_off[0]);  /* 8 */
        CHECK(mock.ar_all_inbox[0][ar32_start + 3u * 4u][0] == eng32.ar_inbox[0] + eng32.ar_shape_off[28]); /* 1024 */
        CHECK(mock.ar_all_inbox[0][ar32_start + 4u * 4u][0] == eng32.ar_inbox[0] + eng32.ar_shape_off[8]);  /* 128 */

#if MM_DSPARK
        /* Batched draft across 32 -> 16 -> 9 -> 1 -> 32 -> 16 (4, 2, 2 [8+1], 1, 4, 2 Markov launches) */
        uint32_t dseq32[6] = {32u, 16u, 9u, 1u, 32u, 16u};
        uint32_t ds32_start = mock.ar_all_seen[0];
        for (uint32_t si = 0u; si < 6u; si++) {
            uint32_t nc = dseq32[si];
            for (uint32_t i = 0u; i < nc; i++)
                rt32.seqs[slots32[i]].draft_projected_end = rt32.seqs[slots32[i]].seq_len;
            uint32_t mk_b = mock.mk_seen[0];
            rt32.seqs[slots32[0]].pending_anchor = 12000u + si;
            if (nc >= 9u)
                rt32.seqs[slots32[8]].pending_anchor = 13000u + si;
            CHECK(t4_engine_exec_batched_draft(&eng32, &rt32, slots32, nc) == 0);
            uint32_t expect_mk = (nc + MM_T4_MK_MAX_SEQS - 1u) / MM_T4_MK_MAX_SEQS;
            CHECK(mock.mk_seen[0] - mk_b == expect_mk);
            CHECK(mock.mk_base_last_tok[0][mk_b] == 12000u + si);
            if (nc == 9u) {
                CHECK(mock.mk_n_seqs[0][mk_b] == 8u);
                CHECK(mock.mk_n_seqs[0][mk_b + 1u] == 1u);
                CHECK(mock.mk_last_tokens[0][mk_b + 1u][0] == 13000u + si);
            }
            for (uint32_t m = 1u; m < expect_mk; m++) {
                uint32_t stride = MM_T4_MK_MAX_SEQS * T4_DRAFT_K * sizeof(uint32_t);
                CHECK(mock.mk_tok_ptrs[0][mk_b + m] == mock.mk_tok_ptrs[0][mk_b + m - 1u] + stride);
                CHECK(mock.mk_conf_ptrs[0][mk_b + m] == mock.mk_conf_ptrs[0][mk_b + m - 1u] + stride);
            }
        }
        uint32_t ds32_end = mock.ar_all_seen[0];
        CHECK(ds32_end - ds32_start == 6u * 10u);
        CHECK(eng32.stat_ds_ib_misses == 4u && eng32.stat_ds_ib_hits == 2u);
        verify_lamport_wire_seq(&mock, eng32.ds_ar_inbox, eng32.ds_ar_inbox_bytes,
                                ds32_start, ds32_end, cfg32.hidden);
#endif
        for (uint32_t g = 0u; g < 4u; g++) {
            CHECK(mprotect((void *)(uintptr_t)eng32.ar_inbox[g], (size_t)eng32.ar_inbox_bytes,
                           PROT_READ | PROT_WRITE) == 0);
#if MM_DSPARK
            CHECK(mprotect((void *)(uintptr_t)eng32.ds_ar_inbox[g], (size_t)eng32.ds_ar_inbox_bytes,
                           PROT_READ | PROT_WRITE) == 0);
#endif
        }
        mock.eng_ptr = saved_eng;
        free(arena32);
    }

    for (uint32_t g = 0u; g < 4u; g++) {
        CHECK(mprotect((void *)(uintptr_t)eng.ar_inbox[g], (size_t)eng.ar_inbox_bytes,
                       PROT_READ | PROT_WRITE) == 0);
#if MM_DSPARK
        CHECK(mprotect((void *)(uintptr_t)eng.ds_ar_inbox[g], (size_t)eng.ds_ar_inbox_bytes,
                       PROT_READ | PROT_WRITE) == 0);
#endif
    }

    for (uint32_t i = 0; i < mock.n_allocs; i++)
        free(mock.allocs[i]);
    free(mock.log);
    free(arena);
    printf("PASS: test_t4_engine_replay (60-layer 4-rank TP4, real HSA descriptors, M_pad=48+16, CoW, draft+timeout+negative checks)\n");
    return 0;
}
