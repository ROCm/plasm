// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Bridge between the serving core and the one-launch decode step. See step1_serve_bridge.h.
 */
#include "step1_synth.h"

#include <limits.h>
#include <math.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#if defined(__x86_64__)
#include <immintrin.h>
#endif

static int rot_dbl_cmp(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

int step1_rot_class_from_lite(const uint32_t lite[C1_GROUPS]) {
    double sk[C1_GROUPS], tmp[C1_GROUPS], g[8] = {0};
    for (int i = 0; i < (int)C1_GROUPS; ++i) {
        if (!lite[i]) return -1;
        sk[i] = (double)(int32_t)(lite[i] - lite[0]);
        tmp[i] = sk[i];
    }
    qsort(tmp, C1_GROUPS, sizeof(double), rot_dbl_cmp);
    const double med = 0.5 * (tmp[127] + tmp[128]);
    double gm = 0.0, gn = 0.0;
    for (int i = 0; i < (int)C1_GROUPS; ++i) sk[i] -= med;
    for (int k = 0; k < 8; ++k) {
        double s = 0.0;
        for (int i = 0; i < 16; ++i) s += sk[k * 16 + i] + sk[(k + 8) * 16 + i];
        g[k] = s / 32.0;
        gm += g[k];
    }
    gm /= 8.0;
    for (int k = 0; k < 8; ++k) { g[k] -= gm; gn += g[k] * g[k]; }
    gn = sqrt(gn) + 1e-12;
    int best = 0;
    double bs = -1e30;
    for (int s = 0; s < 8; ++s) {
        double dot = 0.0;
        for (int k = 0; k < 8; ++k) dot += (((k - s) & 7) < 4 ? 1.0 : -1.0) * g[k];
        const double sc = dot / (sqrt(8.0) * gn);
        if (sc > bs) { bs = sc; best = s; }
    }
    return best;
}

static void rot_reset_vote(Step1ServeBridge *b) {
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        b->rot_locked[r] = 0;
        b->rot_votes_left[r] = STEP1_ROT_VOTE_STEPS;
        memset(b->rot_vote_counts[r], 0, sizeof(b->rot_vote_counts[r]));
    }
}

static void rot_reset_probe(Step1ServeBridge *b) {
    b->rot_probe_step = 0;
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        b->rot_locked[r] = 0;
        for (int k = 0; k < 4; ++k) {
            b->rot_probe_best_ticks[r][k] = UINT64_MAX;
            b->rot_probe_samples[r][k] = 0u;
        }
    }
}

int step1_serve_bridge_set_rot(Step1ServeBridge *b, const char *spec, char *err, size_t err_cap) {
    if (!b) return -1;
    if (!spec || !*spec || strcmp(spec, "off") == 0 || strcmp(spec, "0") == 0 || strcmp(spec, "0,0,0,0") == 0) {
        b->rot_mode = STEP1_ROT_OFF;
        for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) { b->rot[r] = 0; b->rot_locked[r] = 1; }
        return 0;
    }
    if (strcmp(spec, "vote") == 0) {
        b->rot_mode = STEP1_ROT_VOTE;
        for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) b->rot[r] = 0;
        rot_reset_vote(b);
        return 0;
    }
    if (strcmp(spec, "probe") == 0) {
        b->rot_mode = STEP1_ROT_PROBE;
        for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) b->rot[r] = 0;
        rot_reset_probe(b);
        return 0;
    }
    if (strlen(spec) == 7 && spec[1] == ',' && spec[3] == ',' && spec[5] == ',' &&
        spec[0] >= '0' && spec[0] <= '3' && spec[2] >= '0' && spec[2] <= '3' &&
        spec[4] >= '0' && spec[4] <= '3' && spec[6] >= '0' && spec[6] <= '3') {
        b->rot_mode = STEP1_ROT_FIXED;
        for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
            b->rot[r] = (int32_t)(spec[2 * r] - '0');
            b->rot_locked[r] = 1;
        }
        return 0;
    }
    if (err && err_cap) snprintf(err, err_cap, "invalid rotation '%s' (want R0,R1,R2,R3 in 0..3, vote, or probe)", spec);
    return -1;
}

void step1_serve_bridge_set_fast_host(Step1ServeBridge *b, int on) {
    if (!b) return;
    b->fast_host = on ? 1 : 0;
    b->const_inputs_valid = 0;
    b->btab_valid = 0;
    b->sparam_synth_valid = 0;
}

int step1_serve_bridge_needs_stamps(const Step1ServeBridge *b) {
    if (!b || !b->initialized) return 0;
    if (b->rot_mode != STEP1_ROT_VOTE && b->rot_mode != STEP1_ROT_PROBE) return 0;
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r)
        if (!b->rot_locked[r]) return 1;
    return 0;
}

int step1_serve_env_enabled(void) {
    const char *v = getenv("DSV41_STEP1");
    return (v && strcmp(v, "1") == 0) ? 1 : 0;
}

void step1_serve_fill_kmeta(uint32_t seq_len, uint32_t n_live, uint32_t step_slot,
                            int32_t kvw_out[STEP1_HO_MAX_ROWS],
                            int32_t kmeta_out[STEP1_HO_MAX_ROWS * 4]) {
    const uint32_t slot_base = step_slot * STEP1_HO_RING_SLOTS;
    for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) {
        const uint32_t pos = seq_len + i;
        const int live = (i < n_live) ? 1 : 0;
        const uint32_t first = (pos + 1u > STEP1_HO_SWA_WINDOW) ? (pos + 1u - STEP1_HO_SWA_WINDOW) : 0u;
        const uint32_t count = live ? (pos + 1u - first) : 0u;
        kvw_out[i] = live ? (int32_t)(slot_base + (pos % STEP1_HO_RING_SLOTS)) : -1;
        kmeta_out[i * 4u + 0u] = (int32_t)first;
        kmeta_out[i * 4u + 1u] = (int32_t)count;
        kmeta_out[i * 4u + 2u] = 0; /* single request: batch_id 0 * table_stride */
        kmeta_out[i * 4u + 3u] = (int32_t)slot_base;
    }
}

static void fill_one_ratio_plans(uint32_t seq_len, uint32_t n_live, uint32_t ratio,
                                 int32_t ibound[STEP1_HO_MAX_ROWS],
                                 int32_t cplan[STEP1_BR_PLAN_CAP * 4],
                                 int32_t wplan[STEP1_BR_PLAN_CAP * 4]) {
    const uint32_t extra = STEP1_HO_MAX_ROWS - 1u; /* 5 speculative draft positions */
    const uint32_t end = seq_len + n_live;
    for (uint32_t k = 0; k < STEP1_BR_PLAN_CAP * 4u; ++k) {
        cplan[k] = -1;
        wplan[k] = -1;
    }
    uint32_t ci = 0, wi = 0;
    for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) {
        const int live = (i < n_live) ? 1 : 0;
        const uint32_t pos = seq_len + i;
        ibound[i] = live ? (int32_t)((pos + 1u) / ratio) : 0;
        if (!live) continue;
        const int32_t win = (ratio - 1u > i) ? (int32_t)(ratio - 1u - i) : 0;
        if (((pos + 1u) % ratio) == 0u && ci < STEP1_BR_PLAN_CAP) {
            cplan[ci * 4u + 0u] = (int32_t)i;
            cplan[ci * 4u + 1u] = 0;
            cplan[ci * 4u + 2u] = (int32_t)pos;
            cplan[ci * 4u + 3u] = win;
            ci++;
        }
        if (pos + ratio + extra >= end && wi < STEP1_BR_PLAN_CAP) {
            wplan[wi * 4u + 0u] = (int32_t)i;
            wplan[wi * 4u + 1u] = 0;
            wplan[wi * 4u + 2u] = (int32_t)pos;
            wplan[wi * 4u + 3u] = win;
            wi++;
        }
    }
}

void step1_serve_fill_plans(uint32_t seq_len, uint32_t n_live,
                            int32_t ibound1[STEP1_HO_MAX_ROWS],
                            int32_t ibound2[STEP1_HO_MAX_ROWS],
                            int32_t cplan1[STEP1_BR_PLAN_CAP * 4],
                            int32_t cplan2[STEP1_BR_PLAN_CAP * 4],
                            int32_t wplan1[STEP1_BR_PLAN_CAP * 4],
                            int32_t wplan2[STEP1_BR_PLAN_CAP * 4]) {
    fill_one_ratio_plans(seq_len, n_live, 1u, ibound1, cplan1, wplan1);
    fill_one_ratio_plans(seq_len, n_live, 2u, ibound2, cplan2, wplan2);
}

void step1_serve_fill_sparam_greedy(uint32_t sp_words[STEP1_BR_SPARAM_F32], uint32_t out_slot) {
    memset(sp_words, 0, sizeof(uint32_t) * STEP1_BR_SPARAM_F32);
    const uint32_t f_one = 0x3F800000u; /* 1.0f */
    /* Greedy fast path requires greedy=1 on all 48 rows; row C1_OUT_SLOT_ROW word 7 selects out_slot. */
    for (uint32_t row = 0; row < C1_T; ++row) {
        sp_words[row * 8u + 0u] = f_one; /* inv_t = 1.0 */
        sp_words[row * 8u + 1u] = f_one; /* top_p = 1.0 */
        sp_words[row * 8u + 3u] = 1u;    /* greedy = 1 */
        sp_words[row * 8u + 4u] = f_one; /* draft inv_t = 1.0 */
        sp_words[row * 8u + 5u] = 0u;    /* hasq = 0 */
    }
    sp_words[C1_OUT_SLOT_ROW * 8u + STEP1_BR_OUT_SLOT_WORD] = out_slot & 1u;
}

