/* Host-side T2 DSpark speculative decode controller for minimax_m31.
 *
 * Freestanding C (no libc dependencies) so it links directly into minimax_m31_kfd
 * and also compiles as a shared library for ROCjitsu emulator verification.
 *
 * Matches the B20 GPU kernel ABIs:
 *   - k_dspark_fc_bf16.bin     (64 B kernarg)
 *   - k_dspark_rope_ring.bin   (112 B kernarg, single-writer ring guard)
 *   - k_dspark_attn_4096.bin   (96 B kernarg, non-causal 4096-window GQA)
 *   - k_dspark_markov_conf.bin (160 B kernarg, bounded Lamport poll + timeout_rec)
 * And B18 OCP MXFP8 GEMM ABIs:
 *   - k_gemm_mxfp8_bf16.bin    (48 B kernarg)
 *   - k_gemm_mxfp8_swiglu.bin  (72 B kernarg)
 */
#ifndef MINIMAX_DSPARK_HOST_H
#define MINIMAX_DSPARK_HOST_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    DSPARK_K = 7,
    DSPARK_VERIFY_ROWS = 8,
    DSPARK_LAYERS = 5,
    DSPARK_WINDOW = 4096,
    DSPARK_RING_MASK = 4095,
    DSPARK_AUX_RING_SLOTS = 16384,
    DSPARK_AUX_RING_MASK = 16383,
    DSPARK_NOISE_TOKEN = 200058,
    DSPARK_KV_BLOCK_SIZE = 128,
    DSPARK_LAMPORT_SLOTS = 3,
    DSPARK_DEFAULT_POLL_LIMIT = 98304,
};

enum DsparkKernelKind {
    DSPARK_KERN_FC_BF16 = 0,
    DSPARK_KERN_ROPE_RING = 1,
    DSPARK_KERN_ATTN_4096 = 2,
    DSPARK_KERN_MARKOV_CONF = 3,
    DSPARK_KERN_MXFP8_LINEAR = 4,
    DSPARK_KERN_MXFP8_SWIGLU = 5,
};

typedef struct __attribute__((packed)) {
    uint64_t y_ptr;
    uint64_t w_ptr;
    uint64_t x_ptr;
    uint32_t M;
    uint32_t N;
    uint32_t K;
    uint32_t y_stride_b;
    uint32_t w_stride_b;
    uint32_t x_stride_b;
    uint32_t flags; /* bit 0: 0 = BF16 out (fc), 1 = FP32 out (lm_head) */
    uint32_t reserved;
    uint64_t reserved2;
} DsparkFcKernarg;

typedef struct __attribute__((packed)) {
    uint64_t q_out_ptr;
    uint64_t k_out_ptr;
    uint64_t v_out_ptr;
    uint64_t q_in_ptr;
    uint64_t k_in_ptr;
    uint64_t v_in_ptr;
    uint64_t q_norm_w_ptr;
    uint64_t k_norm_w_ptr;
    uint64_t cos_tab_ptr;
    uint64_t sin_tab_ptr;
    uint64_t pos_ptr;
    uint32_t M;
    uint32_t n_q;
    uint32_t n_kv;
    uint32_t ring_mask;
    uint32_t flags; /* 0 = ctx KV ring update, 1 = query Q+K prep */
    uint32_t reserved;
} DsparkRopeRingKernarg;

typedef struct __attribute__((packed)) {
    uint64_t out_ptr;
    uint64_t q_ptr;
    uint64_t k_ring_ptr;
    uint64_t v_ring_ptr;
    uint64_t k_q_ptr;
    uint64_t v_q_ptr;
    uint32_t M;
    uint32_t n_q;
    uint32_t n_kv;
    uint32_t ctx_len;
    uint32_t query_start_pos;
    uint32_t window;
    uint32_t ring_mask;
    uint32_t n_splits;
    uint64_t partials_ptr;
    uint64_t reserved3;
} DsparkAttnKernarg;

typedef struct __attribute__((packed)) {
    uint64_t draft_tokens_ptr;
    uint64_t conf_probs_ptr;
    uint64_t base_logits_ptr;
    uint64_t markov_w1_ptr;
    uint64_t markov_w2_ptr;
    uint64_t head_hidden_ptr;
    uint64_t conf_w_ptr;
    uint64_t conf_b_ptr;
    uint64_t inbox_p0;
    uint64_t inbox_p1;
    uint64_t inbox_p2;
    uint64_t inbox_p3;
    uint64_t wg_sync_ptr;
    uint64_t timeout_rec_ptr;
    uint32_t K;
    uint32_t V_local;
    uint32_t vocab_base;
    uint32_t H;
    uint32_t last_token;
    uint32_t my_rank;
    uint32_t tp_size;
    uint32_t n_wgs;
    uint32_t cur_slot_idx;
    uint32_t clr_slot_idx;
    uint32_t poll_limit;
    uint32_t reserved;
} DsparkMarkovKernarg;

