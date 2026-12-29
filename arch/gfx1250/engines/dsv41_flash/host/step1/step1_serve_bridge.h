// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Bridge between the serving core and the one-launch decode step (DSV41_STEP1=1, default off).
 *
 *   1. step1_wt_desc_build() checks the page numbers of all six rows on the host before the launch, so the copy kernel
 *      reads no page table.
 *   2. The copy kernel (step1_wt_kfd.{h,c}) runs behind the target on the same queue: barrier bit, acquire and release
 *      at SYSTEM scope. kick_and_sync waits for it.
 *   3. With the copy kernel the verdict is read from device memory (outsl_va), which must differ from the host copy (outh).
 */
#ifndef DSV41_STEP1_SERVE_BRIDGE_H
#define DSV41_STEP1_SERVE_BRIDGE_H

#include "step1_handoff.h"
#include "step1_wt_kernel.h"
#include "step1_hi_kernel.h"
#include "step1_c1.h"

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    STEP1_BR_RANKS          = 4u,
    STEP1_BR_NL             = 40u,
    STEP1_BR_NLT            = 43u,
    STEP1_BR_ILW            = C1_MAX_KEYS,
    STEP1_BR_MAX_SLOTS      = 512u,
    STEP1_BR_MAX_RING_SLOTS = 8u,
    STEP1_BR_CYC_BYTES      = 131072u,
    STEP1_BR_SS_BYTES       = STEP1_BR_NLT * 96u * 4u, /* 16,512 B */
    STEP1_BR_MBEST_N        = 40u,                     /* 40 x int64 = 320 B */
    STEP1_BR_TCOM_BYTES     = (32u + C1_GROUPS) * 8u,  /* 2,304 B */
    STEP1_BR_TCOM_EXIT_OFF  = 32u * 8u,                /* 256 B */
    STEP1_BR_LITE_BYTES     = C1_GROUPS * 4u,          /* 1,024 B */
    STEP1_BR_LITE_PAD       = 4096u,
    STEP1_BR_OUT_SLOT_WORD  = 7u,                      /* sparam[C1_OUT_SLOT_ROW][7] */
    STEP1_BR_MAX_GPU_TICKS  = 1800000000u,             /* 18.0 s at 100 MHz (in-rank timeout guard) */
    STEP1_BR_SPARAM_F32     = C1_T * 8u,
    STEP1_BR_PLAN_CAP       = C1_T,
    STEP1_BR_DGEOM_I32      = 64u,
    STEP1_BR_ROPE_DIM       = 32u
};

/* Dispatch and memory calls: kfd_mgpu_* in the server, a CPU stand-in in the tests.
 * enqueue_wt_copy (optional, step1_wt_kfd.c) enqueues step1_wt_copy_kernel for `rank` with the
 * Step1WtDesc at `wt_desc_va`. An implementation must
 *   (1) start it behind the target launch (AQL barrier=1 on the same queue, or a signal),
 *   (2) acquire at SYSTEM scope at its start (it reads the rings, outsl and the uploaded descriptor),
 *   (3) release at SYSTEM scope at its end (AQL header 0x1502, kfd_mgpu_enqueue_sys),
 *   (4) have kick_and_sync() wait for it on all 4 ranks, also when it runs on a second queue.
 * It reads the verdict from outsl_va and copies the accepted rows alone, so a draft launch may run
 * beside it. handoff_copy: see Step1CopyFn. */