int step1_serve_bridge_init(Step1ServeBridge *b, int enabled, int kv4_active,
                            uint32_t max_reqs, uint32_t max_pos, uint32_t num_step_slots,
                            float attn_scale,
                            const Step1BridgeRank ranks[STEP1_BR_RANKS],
                            const Step1BridgeOps *ops, void *ops_ctx) {
    if (!b) return -1;
    memset(b, 0, sizeof(*b));
    b->enabled = enabled ? 1 : 0;
    b->kv4_active = kv4_active ? 1 : 0;
    b->max_reqs = max_reqs;
    b->max_pos = max_pos;
    b->num_step_slots = num_step_slots;
    b->attn_scale = attn_scale;
    b->run_draft = 1;
    b->step_epoch = 2u; /* starts at 2, strictly monotonic */
    b->out_slot = 0u;
    b->cyc_dirty = 1;
    b->cold_clear_done = 0;

    if (!b->enabled) return 0; /* default OFF: no further validation required */
    if (!ranks || !ops || !ops->enqueue_step || !ops->kick_and_sync ||
        !ops->zero_dev || !ops->put_dev || !ops->get_dev)
        return -1;
    if (max_reqs == 0 || max_reqs > STEP1_BR_MAX_SLOTS || max_pos < 16u ||
        num_step_slots == 0 || num_step_slots > STEP1_BR_MAX_RING_SLOTS)
        return -1;

    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        /* All core, timestamp, and draft buffers are required (no silent degradation). */
        if (!ranks[r].recv_va || !ranks[r].cnt_va || !ranks[r].ss_va ||
            !ranks[r].tcom_va || !ranks[r].mbest_va || !ranks[r].cyc_va ||
            !ranks[r].mid8_va || !ranks[r].qr8_va || !ranks[r].ypart_va || !ranks[r].y8_va ||
            !ranks[r].fp_va || !ranks[r].tp_va || !ranks[r].tpep_va ||
            !ranks[r].tids_va || !ranks[r].dids_va || !ranks[r].sparam_va ||
            !ranks[r].snap_va || !ranks[r].kmeta_va || !ranks[r].kvw_va ||
            !ranks[r].ctx_kvw_va || !ranks[r].rpos_va || !ranks[r].ibat_va ||
            !ranks[r].ibound1_va || !ranks[r].ibound2_va ||
            !ranks[r].cplan1_va || !ranks[r].cplan2_va ||
            !ranks[r].wplan1_va || !ranks[r].wplan2_va ||
            !ranks[r].slots_va || !ranks[r].dgeom_va || !ranks[r].btab_va ||
            !ranks[r].ctx_rcos_va || !ranks[r].ctx_rsin_va || !ranks[r].mids_va ||
            !ranks[r].outh)
            return -1;
        /* When single-launch GPU write-through is enabled, both wt_desc_va and device outsl_va
         * (distinct from host outh) are mandatory so all 46 WGs read verdict from local VRAM. */
        if (ops->enqueue_wt_copy) {
            if (!ranks[r].wt_desc_va || !ranks[r].outsl_va ||
                ranks[r].outsl_va == (uint64_t)(uintptr_t)ranks[r].outh)
                return -1;
        }
        if (ops->enqueue_hi_copy) {
            if (!ranks[r].hi_desc_va)
                return -1;
        }
        if (ranks[r].ring_swa.step_slot >= num_step_slots ||
            ranks[r].ring_comp.step_slot != ranks[r].ring_swa.step_slot)
            return -1;
        if (r > 0 && ranks[r].ring_swa.step_slot != ranks[0].ring_swa.step_slot)
            return -1;
        b->rank[r] = ranks[r];
#if STEP1_TP == 8
        if (b->rank[r].bank[0].fp_va == 0u) {
            Step1BankVAs *b0 = &b->rank[r].bank[0];
            b0->cnt_va      = b->rank[r].cnt_va;
            b0->ss_va       = b->rank[r].ss_va;
            b0->tcom_va     = b->rank[r].tcom_va;
            b0->mbest_va    = b->rank[r].mbest_va;
            b0->fp_va       = b->rank[r].fp_va;
            b0->tp_va       = b->rank[r].tp_va;
            b0->tids_va     = b->rank[r].tids_va;
            b0->dids_va     = b->rank[r].dids_va;
            b0->sparam_va   = b->rank[r].sparam_va;
            b0->snap_va     = b->rank[r].snap_va;
            b0->kmeta_va    = b->rank[r].kmeta_va;
            b0->kvw_va      = b->rank[r].kvw_va;
            b0->ctx_kvw_va  = b->rank[r].ctx_kvw_va;
            b0->rpos_va     = b->rank[r].rpos_va;
            b0->ibound1_va  = b->rank[r].ibound1_va;
            b0->ibound2_va  = b->rank[r].ibound2_va;
            b0->cplan1_va   = b->rank[r].cplan1_va;
            b0->cplan2_va   = b->rank[r].cplan2_va;
            b0->wplan1_va   = b->rank[r].wplan1_va;
            b0->wplan2_va   = b->rank[r].wplan2_va;
            b0->ctx_rcos_va = b->rank[r].ctx_rcos_va;
            b0->ctx_rsin_va = b->rank[r].ctx_rsin_va;
            b0->wt_desc_va  = b->rank[r].wt_desc_va;
        }
        if (b->rank[r].has_bank1) {
            const Step1BankVAs *b0 = &b->rank[r].bank[0];
            const Step1BankVAs *b1 = &b->rank[r].bank[1];
            if (!b1->cnt_va || !b1->ss_va || !b1->tcom_va || !b1->mbest_va ||
                !b1->fp_va || !b1->tp_va || !b1->tids_va || !b1->dids_va ||
                !b1->sparam_va || !b1->snap_va || !b1->kmeta_va || !b1->kvw_va ||
                !b1->ctx_kvw_va || !b1->rpos_va || !b1->ibound1_va || !b1->ibound2_va ||
                !b1->cplan1_va || !b1->cplan2_va || !b1->wplan1_va || !b1->wplan2_va ||
                !b1->ctx_rcos_va || !b1->ctx_rsin_va ||
                (ops->enqueue_wt_copy && !b1->wt_desc_va) ||
                b1->cnt_va == b0->cnt_va || b1->fp_va == b0->fp_va || b1->tp_va == b0->tp_va)
                return -1;
        }
#endif
    }
#if STEP1_TP == 8
    for (uint32_t r = 1; r < STEP1_BR_RANKS; ++r) {
        if (b->rank[r].has_bank1 != b->rank[0].has_bank1) return -1;
    }
#endif
    b->ops = *ops;
    b->ops_ctx = ops_ctx;
    b->initialized = 1;
    return 0;
}

#if STEP1_TP == 8
static void invalidate_prepped(Step1ServeBridge *b) {
    if (b && b->prepped.valid) {
        b->prepped.valid = 0;
        b->overlap_aborts++;
    }
}

void step1_serve_bridge_set_overlap_prep(Step1ServeBridge *b, int on) {
    if (!b) return;
    b->overlap_prep = on ? 1 : 0;
    if (!b->overlap_prep) invalidate_prepped(b);
}
#else
#define invalidate_prepped(b) ((void)0)
#endif

void step1_serve_bridge_mark_obj_changed(Step1ServeBridge *b) {
    if (b) {
        b->cyc_dirty = 1;
        invalidate_prepped(b);
    }
}

int step1_serve_bridge_is_resident(const Step1ServeBridge *b, uint32_t slot, uint64_t req_id) {
    if (!b || !b->initialized) return 0;
    for (uint32_t s = 0; s < b->num_step_slots; ++s) {
        if (b->owner[s].valid && b->owner[s].sched_slot == slot && b->owner[s].req_id == req_id)
            return 1;
    }
    return 0;
}

/* Single shared length predicate for both eligibility (can_handle) and step execution.
 * With run_draft=1, draft indexes rpos_d up to (seq_len + 5) + 5 = seq_len + 10 -> need +11 <= max_pos;
 * target-only needs seq_len + 6 <= max_pos. ILW bound is always seq_len + 6 <= STEP1_BR_ILW. */
static int seq_len_in_bounds(const Step1ServeBridge *b, uint32_t seq_len) {
    const uint64_t end = (uint64_t)seq_len + (uint64_t)STEP1_HO_MAX_ROWS;
    const uint64_t rope_end = end + (b->run_draft ? 5ull : 0ull);
    return (rope_end <= (uint64_t)b->max_pos && end <= (uint64_t)STEP1_BR_ILW) ? 1 : 0;
}

int step1_serve_bridge_can_handle(const Step1ServeBridge *b,
                                  uint32_t n_runs, uint32_t verifies, uint32_t rows,
                                  int plain, uint32_t synthetic_al,
                                  uint32_t slot, uint32_t seq_len, uint32_t n_pages) {
    if (!b || !b->enabled || !b->initialized || b->faulted) return 0;
    if (!b->kv4_active) return 0;
    if (plain || (synthetic_al && (synthetic_al < 100 || synthetic_al > 600))) return 0;
    if (n_runs != 1u || verifies != 1u || rows != STEP1_HO_MAX_ROWS) return 0;
    if (slot >= b->max_reqs) return 0;
    if (n_pages == 0 || n_pages > C1_BCOLS) return 0;
    if (!seq_len_in_bounds(b, seq_len)) return 0;
    return 1;
}

void step1_serve_bridge_drop_slot(Step1ServeBridge *b, uint32_t slot) {
    if (!b) return;
    if (b->btab_valid && b->btab_slot == slot) b->btab_valid = 0;
#if STEP1_TP == 8
    if (b->prepped.valid && b->prepped.slot == slot) invalidate_prepped(b);
#endif
    for (uint32_t s = 0; s < STEP1_BR_MAX_RING_SLOTS; ++s) {
        if (b->owner[s].valid && b->owner[s].sched_slot == slot) {
            memset(&b->owner[s], 0, sizeof(b->owner[s]));
        }
    }
}