typedef struct __attribute__((packed)) {
    uint64_t y_ptr;
    uint64_t w_ptr;
    uint64_t s_ptr;
    uint32_t N;
    uint32_t y_stride_b;
} DsparkMxfp8ProjDesc;

typedef struct __attribute__((packed)) {
    uint64_t projs_ptr;
    uint64_t x_ptr;
    uint32_t M;
    uint32_t K;
    uint32_t x_stride_b;
    uint32_t n_projs;
    uint32_t total_n_tiles;
    uint32_t flags;
    uint64_t reserved;
} DsparkMxfp8LinearKernarg;

_Static_assert(sizeof(DsparkMxfp8ProjDesc) == 32, "DsparkMxfp8ProjDesc size mismatch");

typedef struct __attribute__((packed)) {
    uint64_t out_ptr;
    uint64_t wg_ptr;
    uint64_t sg_ptr;
    uint64_t wu_ptr;
    uint64_t su_ptr;
    uint64_t x_ptr;
    uint32_t M;
    uint32_t N;
    uint32_t K;
    uint32_t out_stride_b;
    uint32_t x_stride_b;
    uint32_t reserved;
} DsparkMxfp8SwigluKernarg;

_Static_assert(sizeof(DsparkFcKernarg) == 64, "DsparkFcKernarg size mismatch");
_Static_assert(sizeof(DsparkRopeRingKernarg) == 112, "DsparkRopeRingKernarg size mismatch");
_Static_assert(sizeof(DsparkAttnKernarg) == 96, "DsparkAttnKernarg size mismatch");
_Static_assert(sizeof(DsparkMarkovKernarg) == 160, "DsparkMarkovKernarg size mismatch");
_Static_assert(sizeof(DsparkMxfp8LinearKernarg) == 48, "DsparkMxfp8LinearKernarg size mismatch");
_Static_assert(sizeof(DsparkMxfp8SwigluKernarg) == 72, "DsparkMxfp8SwigluKernarg size mismatch");

typedef struct {
    uint32_t kind;
    uint32_t grid_x;
    uint32_t block_x;
    uint32_t lds_bytes;
    uint32_t ka_size;
    uint8_t ka[160];
} DsparkDispatch;

typedef struct {
    uint32_t ring_valid;        /* accepted logical context tokens projected into draft ring */
    uint32_t pending_ctx_start; /* first logical pos awaiting draft context KV projection */
    uint32_t pending_ctx_count; /* count of accepted rows awaiting draft ctx projection (<= 4096) */
    uint32_t call_idx;          /* monotonic Lamport call counter for 3-slot inbox rotation */
    uint32_t poll_limit;        /* bounded poll iterations for Markov Lamport waits */
    uint32_t eos_token;         /* EOS token ID (200020) */
    uint32_t max_seq;           /* max sequence length (1048576 in SPX) */
    uint32_t last_timeout[4];   /* last timeout_rec {flag, rank, step, stage} */
    uint64_t draft_rounds;
    uint64_t total_proposed;
    uint64_t total_accepted;
    uint64_t total_emitted;
    uint64_t total_rollbacks;
    uint64_t block_rollbacks;
    uint64_t markov_timeouts;
    /* Opt-in synthetic acceptance (OFF by default; benchmarking only). */
    uint32_t synthetic_enabled;
    float synthetic_al;
    float synthetic_rates[DSPARK_K];
    uint64_t synthetic_seed;
    uint64_t synthetic_req_idx;
} DsparkState;

typedef struct {
    uint32_t accepted;             /* tau in 0..7 */
    uint32_t emitted_count;        /* tau + 1 in 1..8 (or 1 on fallback) */
    uint32_t emitted_tokens[8];    /* d_0..d_{tau-1} + recovery/bonus token */
    uint32_t new_valid;            /* base_pos + tau + 1 */
    uint32_t rollback_tokens;      /* 7 - tau rejected target slots */
    uint32_t rolled_back_block;    /* 1 if rejected slots crossed a 128-token block boundary */
    uint32_t rolled_back_block_id; /* block ID (> last accepted block) to discard if rolled_back_block */
    uint32_t next_ctx_start;       /* base_pos (first accepted row for next draft ctx update) */
    uint32_t next_ctx_count;       /* tau + 1 (only accepted rows enter draft ring KV) */
    uint32_t used_fallback;        /* 1 if Markov timed out and fell back to 1-token step */
} DsparkVerifyResult;