typedef struct {
    int  (*enqueue_step)(void *ctx, int rank, const C1Args *args, int is_draft);
    int  (*kick_and_sync)(void *ctx);
    int  (*zero_dev)(void *ctx, int rank, uint64_t dev_va, size_t bytes);
    int  (*put_dev)(void *ctx, int rank, uint64_t dev_va, const void *src, size_t bytes);
    int  (*get_dev)(void *ctx, int rank, void *dst, uint64_t dev_va, size_t bytes);
    Step1CopyFn handoff_copy; /* must be synchronous on return (NULL => memcpy) */
    void       *handoff_ctx;
    int  (*enqueue_wt_copy)(void *ctx, int rank, uint64_t wt_desc_va); /* optional 1-launch GPU write-through */
    void       *wt_ctx;       /* context passed to enqueue_wt_copy (if NULL, ops_ctx is passed) */
    int  (*enqueue_hi_copy)(void *ctx, int rank, uint64_t hi_desc_va); /* optional 1-launch GPU handoff-in */
    void       *hi_ctx;       /* context passed to enqueue_hi_copy (if NULL, ops_ctx is passed) */
} Step1BridgeOps;

/* Per-rank device buffer pointers owned by the single-launch step (FP4 main KV).
 *
 * ALLOCATION CONTRACT (buffers not directly owned by the bridge):
 *  - hpref ([6][5120] f32 = 122,880 B in ctxtab): must be zeroed at allocation time.
 *    The target kernel zeroes its atomic-sum columns after reading them each step,
 *    so the bridge does not re-clear hpref per step.
 *  - outsl_va (C1Tp.outsl, 576 B in local VRAM): REQUIRED and must be distinct from host
 *    outh whenever ops.enqueue_wt_copy != NULL so the 46 write-through WGs read verdict
 *    from local device VRAM rather than polling host memory over PCIe. */
#if STEP1_TP == 8
/* Banked per-step device input/table VAs (bank 0 and bank 1, ~88 KB/rank coarse VRAM).
 * Bank 0 matches the top-level fields of Step1BridgeRank for full backward compatibility. */
typedef struct {
    uint64_t cnt_va;
    uint64_t ss_va;
    uint64_t tcom_va;
    uint64_t mbest_va;
    uint64_t fp_va;
    uint64_t tp_va;
    uint64_t tids_va;
    uint64_t dids_va;
    uint64_t sparam_va;
    uint64_t snap_va;
    uint64_t kmeta_va;
    uint64_t kvw_va;
    uint64_t ctx_kvw_va;
    uint64_t rpos_va;
    uint64_t ibound1_va;
    uint64_t ibound2_va;
    uint64_t cplan1_va;
    uint64_t cplan2_va;
    uint64_t wplan1_va;
    uint64_t wplan2_va;
    uint64_t ctx_rcos_va;
    uint64_t ctx_rsin_va;
    uint64_t wt_desc_va;
} Step1BankVAs;