int step1_serve_bridge_evict(Step1ServeBridge *b, uint32_t slot, uint64_t req_id,
                             uint32_t seq_len, uint32_t dst_prior_slot, uint32_t *prior_slot_out,
                             Step1PagedSwa paged_swa[STEP1_BR_RANKS],
                             Step1PagedComp paged_comp[STEP1_BR_RANKS]) {
    (void)paged_swa;
    if (!b || !b->initialized || b->faulted || slot >= b->max_reqs) return -1;
    if (b->btab_valid && b->btab_slot == slot) b->btab_valid = 0;
#if STEP1_TP == 8
    if (b->prepped.valid && b->prepped.slot == slot) invalidate_prepped(b);
#endif
    const uint32_t step_slot = b->rank[0].ring_swa.step_slot;
    Step1RingOwner *ow = &b->owner[step_slot];

    /* If slot is not the live owner of (slot, req_id, seq_len), do not write paged memory */
    if (!ow->valid || ow->sched_slot != slot || ow->req_id != req_id || ow->seq_len != seq_len) {
        if (ow->valid && ow->sched_slot == slot) memset(ow, 0, sizeof(*ow));
        if (prior_slot_out) *prior_slot_out = (seq_len & 1u) ? dst_prior_slot : STEP1_HO_NO_TAIL;
        return 0;
    }
    if (!paged_comp || !prior_slot_out) return -1;

    /* All committed SWA window rows were already mirrored to paged_swa on every step.
     * Only ensure the active odd ratio-2 compressor tail is present (0 copies when even;
     * 3 x 2 x 2 KB when odd) and drop ring ownership. */
    uint32_t out_p = STEP1_HO_NO_TAIL;
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        uint32_t rp = STEP1_HO_NO_TAIL;
        if (step1_handoff_comp_to_prefill(&b->rank[r].ring_comp, &paged_comp[r], seq_len,
                                          dst_prior_slot, &rp,
                                          b->ops.handoff_copy, b->ops.handoff_ctx) != 0)
            return -1;
        if (r == 0) out_p = rp;
    }
    *prior_slot_out = out_p;
    memset(ow, 0, sizeof(*ow));
    b->handoffs_out++;
    return 0;
}

static int cold_clear_all_ranks(Step1ServeBridge *b, const char **why) {
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        const Step1BridgeRank *rk = &b->rank[r];
        /* Clear BOTH halves of recv (including STOP and kt-lite), tcom, cnt, ss, cyc, outh */
        if (
#if STEP1_TP == 4   /* with 8 ranks recv is shared by now, and was cleared before that */
            b->ops.zero_dev(b->ops_ctx, (int)r, rk->recv_va, C1_RECV_BYTES) != 0 ||
#endif
            b->ops.zero_dev(b->ops_ctx, (int)r, rk->tcom_va, STEP1_BR_TCOM_BYTES) != 0 ||
            b->ops.zero_dev(b->ops_ctx, (int)r, rk->cnt_va, C1_CNT_BYTES) != 0 ||
            b->ops.zero_dev(b->ops_ctx, (int)r, rk->ss_va, STEP1_BR_SS_BYTES) != 0 ||
            b->ops.zero_dev(b->ops_ctx, (int)r, rk->cyc_va, STEP1_BR_CYC_BYTES) != 0) {
            *why = "step1 initial cold clear failed";
            return -1;
        }
#if STEP1_TP == 8
        if (rk->has_bank1) {
            const Step1BankVAs *b1 = &rk->bank[1];
            if (b->ops.zero_dev(b->ops_ctx, (int)r, b1->tcom_va, STEP1_BR_TCOM_BYTES) != 0 ||
                b->ops.zero_dev(b->ops_ctx, (int)r, b1->cnt_va, C1_CNT_BYTES) != 0 ||
                b->ops.zero_dev(b->ops_ctx, (int)r, b1->ss_va, STEP1_BR_SS_BYTES) != 0) {
                *why = "step1 initial cold clear bank1 failed";
                return -1;
            }
        }
#endif
        memset(rk->outh, 0, sizeof(C1Outputs));
    }
    b->cold_clear_done = 1;
    b->cyc_dirty = 0;
    b->const_inputs_valid = 0;
#if STEP1_TP == 8
    b->bank_const_valid[0] = 0;
    b->bank_const_valid[1] = 0;
    b->bank_synth_valid[0] = 0;
    b->bank_synth_valid[1] = 0;
#endif
    b->btab_valid = 0;
    b->sparam_synth_valid = 0;
    invalidate_prepped(b);
    return 0;
}

/* The bridge sets out and verdict of the step's slot to -1 before the launch, and the target writes every word once, with
 * its final value (>= 0 up to the accepted count). So the words prove themselves: no order between them is assumed. */
#if STEP1_TP == 8
int step1_bridge_preview(Step1ServeBridge *b, int32_t tok[6]) {
#else
int step1_bridge_early_look(Step1ServeBridge *b, int32_t tok[6]) {
#endif
    const uint32_t os = b->out_slot & 1u;
    int32_t acc = -1;
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        const volatile C1Outputs *o = b->rank[r].outh;
        const int32_t f = o->verdict[os][0][0], left = o->verdict[os][1][0], row = o->verdict[os][2][0];
        if (f == -1 || left == -1 || row == -1) return 0;
        if (f < 0 || f > 5 || left != 5 - f || row != f || (r && f != acc)) return -1;
        acc = f;
        for (int32_t i = 0; i <= f; ++i) {
            const int32_t t = o->out[os][0][i];
            if (t == -1) return 0;
            if (t < 0 || (uint32_t)t >= b->early_vocab || (r && t != tok[i])) return -1;
            tok[i] = t;
        }
    }
    if (b->early_forced && (uint32_t)acc + 1u != b->early_forced) return -1;
#if STEP1_TP == 8
    return acc + 1;
}

int step1_bridge_early_look(Step1ServeBridge *b, int32_t tok[6]) {
    const int n = step1_bridge_preview(b, tok);
    if (n <= 0) return n;
#else
    const int n = acc + 1;
#endif
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {   /* a poll that ran out of time inside the target: not a result */
        int32_t stop = -1;
        if (b->ops.get_dev(b->ops_ctx, (int)r, &stop, b->rank[r].recv_va + C1_STOP_OFF, sizeof stop) != 0 || stop != 0) return -1;
    }
    return n;
}

static uint64_t early_ns(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t)t.tv_sec * 1000000000ull + (uint64_t)t.tv_nsec;
}

void step1_bridge_early_wait(Step1ServeBridge *b, uint64_t limit_ns) {
    if (!b || !b->early_tokens || !b->early_armed) return;
    b->early_armed = 0;
    const uint64_t t0 = early_ns();
    int32_t tok[6];
    int n;
    while (!(n = step1_bridge_early_look(b, tok)) && early_ns() - t0 < limit_ns) {
#if defined(__x86_64__)
        for (int i = 0; i < 16; ++i) _mm_pause();
#endif
    }
    if (n <= 0) { b->early_missed++; return; }   /* the normal path reports what is wrong */
    memcpy(b->early_tok, tok, (size_t)n * sizeof tok[0]);
    b->early_n = (uint32_t)n;
    b->early_steps++;
    b->early_tokens(b->early_ctx, b->early_tok, (uint32_t)n);
}

#if STEP1_TP == 8
/* Host Step A: while draft executes on cur_bank, prepare the next step's seq_len-dependent inputs
 * into inactive bank (cur_bank ^ 1) and inactive outh slot (out_slot ^ 1). Never enqueues or kicks. */