typedef struct {
    /* Execute DSpark draft kernels for K=7 tokens. Return 0 on dispatch success. */
    int (*draft_7)(
        void *ctx,
        uint32_t last_token,
        uint32_t ctx_start,
        uint32_t ctx_count,
        uint32_t query_start_pos,
        uint32_t cur_slot_idx,
        uint32_t clr_slot_idx,
        uint32_t poll_limit,
        uint32_t out_draft[7],
        float out_conf[7],
        uint32_t out_timeout[4]);

    /* Execute 8-row target verify on verify_tokens[0..7] at start_pos..start_pos+7.
     * Writes greedy argmax per row to out_target_argmax[0..7]. Return 0 on success.
     */
    int (*verify_8)(
        void *ctx,
        const uint32_t verify_tokens[8],
        uint32_t start_pos,
        uint32_t out_target_argmax[8]);

    /* Roll back target K, V, index key history, and block scores for [new_valid .. old_end). */
    void (*rollback_kv)(
        void *ctx,
        uint32_t new_valid,
        uint32_t old_end,
        uint32_t rolled_back_block,
        uint32_t block_id);

    /* Non-speculative single-token decode fallback (tail < 2 tokens or timeout). */
    uint32_t (*forward_one)(void *ctx, uint32_t token, uint32_t position);
} DsparkBackendOps;

void dspark_state_init(DsparkState *st, uint32_t max_seq, uint32_t eos_token, uint32_t poll_limit);
void dspark_state_reset(DsparkState *st);
void dspark_on_prefill_done(DsparkState *st, uint32_t prefix_hit, uint32_t prompt_len);

/* Opt-in synthetic acceptance (minimum-variance schedule + Philox4x32-10 RNG). */
float dspark_philox_rand32(uint64_t seed, uint32_t offset);
int dspark_state_set_synthetic(DsparkState *st, float target_al, uint64_t seed);
float dspark_parse_al_str(const char *s);
int dspark_parse_u64_str(const char *s, uint64_t *out);
int dspark_validate_synth_args(const char *al_str, const char *seed_str);

/* Kernel dispatch packers (validate alignment, grid, block, and Lamport slots). */
void dspark_pack_fc_dispatch(DsparkDispatch *out, const DsparkFcKernarg *ka);
void dspark_pack_rope_ring_dispatch(DsparkDispatch *out, const DsparkRopeRingKernarg *ka);
void dspark_pack_attn_dispatch(DsparkDispatch *out, const DsparkAttnKernarg *ka);
void dspark_pack_markov_dispatch(DsparkDispatch *out, const DsparkState *st, DsparkMarkovKernarg *ka);
void dspark_pack_mxfp8_linear_dispatch(DsparkDispatch *out, const DsparkMxfp8LinearKernarg *ka);
void dspark_pack_mxfp8_swiglu_dispatch(DsparkDispatch *out, const DsparkMxfp8SwigluKernarg *ka);

/* Greedy verification, O(1) KV/index/score rollback calculation, and ring state update. */
void dspark_verify_accept_and_rollback(
    DsparkState *st,
    const uint32_t draft_tokens[7],
    const uint32_t target_argmax[8],
    uint32_t base_pos,
    uint32_t *seq_valid_io,
    DsparkVerifyResult *res);

/* One complete speculative decode step (draft -> 8-row verify -> accept + rollback),
 * automatically falling back to forward_one on tail or bounded-poll timeout.
 */
void dspark_decode_step(
    DsparkState *st,
    const DsparkBackendOps *ops,
    void *ctx,
    uint32_t anchor_token,
    uint32_t *seq_valid_io,
    uint32_t max_emit,
    DsparkVerifyResult *res);

/* Complete greedy decode driver compatible with serve_c1.c (emits into out_tokens). */
uint32_t dspark_run_greedy_decode(
    DsparkState *st,
    const DsparkBackendOps *ops,
    void *ctx,
    uint32_t first_token,
    uint32_t *cached_tokens,
    uint32_t *seq_valid_io,
    uint32_t max_tokens,
    int ignore_eos,
    uint32_t *out_tokens);

#ifdef __cplusplus
}
#endif

#endif /* MINIMAX_DSPARK_HOST_H */