#endif
typedef struct {
    uint64_t   recv_va;       /* fine-grained P2P receive buffer (C1_RECV_BYTES) */
    uint64_t   cnt_va;        /* handoff counters (C1_CNT_BYTES, zeroed every launch) */
    uint64_t   ss_va;         /* softmax/sync scratch (STEP1_BR_SS_BYTES, zeroed every launch) */
    uint64_t   tcom_va;       /* completion/exit timestamps (STEP1_BR_TCOM_BYTES, required) */
    uint64_t   mbest_va;      /* Markov argmax scratch (40 x int64, INT64_MIN every launch, required) */
    uint64_t   cyc_va;        /* cycle/code-end scratch (131,072 B, zeroed on init / object change) */
    uint64_t   fp_va;         /* C1Fp device table VA */
    uint64_t   tp_va;         /* C1Tp device table VA */
    uint64_t   mid8_va, qr8_va, ypart_va, y8_va; /* local TP4 scratch bases */
    uint64_t   tpep_va;       /* step epoch int32[4] VA (strictly monotonic) */
    uint64_t   tids_va;       /* [6] uint32 input tokens VA */
    uint64_t   dids_va;       /* [5] uint32 draft tokens VA */
    uint64_t   sparam_va;     /* [48][8] f32/i32 sampling params VA */
    uint64_t   snap_va;       /* [6][4] int64 Engram snapshot VA */
    uint64_t   kmeta_va;      /* [6][4] int32 window key metadata VA */
    uint64_t   kvw_va;        /* [6] int32 SWA ring write rows VA */
    uint64_t   ctx_kvw_va;    /* [6] int32 draft context ring write rows VA (required) */
    uint64_t   rpos_va;       /* [6] int64 RoPE positions VA */
    uint64_t   ibat_va;       /* [6] int32 batch IDs VA */
    uint64_t   ibound1_va;    /* [6] int32 ratio-1 visible bounds VA */
    uint64_t   ibound2_va;    /* [6] int32 ratio-2 visible bounds VA */
    uint64_t   cplan1_va;     /* [48][4] int32 ratio-1 compress plan VA */
    uint64_t   cplan2_va;     /* [48][4] int32 ratio-2 compress plan VA */
    uint64_t   wplan1_va;     /* [48][4] int32 ratio-1 write plan VA */
    uint64_t   wplan2_va;     /* [48][4] int32 ratio-2 write plan VA */
    uint64_t   slots_va;      /* [8] int32 request state slots VA */
    uint64_t   dgeom_va;      /* [64] int32 draft context geometry VA */
    uint64_t   btab_va;       /* [BCOLS] int32 page table VA for request 0 */
    uint64_t   ctx_rcos_va;   /* [6][32] f32 draft context RoPE cos VA (required when run_draft) */
    uint64_t   ctx_rsin_va;   /* [6][32] f32 draft context RoPE sin VA (required when run_draft) */
    uint64_t   mids_va;       /* [5] int32 next draft tokens VA (required when run_draft) */
    uint64_t   wt_desc_va;    /* Step1WtDesc device VRAM buffer (required if enqueue_wt_copy != NULL) */
    uint64_t   hi_desc_va;    /* Step1HiDesc device VRAM buffer (required if enqueue_hi_copy != NULL) */
    uint64_t   outsl_va;      /* device VRAM C1Outputs VA (required & != outh if enqueue_wt_copy != NULL) */
    C1Outputs *outh;          /* pinned coherent host outputs (2-slot pair, zero D2H) */
#if STEP1_TP == 8
    uint64_t   recv_low[4];   /* receive buffers of step ranks 0..3 in the address space of this rank's GPU */
#endif
    Step1RingSwa  ring_swa;   /* 43 MXFP8 flat rings [slots * 133] */
    Step1RingComp ring_comp;  /* 3 ratio-2 compressor tail rings [slots][7][512] f32 */
#if STEP1_TP == 8
    Step1BankVAs  bank[2];    /* double-buffered per-step input banks (bank[0] aliases top-level fields) */
    int           has_bank1;  /* 1 when bank[1] VAs are allocated and distinct from bank[0] */
#endif
} Step1BridgeRank;

/* Explicit ring-slot ownership record (prevents multi-owner aliasing & stale preemption reuse). */
typedef struct {
    int      valid;
    uint32_t sched_slot;
    uint64_t req_id;
    uint32_t seq_len;
} Step1RingOwner;

/* Per-request step input/output view passed from run_group(). */
typedef struct {
    uint32_t        slot;           /* scheduler request slot (0..max_reqs-1) */
    uint64_t        req_id;         /* unique request ID (Dsv41TextState.id / SvSchedReq.req_id) */
    uint32_t        seq_len;        /* committed token count before step (st->position) */
    uint32_t        n_draft;        /* must be 6 for full 6-row verify build */
    const uint32_t *draft_toks;     /* [6] anchor + 5 draft predictions */
    const uint32_t *bt_full;        /* full-KV page table for this request [n_pages] */
    uint32_t        n_pages;        /* active pages in bt_full (<= C1_BCOLS) */
    int32_t         engram_hist[3]; /* pre-step Dsv41EngramState.history[3] */
    uint32_t        prior_slot;     /* pre-step st->prior (active when seq_len odd, else NO_TAIL) */
    uint32_t        dst_prior_slot; /* request's tail slot base (st->slot_base = 4 * slot) */
    Step1PagedSwa   paged_swa[STEP1_BR_RANKS];
    Step1PagedComp  paged_comp[STEP1_BR_RANKS];
    const uint32_t *compressed_lut;
    uint32_t        vocab_size;
#if STEP1_TP == 8
    uint32_t        next_forced; /* synthetic width at seq_len + forced for overlap, 0 if unknown */
#endif
    const float    *draft_rope_cos; /* [max_pos][32] f32 (required when run_draft == 1) */
    const float    *draft_rope_sin; /* [max_pos][32] f32 (required when run_draft == 1) */
} Step1BridgeReq;