void step1_bridge_prep_early(Step1ServeBridge *b) {
    if (!b || !b->overlap_prep || !b->initialized || b->faulted) return;
    if (!b->in_flight.valid || !b->rank[0].has_bank1) return;
    if (b->early_n < 1u || b->early_n > STEP1_HO_MAX_ROWS) return;
    if (b->cyc_dirty || ((b->steps_run + 1u) % 4096u) == 0u) return;

    const uint32_t seq_next = b->in_flight.seq_len + b->early_n;
    if (!seq_len_in_bounds(b, seq_next)) return;
    const int32_t anc_i32 = b->early_tok[b->early_n - 1u];
    if (anc_i32 < 0 || (uint32_t)anc_i32 >= b->in_flight.vocab_size) return;
    const uint32_t anchor_next = (uint32_t)anc_i32;

    int32_t eng_next[3];
    if (step1_handoff_engram_to_prefill(b->in_flight.snap, b->early_n, STEP1_HO_MAX_ROWS, eng_next) != 0)
        return;

    const uint32_t nb = (b->cur_bank ^ 1u) & 1u;
    const uint32_t next_os = (b->out_slot ^ 1u) & 1u;
    const uint32_t step_slot = b->in_flight.step_slot;
    const int fast = b->fast_host ? 1 : 0;

    uint32_t sparam[STEP1_BR_SPARAM_F32];
    step1_serve_fill_sparam_greedy(sparam, next_os);
    if (step1_sim_params(sparam, b->in_flight.al, b->in_flight.forced)) return;

    int32_t kvw[6], kmeta[6 * 4], ibound1[6], ibound2[6];
    int32_t cplan1[STEP1_BR_PLAN_CAP * 4], cplan2[STEP1_BR_PLAN_CAP * 4];
    int32_t wplan1[STEP1_BR_PLAN_CAP * 4], wplan2[STEP1_BR_PLAN_CAP * 4];
    int64_t rpos[6];
    int64_t mbest_init[STEP1_BR_MBEST_N];

    step1_serve_fill_kmeta(seq_next, STEP1_HO_MAX_ROWS, step_slot, kvw, kmeta);
    step1_serve_fill_plans(seq_next, STEP1_HO_MAX_ROWS, ibound1, ibound2, cplan1, cplan2, wplan1, wplan2);
    for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) rpos[i] = (int64_t)(seq_next + i);
    for (uint32_t i = 0; i < STEP1_BR_MBEST_N; ++i) mbest_init[i] = INT64_MIN;

    float ctx_rcos[6 * STEP1_BR_ROPE_DIM];
    float ctx_rsin[6 * STEP1_BR_ROPE_DIM];
    if (b->run_draft) {
        if (!b->in_flight.draft_rope_cos || !b->in_flight.draft_rope_sin) return;
        for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) {
            const size_t src_off = (size_t)(seq_next + i) * STEP1_BR_ROPE_DIM;
            memcpy(ctx_rcos + (size_t)i * STEP1_BR_ROPE_DIM, b->in_flight.draft_rope_cos + src_off,
                   sizeof(float) * STEP1_BR_ROPE_DIM);
            memcpy(ctx_rsin + (size_t)i * STEP1_BR_ROPE_DIM, b->in_flight.draft_rope_sin + src_off,
                   sizeof(float) * STEP1_BR_ROPE_DIM);
        }
    }

    const int upload_sp_full = (!fast || !b->bank_const_valid[nb]) ? 1 : 0;
    const uint32_t synth_cur[4] = {sparam[7], sparam[45], sparam[46], sparam[47]};
    const int synth_dirty = (!fast || upload_sp_full || !b->bank_synth_valid[nb] ||
                             memcmp(synth_cur, b->bank_synth_last[nb], sizeof(synth_cur)) != 0) ? 1 : 0;
    const size_t plan_bytes = (fast && !upload_sp_full)
                              ? (size_t)STEP1_HO_MAX_ROWS * 4u * sizeof(int32_t)
                              : sizeof(cplan1);

    const int use_wt_kernel = (b->ops.enqueue_wt_copy != NULL) ? 1 : 0;
    int wt_ready = use_wt_kernel ? 1 : 0;
    uint32_t wt_pages[STEP1_BR_RANKS][STEP1_HO_MAX_ROWS];
    memset(wt_pages, 0, sizeof(wt_pages));
    Step1WtDesc wtd[STEP1_BR_RANKS];
    if (wt_ready) {
        for (uint32_t r = 0; r < STEP1_BR_RANKS && wt_ready; ++r) {
            for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) {
                const uint32_t p = (seq_next + i) / 16u;
                if (p >= b->in_flight.n_pages || p >= b->in_flight.paged_swa[r].n_bt_swa ||
                    b->in_flight.paged_swa[r].bt_swa[p] >= b->in_flight.paged_swa[r].swa_pages) {
                    wt_ready = 0;
                    break;
                }
                wt_pages[r][i] = b->in_flight.paged_swa[r].bt_swa[p];
            }
        }
    }
    if (wt_ready) {
        for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
            const Step1BridgeRank *rk = &b->rank[r];
            const uint64_t v_off = (uint64_t)offsetof(C1Outputs, verdict) +
                                   (uint64_t)next_os * sizeof(rk->outh->verdict[0]);
            if (step1_wt_desc_build(&wtd[r], &rk->ring_swa, &b->in_flight.paged_swa[r],
                                    &rk->ring_comp, &b->in_flight.paged_comp[r],
                                    rk->outsl_va + v_off, seq_next, b->in_flight.dst_prior_slot) != 0) {
                wt_ready = 0;
                break;
            }
        }
    }

    b->prepped.valid = 0;
    /* A partial speculative upload must force a full refresh on retry. */
    b->bank_const_valid[nb] = 0;
    b->bank_synth_valid[nb] = 0;
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        const Step1BridgeRank *rk = &b->rank[r];
        const Step1BankVAs *bk = &rk->bank[nb];
        memset(rk->outh->out[next_os][0], 0xFF, sizeof(rk->outh->out[next_os][0]));
        for (int k = 0; k < 3; ++k) rk->outh->verdict[next_os][k][0] = -1;

        if (b->ops.zero_dev(b->ops_ctx, (int)r, bk->cnt_va, C1_CNT_BYTES) != 0 ||
            b->ops.zero_dev(b->ops_ctx, (int)r, bk->ss_va, STEP1_BR_SS_BYTES) != 0 ||
            b->ops.zero_dev(b->ops_ctx, (int)r, bk->tcom_va, STEP1_BR_TCOM_BYTES) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->mbest_va, mbest_init, sizeof(mbest_init)) != 0)
            return;

        if (upload_sp_full) {
            if (b->ops.put_dev(b->ops_ctx, (int)r, bk->sparam_va, sparam, sizeof(sparam)) != 0)
                return;
        } else {
            const uint32_t os_word = next_os;
            const uint64_t os_va = bk->sparam_va + (uint64_t)(C1_OUT_SLOT_ROW * 8u + STEP1_BR_OUT_SLOT_WORD) * 4u;
            if (b->ops.put_dev(b->ops_ctx, (int)r, os_va, &os_word, sizeof(os_word)) != 0)
                return;
            if (synth_dirty) {
                if (b->ops.put_dev(b->ops_ctx, (int)r, bk->sparam_va + 7u * 4u, &sparam[7], 4u) != 0 ||
                    b->ops.put_dev(b->ops_ctx, (int)r, bk->sparam_va + 45u * 4u, &sparam[45], 12u) != 0)
                    return;
            }
        }
        if (b->ops.put_dev(b->ops_ctx, (int)r, bk->kmeta_va, kmeta, sizeof(kmeta)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->kvw_va, kvw, sizeof(kvw)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->ctx_kvw_va, kvw, sizeof(kvw)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->rpos_va, rpos, sizeof(rpos)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->ibound1_va, ibound1, sizeof(ibound1)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->ibound2_va, ibound2, sizeof(ibound2)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->cplan1_va, cplan1, plan_bytes) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->cplan2_va, cplan2, plan_bytes) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->wplan1_va, wplan1, plan_bytes) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->wplan2_va, wplan2, plan_bytes) != 0)
            return;
        if (b->run_draft) {
            if (b->ops.put_dev(b->ops_ctx, (int)r, bk->ctx_rcos_va, ctx_rcos, sizeof(ctx_rcos)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->ctx_rsin_va, ctx_rsin, sizeof(ctx_rsin)) != 0)
                return;
        }
        if (wt_ready) {
            if (b->ops.put_dev(b->ops_ctx, (int)r, bk->wt_desc_va, &wtd[r], sizeof(wtd[r])) != 0)
                return;
        }
    }
    if (fast) {
        b->bank_const_valid[nb] = 1;
        memcpy(b->bank_synth_last[nb], synth_cur, sizeof(synth_cur));
        b->bank_synth_valid[nb] = 1;
    }
    b->prepped.valid          = 1;
    b->prepped.bank           = nb;
    b->prepped.slot           = b->in_flight.slot;
    b->prepped.req_id         = b->in_flight.req_id;
    b->prepped.seq_len        = seq_next;
    b->prepped.out_slot       = next_os;
    b->prepped.dst_prior_slot = b->in_flight.dst_prior_slot;
    b->prepped.al             = b->in_flight.al;
    b->prepped.forced         = b->in_flight.forced;
    b->prepped.anchor         = anchor_next;
    memcpy(b->prepped.engram_hist, eng_next, sizeof(eng_next));
    b->prepped.has_wt_desc    = wt_ready;
    memcpy(b->prepped.wt_pages, wt_pages, sizeof(wt_pages));
    b->overlap_preps++;
}
#endif

int step1_serve_bridge_step(Step1ServeBridge *b, Step1BridgeReq *req,
                            Step1BridgeResult *res, const char **why) {
    return step1_bridge_run(b, req, res, why, 0, 0);
}

/* The kernels tag their blocks in local scratch with 24 bits of epoch * 1024 + layer * 16 + site. These repeat after 16384
 * launches, so an old block could pass as a new one. 4096 bridge calls use at most 8192 epochs; no site is 0, so a cleared
 * tag never matches. Only between the sync of one step and the first enqueue of the next. */
static int clear_short_tags(Step1ServeBridge *b) {
    /* experts: 36 of 6 rows, 18 blocks of up to 72 B; query: 40 blocks a row; attention: 16 segments of 8 head pairs;
     * y8: behind the draft rows, 4 quarters of 16 blocks */
    for (int r = 0; r < (int)STEP1_BR_RANKS; ++r) {
        const Step1BridgeRank *rk = &b->rank[r];
#if STEP1_TP == 8   /* whole buffers: the blocks of an 8-rank build lie elsewhere */
        if (b->ops.zero_dev(b->ops_ctx, r, rk->mid8_va, (size_t)384 * 16 * C1_FFN_PAD) ||
            b->ops.zero_dev(b->ops_ctx, r, rk->qr8_va, (size_t)C1_T * 1280) ||
            b->ops.zero_dev(b->ops_ctx, r, rk->ypart_va, (size_t)256 * C1_T * 32 * 4) ||
            b->ops.zero_dev(b->ops_ctx, r, rk->y8_va, (size_t)C1_T * 2048)) return -1;
        continue;
#endif
        if (b->ops.zero_dev(b->ops_ctx, r, rk->mid8_va, 36u * 6 * 18 * 72) ||
            b->ops.zero_dev(b->ops_ctx, r, rk->qr8_va + 24576u, 40u * 6 * 64) ||
            b->ops.zero_dev(b->ops_ctx, r, rk->ypart_va, 6u * 16 * 8 * 256) ||
            b->ops.zero_dev(b->ops_ctx, r, rk->y8_va + 32768u, 4u * 6 * 16 * 64))
            return -1;
    }
    return 0;
}

int step1_bridge_run(Step1ServeBridge *b, Step1BridgeReq *req, Step1BridgeResult *res,
                      const char **why, uint32_t al, uint32_t forced) {
    static const char *sink;
    if (!why) why = &sink;
    if (!b || !req || !res) { *why = "null bridge arguments"; return -1; }
    if (!b->enabled || !b->initialized) { *why = "step1 bridge not enabled"; return -1; }
    if (b->faulted) { *why = "step1 bridge in terminal faulted state"; return -1; }
    if (req->slot >= b->max_reqs || !req->draft_toks || !req->bt_full ||
        req->n_draft != STEP1_HO_MAX_ROWS || req->n_pages == 0 || req->n_pages > C1_BCOLS) {
        *why = "invalid step1 request"; return -1;
    }
    if (b->run_draft && (!req->draft_rope_cos || !req->draft_rope_sin)) {
        *why = "step1 missing required draft RoPE tables"; return -1;
    }
    if (!seq_len_in_bounds(b, req->seq_len)) {
        *why = "step1 sequence position exceeds bounds"; return -1;
    }

    /* 0. One-time cold clear of both recv halves, STOP, tcom, cnt, ss, cyc, outh before first launch */
    if (!b->cold_clear_done) {
        if (cold_clear_all_ranks(b, why) != 0) return -1;
    }

    /* 1. Explicit single-owner check per ring slot: forward handoff whenever owner/req_id/seq_len changed.
     * Previous owner's paged SWA and odd compressor tail were already written through on its last step. */
    const uint32_t step_slot = b->rank[0].ring_swa.step_slot;
    Step1RingOwner *ow = &b->owner[step_slot];
    const int same_owner = (ow->valid && ow->sched_slot == req->slot &&
                            ow->req_id == req->req_id && ow->seq_len == req->seq_len) ? 1 : 0;
    const int use_hi_kernel = (b->ops.enqueue_hi_copy != NULL) ? 1 : 0;
    const int need_hi_copy  = (!same_owner && use_hi_kernel) ? 1 : 0;
    if (!same_owner) {
        memset(ow, 0, sizeof(*ow));
        b->btab_valid = 0;
        if (!use_hi_kernel) {
            for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
                if (step1_handoff_swa_to_step(&req->paged_swa[r], &b->rank[r].ring_swa, req->seq_len,
                                              b->ops.handoff_copy, b->ops.handoff_ctx) != 0) {
                    *why = "step1 SWA handoff failed"; return -1;
                }
                if (step1_handoff_comp_to_step(&req->paged_comp[r], &b->rank[r].ring_comp, req->seq_len,
                                               b->ops.handoff_copy, b->ops.handoff_ctx) != 0) {
                    *why = "step1 compressor tail handoff failed"; return -1;
                }
            }
            ow->valid      = 1;
            ow->sched_slot = req->slot;
            ow->req_id     = req->req_id;
            ow->seq_len    = req->seq_len;
            b->handoffs_in++;
        }
    }

    /* 2. Build per-step host payloads matching the compiled single-launch tables */
    uint32_t tids[6], dids[5];
    if (step1_handoff_draft_to_step(req->draft_toks, req->n_draft, tids, dids) != 0) {
        *why = "step1 draft_to_step failed"; return -1;
    }
    int64_t snap[6][4];
    if (step1_handoff_engram_to_step(req->engram_hist, tids, req->n_draft,
                                     req->compressed_lut, req->vocab_size, snap) != 0) {
        *why = "step1 engram_to_step failed"; return -1;
    }
    uint32_t sparam[STEP1_BR_SPARAM_F32];
    step1_serve_fill_sparam_greedy(sparam, b->out_slot);
    if (step1_sim_params(sparam, al, forced)) {
        *why = "bad synthetic acceptance or forced width";
        return -1;
    }

    int32_t  kvw[6], kmeta[6 * 4], ibat[6];
    int32_t  ibound1[6], ibound2[6];
    int32_t  cplan1[STEP1_BR_PLAN_CAP * 4], cplan2[STEP1_BR_PLAN_CAP * 4];
    int32_t  wplan1[STEP1_BR_PLAN_CAP * 4], wplan2[STEP1_BR_PLAN_CAP * 4];
    int64_t  rpos[6];
    int32_t  slots_buf[8];
    int32_t  dgeom[STEP1_BR_DGEOM_I32];
    int64_t  mbest_init[STEP1_BR_MBEST_N];

    step1_serve_fill_kmeta(req->seq_len, req->n_draft, step_slot, kvw, kmeta);
    step1_serve_fill_plans(req->seq_len, req->n_draft, ibound1, ibound2,
                           cplan1, cplan2, wplan1, wplan2);
    for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) {
        rpos[i] = (int64_t)(req->seq_len + i);
        ibat[i] = 0;
    }
    memset(slots_buf, 0, sizeof(slots_buf));
    slots_buf[0] = (int32_t)step_slot;
    memset(dgeom, 0, sizeof(dgeom));
    dgeom[0] = (int32_t)STEP1_HO_SWA_WINDOW;
    dgeom[1] = (int32_t)STEP1_HO_RING_SLOTS;
    dgeom[2] = (int32_t)STEP1_HO_RING_SLOTS;
    dgeom[3] = (int32_t)b->num_step_slots;
    dgeom[8] = (int32_t)step_slot;
    for (uint32_t i = 0; i < STEP1_BR_MBEST_N; ++i) mbest_init[i] = INT64_MIN;

    float ctx_rcos[6 * STEP1_BR_ROPE_DIM];
    float ctx_rsin[6 * STEP1_BR_ROPE_DIM];
    if (b->run_draft) {
        for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) {
            const size_t src_off = (size_t)(req->seq_len + i) * STEP1_BR_ROPE_DIM;
            memcpy(ctx_rcos + (size_t)i * STEP1_BR_ROPE_DIM, req->draft_rope_cos + src_off,
                   sizeof(float) * STEP1_BR_ROPE_DIM);
            memcpy(ctx_rsin + (size_t)i * STEP1_BR_ROPE_DIM, req->draft_rope_sin + src_off,
                   sizeof(float) * STEP1_BR_ROPE_DIM);
        }
    }

    /* 3a. PHASE 1 (ALL 4 RANKS): buffer hygiene, 6-row SWA page validation & metadata upload
     * before any GPU enqueue. Any failure here returns cleanly with zero dispatches in flight. */
    if (((b->steps_run % 4096u) == 0 || b->cyc_dirty) && clear_short_tags(b)) {
        *why = "step1 short tag clear failed";
        return -1;
    }
    const uint32_t cur_epoch = b->step_epoch;
    const uint32_t os = b->out_slot & 1u;
    const int use_wt_kernel = (b->ops.enqueue_wt_copy != NULL) ? 1 : 0;
    const int fast = b->fast_host ? 1 : 0;
    const int upload_const = (!fast || !b->const_inputs_valid ||
                              b->const_step_slot != step_slot ||
                              b->const_num_slots != b->num_step_slots) ? 1 : 0;

#if STEP1_TP == 8
    /* Host Step A: check strict hit predicate against inactive bank prepped during previous draft. */
    int overlap_hit = 0;
    int overlap_wt_ok = 0;
    if (b->prepped.valid) {
        if (b->overlap_prep && same_owner && !b->cyc_dirty && (b->steps_run % 4096u) != 0u &&
            b->steps_run > 0u && b->const_step_slot == step_slot &&
            b->const_num_slots == b->num_step_slots && b->rank[0].has_bank1 &&
            b->prepped.slot == req->slot && b->prepped.req_id == req->req_id &&
            b->prepped.seq_len == req->seq_len && b->prepped.out_slot == os &&
            b->prepped.dst_prior_slot == req->dst_prior_slot &&
            b->prepped.al == al && b->prepped.forced == forced &&
            b->prepped.anchor == req->draft_toks[0] &&
            memcmp(b->prepped.engram_hist, req->engram_hist, sizeof(b->prepped.engram_hist)) == 0) {
            overlap_hit = 1;
            b->cur_bank = b->prepped.bank & 1u;
            b->overlap_hits++;
            if (use_wt_kernel && b->prepped.has_wt_desc) {
                overlap_wt_ok = 1;
                for (uint32_t r = 0; r < STEP1_BR_RANKS && overlap_wt_ok; ++r) {
                    for (uint32_t i = 0; i < STEP1_HO_MAX_ROWS; ++i) {
                        const uint32_t p = (req->seq_len + i) / 16u;
                        if (p >= req->paged_swa[r].n_bt_swa ||
                            req->paged_swa[r].bt_swa[p] != b->prepped.wt_pages[r][i]) {
                            overlap_wt_ok = 0;
                            break;
                        }
                    }
                }
                if (overlap_wt_ok) b->overlap_wt_hits++;
            }
        } else {
            b->overlap_aborts++;
        }
        b->prepped.valid = 0;
    }
    const uint32_t active_bank = b->cur_bank & 1u;
#else
    const int overlap_wt_ok = 0;
#endif

    /* Compute btab upload range [bt_lo, bt_hi): full upload when !fast or owner changed,
     * else vectorized memcmp over trusted committed prefix [0, cmp_n) (never trusting uncommitted
     * suffix pages >= ceil(seq_len/16)); on prefix match upload only tail [cmp_n, req->n_pages),
     * else fall back to full upload [0, req->n_pages). */
    uint32_t bt_lo = 0u, bt_hi = req->n_pages;
    int bt_is_delta = 0;
    if (fast && same_owner && b->btab_valid &&
        b->btab_slot == req->slot && b->btab_req_id == req->req_id) {
        const uint32_t committed = (req->seq_len + 15u) / 16u;
        const uint32_t trust_n = (committed < b->btab_n_valid) ? committed : b->btab_n_valid;
        const uint32_t cmp_n = (trust_n < req->n_pages) ? trust_n : req->n_pages;
        if (cmp_n == 0u || memcmp(req->bt_full, b->btab_shadow, (size_t)cmp_n * 4u) == 0) {
            bt_lo = cmp_n;
            bt_hi = req->n_pages;
            bt_is_delta = 1;
        }
    }

    const uint32_t synth_cur[4] = {sparam[7], sparam[45], sparam[46], sparam[47]};