typedef struct {
    uint32_t accepted;            /* 1..6 consumed input tokens */
    uint32_t emitted[6];          /* emitted token IDs [0..accepted-1] */
    uint32_t next_draft[6];       /* next anchor + 5 draft predictions */
    uint32_t n_draft_next;        /* 6 (with draft launch) or 1 (target only) */
    int32_t  engram_hist_next[3]; /* updated Dsv41EngramState.history[3] */
    uint32_t seq_len_next;        /* seq_len + accepted */
    uint32_t prior_slot_next;     /* dst_prior_slot if seq_len_next odd, else STEP1_HO_NO_TAIL */
} Step1BridgeResult;

typedef struct {
    int             enabled;         /* 1 only if DSV41_STEP1=1 */
    int             initialized;
    int             faulted;         /* terminal fault latch (STOP, tpep, stamp/timeout, diverge, sync) */
    int             cold_clear_done; /* 1 after initial clear of both recv halves + tcom + scratch */
    int             kv4_active;      /* must be 1 (DSV41_KV4=1 prefill) */
    int             run_draft;       /* 1: launch target + draft; 0: target only */
    uint32_t        max_pos;
    uint32_t        max_reqs;
    uint32_t        num_step_slots;  /* number of ring slots in step buffer (1..8) */
    uint32_t        step_epoch;      /* strictly increasing >= 2; never reset on live buffers */
    uint32_t        out_slot;        /* toggles 0 / 1 */
    int             cyc_dirty;       /* 1: zero cyc before next launch (init or object switch) */
    float           attn_scale;      /* 1 / sqrt(head_dim) */
    Step1RingOwner  owner[STEP1_BR_MAX_RING_SLOTS]; /* explicit owner per ring slot */
    Step1BridgeRank rank[STEP1_BR_RANKS];
    Step1BridgeOps  ops;
    void           *ops_ctx;
    uint64_t        steps_run;
    uint64_t        handoffs_in;
    uint64_t        handoffs_out;
    uint64_t        write_through_rows;
    uint64_t        wt_kernel_launches; /* count of single-launch GPU write-through invocations */
    uint64_t        hi_kernel_launches; /* count of single-launch GPU handoff-in invocations */

    /* Per-rank cluster rotation (off / fixed / vote / probe), independent of fast_host. */
    int             rot_mode;           /* 0=off, 1=fixed, 2=vote, 3=probe */
    int32_t         rot[STEP1_BR_RANKS];
    int             rot_locked[STEP1_BR_RANKS];
    int             rot_votes_left[STEP1_BR_RANKS];
    int             rot_vote_counts[STEP1_BR_RANKS][4];
    int             rot_probe_step;
    uint64_t        rot_probe_best_ticks[STEP1_BR_RANKS][4];
    uint32_t        rot_probe_samples[STEP1_BR_RANKS][4];
    uint64_t        rot_changes;

    /* Fast host prep (delta btab, one-time constants, compact plan writes), independent of rot. */
    int             fast_host;          /* 0=full upload, 1=delta btab + one-time constants */
    int             const_inputs_valid;
    uint32_t        const_step_slot;
    uint32_t        const_num_slots;
    int             btab_valid;
    uint32_t        btab_slot;
    uint64_t        btab_req_id;
    uint32_t        btab_n_valid;
    uint32_t        btab_shadow[C1_BCOLS];
    int             sparam_synth_valid;
    uint32_t        sparam_synth_last[4];
    uint64_t        btab_delta_writes;
    uint64_t        btab_delta_bytes;
    uint64_t        btab_full_writes;
    /* early tokens (step1_early.h), off while early_tokens is NULL */
    int           (*early_tokens)(void *ctx, const int32_t *tok, uint32_t n);
    void           *early_ctx;
    uint32_t        early_armed, early_forced, early_vocab;   /* of the step in flight */
    uint32_t        early_n;                                  /* its tokens handed out, 0: none */
    int32_t         early_tok[6];
    uint64_t        early_steps, early_missed;
#if STEP1_TP == 8

    /* Host Step A: two-bank overlapped input preparation during draft (DSV41_STEP1_OVERLAP_PREP=1, default 0). */
    int             overlap_prep;
    uint32_t        cur_bank;
    int             bank_const_valid[2];
    int             bank_synth_valid[2];
    uint32_t        bank_synth_last[2][4];
    struct {
        int             valid;
        uint32_t        slot;
        uint64_t        req_id;
        uint32_t        seq_len;
        uint32_t        dst_prior_slot;
        uint32_t        step_slot;
        uint32_t        n_pages;
        uint32_t        vocab_size;
        uint32_t        al;
        uint32_t        forced;
        int64_t         snap[6][4];
        const float    *draft_rope_cos;
        const float    *draft_rope_sin;
        Step1PagedSwa   paged_swa[STEP1_BR_RANKS];
        Step1PagedComp  paged_comp[STEP1_BR_RANKS];
    } in_flight;
    struct {
        int             valid;
        uint32_t        bank;
        uint32_t        slot;
        uint64_t        req_id;
        uint32_t        seq_len;
        uint32_t        out_slot;
        uint32_t        dst_prior_slot;
        uint32_t        al;
        uint32_t        forced;
        uint32_t        anchor;
        int32_t         engram_hist[3];
        int             has_wt_desc;
        uint32_t        wt_pages[STEP1_BR_RANKS][STEP1_HO_MAX_ROWS];
    } prepped;
    uint64_t        overlap_preps;
    uint64_t        overlap_hits;
    uint64_t        overlap_aborts;
    uint64_t        overlap_wt_hits;
#endif
} Step1ServeBridge;