#if STEP1_TP == 8
    const int upload_sp_full = (!fast || upload_const || !b->bank_const_valid[active_bank]) ? 1 : 0;
    const int synth_dirty = (!fast || upload_sp_full || !b->bank_synth_valid[active_bank] ||
                             memcmp(synth_cur, b->bank_synth_last[active_bank], sizeof(synth_cur)) != 0) ? 1 : 0;
    const size_t plan_bytes = (fast && !upload_sp_full)
                              ? (size_t)STEP1_HO_MAX_ROWS * 4u * sizeof(int32_t)
                              : sizeof(cplan1);

    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        const Step1BridgeRank *rk = &b->rank[r];
        const Step1BankVAs *bk = &rk->bank[active_bank];
        if (!overlap_hit) {
            memset(rk->outh->out[os][0], 0xFF, sizeof(rk->outh->out[os][0]));
            for (int k = 0; k < 3; ++k) rk->outh->verdict[os][k][0] = -1;

            if (b->cyc_dirty) {
                if (b->ops.zero_dev(b->ops_ctx, (int)r, rk->cyc_va, STEP1_BR_CYC_BYTES) != 0) {
                    *why = "step1 zero cyc failed"; return -1;
                }
            }
            /* Clear per-step cnt, ss, and 64-bit exit stamps tcom (lite is overwritten by target). */
            if (b->ops.zero_dev(b->ops_ctx, (int)r, bk->cnt_va, C1_CNT_BYTES) != 0 ||
                b->ops.zero_dev(b->ops_ctx, (int)r, bk->ss_va, STEP1_BR_SS_BYTES) != 0 ||
                b->ops.zero_dev(b->ops_ctx, (int)r, bk->tcom_va, STEP1_BR_TCOM_BYTES) != 0) {
                *why = "step1 zero cnt/ss/tcom failed"; return -1;
            }
            if (b->ops.put_dev(b->ops_ctx, (int)r, bk->mbest_va, mbest_init, sizeof(mbest_init)) != 0) {
                *why = "step1 reset mbest failed"; return -1;
            }
            if (b->steps_run == 0) {
                int32_t ep4[4] = {(int32_t)cur_epoch, 0, 0, 0};
                if (b->ops.put_dev(b->ops_ctx, (int)r, rk->tpep_va, ep4, sizeof(ep4)) != 0) {
                    *why = "step1 write initial tpep failed"; return -1;
                }
            }
            if (upload_const) {
                if (b->ops.put_dev(b->ops_ctx, (int)r, rk->ibat_va, ibat, sizeof(ibat)) != 0 ||
                    b->ops.put_dev(b->ops_ctx, (int)r, rk->slots_va, slots_buf, sizeof(slots_buf)) != 0 ||
                    b->ops.put_dev(b->ops_ctx, (int)r, rk->dgeom_va, dgeom, sizeof(dgeom)) != 0) {
                    *why = "step1 const metadata upload failed"; return -1;
                }
            }
            if (upload_sp_full) {
                if (b->ops.put_dev(b->ops_ctx, (int)r, bk->sparam_va, sparam, sizeof(sparam)) != 0) {
                    *why = "step1 sparam upload failed"; return -1;
                }
            } else {
                const uint32_t os_word = os;
                const uint64_t os_va = bk->sparam_va + (uint64_t)(C1_OUT_SLOT_ROW * 8u + STEP1_BR_OUT_SLOT_WORD) * 4u;
                if (b->ops.put_dev(b->ops_ctx, (int)r, os_va, &os_word, sizeof(os_word)) != 0) {
                    *why = "step1 sparam out_slot upload failed"; return -1;
                }
                if (synth_dirty) {
                    if (b->ops.put_dev(b->ops_ctx, (int)r, bk->sparam_va + 7u * 4u, &sparam[7], 4u) != 0 ||
                        b->ops.put_dev(b->ops_ctx, (int)r, bk->sparam_va + 45u * 4u, &sparam[45], 12u) != 0) {
                        *why = "step1 sparam synthetic upload failed"; return -1;
                    }
                }
            }
            if (b->ops.put_dev(b->ops_ctx, (int)r, bk->kmeta_va, kmeta, sizeof(kmeta)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->kvw_va, kvw, sizeof(kvw)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->ctx_kvw_va, kvw, sizeof(kvw)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->rpos_va, rpos, sizeof(rpos)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->ibound1_va, ibound1, sizeof(ibound1)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->ibound2_va, ibound2, sizeof(ibound2)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->cplan1_va, cplan1, plan_bytes) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->cplan2_va, cplan2, plan_bytes) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->wplan1_va, wplan1, plan_bytes) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, bk->wplan2_va, wplan2, plan_bytes) != 0) {
                *why = "step1 metadata upload failed"; return -1;
            }
            if (b->run_draft) {
                if (b->ops.put_dev(b->ops_ctx, (int)r, bk->ctx_rcos_va, ctx_rcos, sizeof(ctx_rcos)) != 0 ||
                    b->ops.put_dev(b->ops_ctx, (int)r, bk->ctx_rsin_va, ctx_rsin, sizeof(ctx_rsin)) != 0) {
                    *why = "step1 draft RoPE upload failed"; return -1;
                }
            }
        }
        /* Draft-dependent tokens/snapshot (236 B/rank) are always uploaded after draft sync. */
        if (b->ops.put_dev(b->ops_ctx, (int)r, bk->tids_va, tids, sizeof(tids)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->dids_va, dids, sizeof(dids)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, bk->snap_va, snap, sizeof(snap)) != 0) {
            *why = "step1 draft token/snapshot upload failed"; return -1;
        }
        if (bt_lo < bt_hi) {
            if (b->ops.put_dev(b->ops_ctx, (int)r, rk->btab_va + (uint64_t)bt_lo * 4u,
                               req->bt_full + bt_lo, (size_t)(bt_hi - bt_lo) * 4u) != 0) {
                *why = "step1 btab upload failed"; return -1;
            }
        }
#else
    /* Keep the four-rank uploads in their original order, including page table before RoPE. */
    const int synth_dirty = (!fast || upload_const || !b->sparam_synth_valid ||
                             memcmp(synth_cur, b->sparam_synth_last, sizeof(synth_cur)) != 0) ? 1 : 0;
    const size_t plan_bytes = (fast && !upload_const)
                              ? (size_t)STEP1_HO_MAX_ROWS * 4u * sizeof(int32_t)
                              : sizeof(cplan1);

    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        const Step1BridgeRank *rk = &b->rank[r];
        memset(rk->outh->out[os][0], 0xFF, sizeof(rk->outh->out[os][0]));
        for (int k = 0; k < 3; ++k) rk->outh->verdict[os][k][0] = -1;

        if (b->cyc_dirty) {
            if (b->ops.zero_dev(b->ops_ctx, (int)r, rk->cyc_va, STEP1_BR_CYC_BYTES) != 0) {
                *why = "step1 zero cyc failed"; return -1;
            }
        }
        /* Clear per-step cnt, ss, and 64-bit exit stamps tcom (lite is overwritten by target). */
        if (b->ops.zero_dev(b->ops_ctx, (int)r, rk->cnt_va, C1_CNT_BYTES) != 0 ||
            b->ops.zero_dev(b->ops_ctx, (int)r, rk->ss_va, STEP1_BR_SS_BYTES) != 0 ||
            b->ops.zero_dev(b->ops_ctx, (int)r, rk->tcom_va, STEP1_BR_TCOM_BYTES) != 0) {
            *why = "step1 zero cnt/ss/tcom failed"; return -1;
        }
        if (b->ops.put_dev(b->ops_ctx, (int)r, rk->mbest_va, mbest_init, sizeof(mbest_init)) != 0) {
            *why = "step1 reset mbest failed"; return -1;
        }
        if (b->steps_run == 0) {
            int32_t ep4[4] = {(int32_t)cur_epoch, 0, 0, 0};
            if (b->ops.put_dev(b->ops_ctx, (int)r, rk->tpep_va, ep4, sizeof(ep4)) != 0) {
                *why = "step1 write initial tpep failed"; return -1;
            }
        }
        if (upload_const) {
            if (b->ops.put_dev(b->ops_ctx, (int)r, rk->sparam_va, sparam, sizeof(sparam)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, rk->ibat_va, ibat, sizeof(ibat)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, rk->slots_va, slots_buf, sizeof(slots_buf)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, rk->dgeom_va, dgeom, sizeof(dgeom)) != 0) {
                *why = "step1 const metadata upload failed"; return -1;
            }
        } else {
            const uint32_t os_word = os;
            const uint64_t os_va = rk->sparam_va + (uint64_t)(C1_OUT_SLOT_ROW * 8u + STEP1_BR_OUT_SLOT_WORD) * 4u;
            if (b->ops.put_dev(b->ops_ctx, (int)r, os_va, &os_word, sizeof(os_word)) != 0) {
                *why = "step1 sparam out_slot upload failed"; return -1;
            }
            if (synth_dirty) {
                if (b->ops.put_dev(b->ops_ctx, (int)r, rk->sparam_va + 7u * 4u, &sparam[7], 4u) != 0 ||
                    b->ops.put_dev(b->ops_ctx, (int)r, rk->sparam_va + 45u * 4u, &sparam[45], 12u) != 0) {
                    *why = "step1 sparam synthetic upload failed"; return -1;
                }
            }
        }
        if (b->ops.put_dev(b->ops_ctx, (int)r, rk->tids_va, tids, sizeof(tids)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->dids_va, dids, sizeof(dids)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->snap_va, snap, sizeof(snap)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->kmeta_va, kmeta, sizeof(kmeta)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->kvw_va, kvw, sizeof(kvw)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->ctx_kvw_va, kvw, sizeof(kvw)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->rpos_va, rpos, sizeof(rpos)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->ibound1_va, ibound1, sizeof(ibound1)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->ibound2_va, ibound2, sizeof(ibound2)) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->cplan1_va, cplan1, plan_bytes) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->cplan2_va, cplan2, plan_bytes) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->wplan1_va, wplan1, plan_bytes) != 0 ||
            b->ops.put_dev(b->ops_ctx, (int)r, rk->wplan2_va, wplan2, plan_bytes) != 0) {
            *why = "step1 metadata upload failed"; return -1;
        }
        if (bt_lo < bt_hi) {
            if (b->ops.put_dev(b->ops_ctx, (int)r, rk->btab_va + (uint64_t)bt_lo * 4u,
                               req->bt_full + bt_lo, (size_t)(bt_hi - bt_lo) * 4u) != 0) {
                *why = "step1 btab upload failed"; return -1;
            }
        }
        if (b->run_draft) {
            if (b->ops.put_dev(b->ops_ctx, (int)r, rk->ctx_rcos_va, ctx_rcos, sizeof(ctx_rcos)) != 0 ||
                b->ops.put_dev(b->ops_ctx, (int)r, rk->ctx_rsin_va, ctx_rsin, sizeof(ctx_rsin)) != 0) {
                *why = "step1 draft RoPE upload failed"; return -1;
            }
        }
        const Step1BridgeRank *bk = rk;
#endif
        if (need_hi_copy) {
            Step1HiDesc hid;
            if (step1_hi_desc_build(&hid, &rk->ring_swa, &req->paged_swa[r],
                                    &rk->ring_comp, &req->paged_comp[r], req->seq_len) != 0) {
                *why = "step1 invalid handoff-in SWA page or prior_slot";
                return -1;
            }
            if (req->seq_len > 0u) {
                if (b->ops.put_dev(b->ops_ctx, (int)r, rk->hi_desc_va, &hid, sizeof(hid)) != 0) {
                    *why = "step1 handoff-in descriptor upload failed";
                    return -1;
                }
            }
        }
        if (use_wt_kernel && !overlap_wt_ok) {
            const uint64_t v_off = (uint64_t)offsetof(C1Outputs, verdict) +
                                   (uint64_t)os * sizeof(rk->outh->verdict[0]);
            Step1WtDesc wtd;
            /* Always uses device VRAM outsl_va (verified != 0 and != outh in init) and validates
             * all 6 SWA page-table entries [seq_len, seq_len + 6) before launch. Any invalid page
             * latches terminal fault (matching the synchronous write-through fallback path). */
            if (step1_wt_desc_build(&wtd, &rk->ring_swa, &req->paged_swa[r],
                                    &rk->ring_comp, &req->paged_comp[r],
                                    rk->outsl_va + v_off, req->seq_len, req->dst_prior_slot) != 0) {
                b->faulted = 1;
                *why = "step1 invalid SWA page or wt_desc bounds (terminal)";
                return -1;
            }
            if (b->ops.put_dev(b->ops_ctx, (int)r, bk->wt_desc_va, &wtd, sizeof(wtd)) != 0) {
                *why = "step1 write-through descriptor upload failed";
                return -1;
            }
        }
    }
    b->cyc_dirty = 0;
#if STEP1_TP == 8
    b->const_step_slot = step_slot;
    b->const_num_slots = b->num_step_slots;
#endif
    if (fast) {
        b->const_inputs_valid = 1;
#if STEP1_TP == 8
        b->bank_const_valid[active_bank] = 1;
        memcpy(b->bank_synth_last[active_bank], synth_cur, sizeof(synth_cur));
        b->bank_synth_valid[active_bank] = 1;
#else
        b->const_step_slot    = step_slot;
        b->const_num_slots    = b->num_step_slots;
#endif
        memcpy(b->sparam_synth_last, synth_cur, sizeof(synth_cur));
        b->sparam_synth_valid = 1;
        if (bt_lo < bt_hi) {
            memcpy(b->btab_shadow + bt_lo, req->bt_full + bt_lo, (size_t)(bt_hi - bt_lo) * 4u);
        }
        b->btab_valid   = 1;
        b->btab_slot    = req->slot;
        b->btab_req_id  = req->req_id;
        b->btab_n_valid = req->n_pages;
        if (bt_is_delta) {
            b->btab_delta_writes++;
            b->btab_delta_bytes += (uint64_t)(bt_hi > bt_lo ? (bt_hi - bt_lo) : 0u) * 4u;
        } else {
            b->btab_full_writes++;
        }
    }

    /* 3b. PHASE 2 (ALL 4 RANKS): optional 1-launch hi_copy -> target -> optional wt_copy -> optional draft.
     * Any failure latches terminal fault. Because hi_copy and target both run on the same queue with
     * barrier=1 and SYSTEM acquire/release fences, target sees every handoff-in ring row before start. */
    if (need_hi_copy) {
        ow->valid      = 1;
        ow->sched_slot = req->slot;
        ow->req_id     = req->req_id;
        ow->seq_len    = req->seq_len;
        b->handoffs_in++;
    }
    void *hi_ctx = b->ops.hi_ctx ? b->ops.hi_ctx : b->ops_ctx;
    void *wt_ctx = b->ops.wt_ctx ? b->ops.wt_ctx : b->ops_ctx;
    int32_t step_rot[STEP1_BR_RANKS];
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
        const Step1BridgeRank *rk = &b->rank[r];
#if STEP1_TP == 8
        const Step1BankVAs *bk = &rk->bank[active_bank];
#else
        const Step1BridgeRank *bk = rk;
#endif
        C1Args args;
        memset(&args, 0, sizeof(args));
#if STEP1_TP == 8
        for (uint32_t p = 0; p < STEP1_BR_RANKS; ++p) args.recv[p] = rk->recv_low[p];
#else
        for (uint32_t p = 0; p < STEP1_BR_RANKS; ++p) args.recv[p] = b->rank[p].recv_va;
#endif
        args.cnt   = bk->cnt_va;
        args.scale = b->attn_scale;
        args.pad   = 0u;
        args.fp    = bk->fp_va;
        args.tp    = bk->tp_va;
        args.lo    = 0;
        args.hi    = (int32_t)STEP1_BR_NL;
        if (b->rot_mode == STEP1_ROT_PROBE && !b->rot_locked[r])
            step_rot[r] = (int32_t)(b->rot_probe_step & 3);
        else
            step_rot[r] = b->rot[r];
        args.rot   = step_rot[r];

        if (need_hi_copy && req->seq_len > 0u) {
            if (b->ops.enqueue_hi_copy(hi_ctx, (int)r, rk->hi_desc_va) != 0) {
                memset(ow, 0, sizeof(*ow));
                b->faulted = 1;
                *why = "step1 enqueue handoff-in copy failed (terminal)";
                return -1;
            }
        }
        if (b->ops.enqueue_step(b->ops_ctx, (int)r, &args, 0) != 0) {
            b->faulted = 1;
            *why = "step1 enqueue target failed (terminal)";
            return -1;
        }
        if (use_wt_kernel) {
            if (b->ops.enqueue_wt_copy(wt_ctx, (int)r, bk->wt_desc_va) != 0) {
                b->faulted = 1;
                *why = "step1 enqueue write-through copy failed (terminal)";
                return -1;
            }
        }
        if (b->run_draft) {
            if (b->ops.enqueue_step(b->ops_ctx, (int)r, &args, 1) != 0) {
                b->faulted = 1;
                *why = "step1 enqueue draft failed (terminal)";
                return -1;
            }
        }
    }

    /* 4. Kick & sync all 4 GPUs (completes hi_copy if enabled, target, wt_copy if enabled, and draft) */
    if (need_hi_copy && req->seq_len > 0u) b->hi_kernel_launches++;
    b->early_n      = 0;
    b->early_forced = forced;
    b->early_vocab  = req->vocab_size;
#if STEP1_TP == 8
    b->early_armed  = b->early_tokens != NULL || b->overlap_prep;
    if (b->overlap_prep && b->rank[0].has_bank1) {
        b->in_flight.valid          = 1;
        b->in_flight.slot           = req->slot;
        b->in_flight.req_id         = req->req_id;
        b->in_flight.seq_len        = req->seq_len;
        b->in_flight.dst_prior_slot = req->dst_prior_slot;
        b->in_flight.step_slot      = step_slot;
        b->in_flight.n_pages        = req->n_pages;
        b->in_flight.vocab_size     = req->vocab_size;
        b->in_flight.al             = al;
        /* early_forced checks this verdict. Only the next bank needs the next width.
         * A hit still validates its position and width against the actual next call. */
        b->in_flight.forced         = (al && req->next_forced) ? req->next_forced : forced;
        memcpy(b->in_flight.snap, snap, sizeof(snap));
        b->in_flight.draft_rope_cos = req->draft_rope_cos;
        b->in_flight.draft_rope_sin = req->draft_rope_sin;
        memcpy(b->in_flight.paged_swa, req->paged_swa, sizeof(b->in_flight.paged_swa));
        memcpy(b->in_flight.paged_comp, req->paged_comp, sizeof(b->in_flight.paged_comp));
    } else {
        b->in_flight.valid = 0;
    }
#else
    b->early_armed  = b->early_tokens != NULL;
#endif
    const int sync_rc = b->ops.kick_and_sync(b->ops_ctx);
#if STEP1_TP == 8
    b->in_flight.valid = 0;