/* One look at the host copies of the step in flight. n (1..6) tokens in tok when all four ranks show the same complete
 * result, 0 when not (yet), -1 when a rank's STOP word is set or a finished result is not usable. */
#if STEP1_TP == 8
/* Speculation only. This does not check STOP, so never publish from it alone. */
int step1_bridge_preview(Step1ServeBridge *b, int32_t tok[6]);
#endif
int step1_bridge_early_look(Step1ServeBridge *b, int32_t tok[6]);
/* Between the doorbells and the wait: looks until the result is there, at most limit_ns, and hands it out once. */
void step1_bridge_early_wait(Step1ServeBridge *b, uint64_t limit_ns);
#if STEP1_TP == 8
/* Configure two-bank host input overlap during draft: 0=off (default), 1=on. */
void step1_serve_bridge_set_overlap_prep(Step1ServeBridge *b, int on);
/* Prepare next step's seq_len-dependent inputs into the inactive bank while draft executes on GPU. */
void step1_bridge_prep_early(Step1ServeBridge *b);
#endif

enum {
    STEP1_ROT_OFF   = 0,
    STEP1_ROT_FIXED = 1,
    STEP1_ROT_VOTE  = 2,
    STEP1_ROT_PROBE = 3,
    STEP1_ROT_VOTE_STEPS  = 5,
    STEP1_ROT_PROBE_STEPS = 8 /* 2 launches per rot 0..3 per rank */
};

/* Configure the cluster rotation: "0,0,0,0"|"r0,r1,r2,r3"|"vote"|"probe". */
int  step1_serve_bridge_set_rot(Step1ServeBridge *b, const char *spec, char *err, size_t err_cap);
/* Configure the fast host prep: 0=off (default), 1=on. */
void step1_serve_bridge_set_fast_host(Step1ServeBridge *b, int on);
/* Non-zero while the rotation needs lite/exit timestamps read back for voting/probing. */
int  step1_serve_bridge_needs_stamps(const Step1ServeBridge *b);
/* Classify hardware cluster split 0..7 from 256 uint32 start timestamps (-1 if any zero). */
int  step1_rot_class_from_lite(const uint32_t lite[C1_GROUPS]);

/* Parse DSV41_STEP1 env var (returns 1 strictly for "1", else 0). */
int step1_serve_env_enabled(void);

/* Pure step metadata builders (exported for direct verification against kernel layouts). */
void step1_serve_fill_kmeta(uint32_t seq_len, uint32_t n_live, uint32_t step_slot,
                            int32_t kvw_out[STEP1_HO_MAX_ROWS],
                            int32_t kmeta_out[STEP1_HO_MAX_ROWS * 4]);
void step1_serve_fill_plans(uint32_t seq_len, uint32_t n_live,
                            int32_t ibound1[STEP1_HO_MAX_ROWS],
                            int32_t ibound2[STEP1_HO_MAX_ROWS],
                            int32_t cplan1[STEP1_BR_PLAN_CAP * 4],
                            int32_t cplan2[STEP1_BR_PLAN_CAP * 4],
                            int32_t wplan1[STEP1_BR_PLAN_CAP * 4],
                            int32_t wplan2[STEP1_BR_PLAN_CAP * 4]);
void step1_serve_fill_sparam_greedy(uint32_t sp_words[STEP1_BR_SPARAM_F32], uint32_t out_slot);

/* Initialize bridge (default OFF unless enabled != 0). */
int step1_serve_bridge_init(Step1ServeBridge *b, int enabled, int kv4_active,
                            uint32_t max_reqs, uint32_t max_pos, uint32_t num_step_slots,
                            float attn_scale,
                            const Step1BridgeRank ranks[STEP1_BR_RANKS],
                            const Step1BridgeOps *ops, void *ops_ctx);

/* Mark code object changed -> forces cyc zeroing before next launch. */
void step1_serve_bridge_mark_obj_changed(Step1ServeBridge *b);

/* Query whether scheduler slot currently owns an active ring slot. */
int step1_serve_bridge_is_resident(const Step1ServeBridge *b, uint32_t slot, uint64_t req_id);

/* Admission predicate for run_group(): 1 if this group should run on the single-launch path. */
int step1_serve_bridge_can_handle(const Step1ServeBridge *b,
                                  uint32_t n_runs, uint32_t verifies, uint32_t rows,
                                  int plain, uint32_t synthetic_al,
                                  uint32_t slot, uint32_t seq_len, uint32_t n_pages);

/* Drop any ring ownership for scheduler slot with no copy (called on resume/preemption and finish_req). */
void step1_serve_bridge_drop_slot(Step1ServeBridge *b, uint32_t slot);

/* Evict a resident request if (slot, req_id, seq_len) still owns the ring.
 * Because step1_serve_bridge_step already mirrors every accepted SWA row and active odd
 * compressor tail on every step, evict performs zero redundant SWA window copies and never
 * overwrites pages of another request or of a preempted/resumed prefix. */
int step1_serve_bridge_evict(Step1ServeBridge *b, uint32_t slot, uint64_t req_id,
                             uint32_t seq_len, uint32_t dst_prior_slot, uint32_t *prior_slot_out,
                             Step1PagedSwa paged_swa[STEP1_BR_RANKS],
                             Step1PagedComp paged_comp[STEP1_BR_RANKS]);

/* Execute one 4-rank single-launch decode step (target + write-through + optional draft).
 * Uses ops.enqueue_wt_copy (1 GPU launch/rank/step) when supplied, else synchronous fallback.
 * Returns 0 ok, <0 error. */
int step1_serve_bridge_step(Step1ServeBridge *b, Step1BridgeReq *req,
                            Step1BridgeResult *res, const char **why);

#ifdef __cplusplus
}
#endif
#endif /* DSV41_STEP1_SERVE_BRIDGE_H */