#endif
    if (sync_rc != 0) {
        invalidate_prepped(b);
        b->faulted = 1;
        *why = "step1 kick_and_sync failed (terminal)";
        return -1;
    }

    /* 5. Post-launch safety checks on ALL 4 ranks:
     *    - STOP == 0
     *    - tpep == want_epoch
     *    - All 256 CTAs recorded non-zero 64-bit exit stamps (ex[i] != 0) with span < 18 s
     *      (lite[i] is low 32 bits of 100 MHz clock and may legitimately wrap through 0)
     *    - Identical C1Outputs across ranks 0..3 */
    const uint32_t want_epoch = cur_epoch + (b->run_draft ? 2u : 1u);
    const C1Outputs *out0 = b->rank[0].outh;
    for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
#if STEP1_TP == 8
        const Step1BankVAs *bk = &b->rank[r].bank[active_bank];
#else
        const Step1BridgeRank *bk = &b->rank[r];
#endif
        int32_t  stop_word = -1;
        int32_t  got_ep4[4] = {0, 0, 0, 0};
        uint32_t lite[C1_GROUPS];
        int64_t  ex[C1_GROUPS];
        if (b->ops.get_dev(b->ops_ctx, (int)r, &stop_word, b->rank[r].recv_va + C1_STOP_OFF, sizeof(stop_word)) != 0 ||
            b->ops.get_dev(b->ops_ctx, (int)r, got_ep4, b->rank[r].tpep_va, sizeof(got_ep4)) != 0 ||
            b->ops.get_dev(b->ops_ctx, (int)r, lite, b->rank[r].recv_va + C1_STOP_OFF + STEP1_BR_LITE_PAD, sizeof(lite)) != 0 ||
            b->ops.get_dev(b->ops_ctx, (int)r, ex, bk->tcom_va + STEP1_BR_TCOM_EXIT_OFF, sizeof(ex)) != 0) {
            invalidate_prepped(b);
            b->faulted = 1;
            *why = "step1 post-sync STOP/tpep/stamp readback failed (terminal)";
            return -1;
        }
        if (stop_word != 0) {
            invalidate_prepped(b);
            b->faulted = 1;
            *why = "step1 STOP word non-zero (kernel poll timeout, terminal)";
            return -1;
        }
        if ((uint32_t)got_ep4[0] != want_epoch) {
            invalidate_prepped(b);
            b->faulted = 1;
            *why = "step1 tpep mismatch after launch (terminal)";
            return -1;
        }
        uint32_t base_t = lite[0];
        for (uint32_t i = 0; i < C1_GROUPS; ++i) {
            if (ex[i] == 0) {
                invalidate_prepped(b);
                b->faulted = 1;
                *why = "step1 missing CTA exit stamp (terminal)";
                return -1;
            }
            if ((uint32_t)(lite[i] - base_t) >= (1u << 31)) base_t = lite[i];
        }
        uint32_t max_span = 0u;
        for (uint32_t i = 0; i < C1_GROUPS; ++i) {
            uint32_t span = (uint32_t)ex[i] - base_t;
            if (span > max_span) max_span = span;
        }
        if (max_span >= STEP1_BR_MAX_GPU_TICKS) {
            invalidate_prepped(b);
            b->faulted = 1;
            *why = "step1 in-rank timeout (GPU stamp span >= 18 s, terminal)";
            return -1;
        }
        /* Update per-rank cluster rotation vote / probe from real stamps. */
        if (b->rot_mode == STEP1_ROT_VOTE && !b->rot_locked[r]) {
            const int cls = step1_rot_class_from_lite(lite);
            if (cls >= 0) {
                const int c4 = cls & 3;
                b->rot_vote_counts[r][c4]++;
                b->rot_votes_left[r]--;
                int best_p = 0;
                for (int k = 1; k < 4; ++k)
                    if (b->rot_vote_counts[r][k] > b->rot_vote_counts[r][best_p]) best_p = k;
                if (b->rot_vote_counts[r][best_p] >= 3 || b->rot_votes_left[r] <= 0) {
                    const int32_t d = (int32_t)((4 - best_p) & 3);
                    if (d != b->rot[r]) b->rot_changes++;
                    fprintf(stderr, "server: one-launch step: rot vote rank %u cls %d -> rot %d (was %d)\n",
                            r, best_p, d, b->rot[r]);
                    b->rot[r] = d;
                    b->rot_locked[r] = 1;
                }
            }
        } else if (b->rot_mode == STEP1_ROT_PROBE && !b->rot_locked[r]) {
            const int cand = step_rot[r] & 3;
            if ((uint64_t)max_span < b->rot_probe_best_ticks[r][cand])
                b->rot_probe_best_ticks[r][cand] = (uint64_t)max_span;
            b->rot_probe_samples[r][cand]++;
            if (b->rot_probe_step + 1 >= STEP1_ROT_PROBE_STEPS) {
                int best_r = 0;
                for (int k = 1; k < 4; ++k)
                    if (b->rot_probe_best_ticks[r][k] < b->rot_probe_best_ticks[r][best_r]) best_r = k;
                if (best_r != b->rot[r]) b->rot_changes++;
                fprintf(stderr, "server: one-launch step: rot probe rank %u locked rot %d (us: r0=%.1f r1=%.1f r2=%.1f r3=%.1f)\n",
                        r, best_r,
                        b->rot_probe_best_ticks[r][0] * 0.01, b->rot_probe_best_ticks[r][1] * 0.01,
                        b->rot_probe_best_ticks[r][2] * 0.01, b->rot_probe_best_ticks[r][3] * 0.01);
                b->rot[r] = (int32_t)best_r;
                b->rot_locked[r] = 1;
            }
        }
        if (r > 0) {
            const C1Outputs *outr = b->rank[r].outh;
            if (memcmp(outr->out[os][0], out0->out[os][0], sizeof(out0->out[os][0])) != 0 ||
                outr->verdict[os][0][0] != out0->verdict[os][0][0] ||
                outr->verdict[os][1][0] != out0->verdict[os][1][0] ||
                outr->verdict[os][2][0] != out0->verdict[os][2][0]) {
                invalidate_prepped(b);
                b->faulted = 1;
                *why = "step1 rank output divergence (terminal)";
                return -1;
            }
        }
    }

    /* 6. Unpack pinned C1Outputs + mids[5] */
    int32_t mids5[5] = {0, 0, 0, 0, 0};
    if (b->run_draft) {
        if (b->ops.get_dev(b->ops_ctx, 0, mids5, b->rank[0].mids_va, sizeof(mids5)) != 0) {
            invalidate_prepped(b);
            b->faulted = 1;
            *why = "step1 mids readback failed (terminal)";
            return -1;
        }
    }

    memset(res, 0, sizeof(*res));
    if (step1_handoff_draft_to_prefill(out0->out[os][0],
                                       out0->verdict[os][0][0],
                                       out0->verdict[os][1][0],
                                       out0->verdict[os][2][0],
                                       b->run_draft ? mids5 : NULL, req->vocab_size,
                                       res->emitted, &res->accepted,
                                       res->next_draft, &res->n_draft_next) != 0) {
        invalidate_prepped(b);
        b->faulted = 1;
        *why = "step1 invalid C1Outputs verdict/out or draft token (terminal)";
        return -1;
    }
    if (forced && res->accepted != forced) {
        invalidate_prepped(b);
        b->faulted = 1;
        *why = "synthetic verdict differs from engine decision (terminal)";
        return -1;
    }
    if (b->early_n && (b->early_n != res->accepted || memcmp(b->early_tok, res->emitted, b->early_n * sizeof b->early_tok[0]) != 0)) {
        invalidate_prepped(b);
        b->faulted = 1;
        *why = "tokens sent early differ from the step's result (terminal)";
        return -1;
    }
    if (step1_handoff_engram_to_prefill(snap, res->accepted, req->n_draft, res->engram_hist_next) != 0) {
        invalidate_prepped(b);
        b->faulted = 1;
        *why = "step1 engram history advance failed (terminal)";
        return -1;
    }
    res->seq_len_next = req->seq_len + res->accepted;

    /* 7. Post-step write-through of newly committed [seq_len, seq_len_next) SWA rows +
     *    active odd ratio-2 compressor tail, before sched_step_complete publishes the full pages.
     *    When ops.enqueue_wt_copy != NULL, step1_wt_copy_kernel already completed all 4 ranks
     *    before kick_and_sync() returned (0 host copies). */
    uint32_t prior_next = (res->seq_len_next & 1u) ? req->dst_prior_slot : STEP1_HO_NO_TAIL;
    if (use_wt_kernel) {
        b->wt_kernel_launches += STEP1_BR_RANKS;
    } else {
        prior_next = STEP1_HO_NO_TAIL;
        for (uint32_t r = 0; r < STEP1_BR_RANKS; ++r) {
            if (step1_handoff_swa_sync_range(&b->rank[r].ring_swa, &req->paged_swa[r],
                                             req->seq_len, res->seq_len_next,
                                             b->ops.handoff_copy, b->ops.handoff_ctx) != 0) {
                invalidate_prepped(b);
                b->faulted = 1;
                *why = "step1 post-step SWA write-through failed (terminal)";
                return -1;
            }
            uint32_t rp = STEP1_HO_NO_TAIL;
            if (step1_handoff_comp_to_prefill(&b->rank[r].ring_comp, &req->paged_comp[r],
                                              res->seq_len_next, req->dst_prior_slot, &rp,
                                              b->ops.handoff_copy, b->ops.handoff_ctx) != 0) {
                invalidate_prepped(b);
                b->faulted = 1;
                *why = "step1 post-step compressor tail write-through failed (terminal)";
                return -1;
            }
            if (r == 0) prior_next = rp;
        }
    }
    res->prior_slot_next = prior_next;
    ow->seq_len = res->seq_len_next;
    b->write_through_rows += res->accepted;
    b->step_epoch = want_epoch;
    b->out_slot ^= 1u;
    if (b->rot_mode == STEP1_ROT_PROBE && b->rot_probe_step < STEP1_ROT_PROBE_STEPS)
        b->rot_probe_step++;
    b->steps_run++;
    return 0;
}
