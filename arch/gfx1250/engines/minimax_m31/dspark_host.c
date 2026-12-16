/* Host-side T2 DSpark speculative decode controller for minimax_m31. */
#include "dspark_host.h"

static void dspark_copy_bytes(void *dst, const void *src, uint32_t n) {
    uint8_t *d = (uint8_t *)dst;
    const uint8_t *s = (const uint8_t *)src;
    for (uint32_t i = 0; i < n; ++i)
        d[i] = s[i];
}

static void dspark_zero_bytes(void *dst, uint32_t n) {
    uint8_t *d = (uint8_t *)dst;
    for (uint32_t i = 0; i < n; ++i)
        d[i] = 0;
}

void dspark_state_init(DsparkState *st, uint32_t max_seq, uint32_t eos_token, uint32_t poll_limit) {
    dspark_zero_bytes(st, (uint32_t)sizeof(*st));
    st->max_seq = max_seq;
    st->eos_token = eos_token;
    st->poll_limit = poll_limit ? poll_limit : DSPARK_DEFAULT_POLL_LIMIT;
}

void dspark_state_reset(DsparkState *st) {
    st->ring_valid = 0;
    st->pending_ctx_start = 0;
    st->pending_ctx_count = 0;
}

void dspark_on_prefill_done(DsparkState *st, uint32_t prefix_hit, uint32_t prompt_len) {
    /* If prefix jumped backwards past our draft ring progress, reset ring and re-project.
     * Otherwise resume from ring_valid (never skip [ring_valid .. prefix_hit) on warm hits). */
    uint32_t start;
    if (prefix_hit < st->ring_valid) {
        st->ring_valid = 0;
        start = 0;
    } else {
        start = st->ring_valid;
    }
    if (prompt_len <= start) {
        st->pending_ctx_start = prompt_len;
        st->pending_ctx_count = 0;
        return;
    }
    uint32_t count = prompt_len - start;
    /* Keep at most DSPARK_WINDOW (4096) newest rows so one writer owns each ring slot. */
    if (count > DSPARK_WINDOW) {
        start = prompt_len - DSPARK_WINDOW;
        count = DSPARK_WINDOW;
    }
    st->pending_ctx_start = start;
    st->pending_ctx_count = count;
}

void dspark_pack_fc_dispatch(DsparkDispatch *out, const DsparkFcKernarg *ka) {
    dspark_zero_bytes(out, (uint32_t)sizeof(*out));
    uint32_t m_tiles = (ka->M + 15u) >> 4;
    uint32_t n_tiles = (ka->N + 63u) >> 6;
    out->kind = DSPARK_KERN_FC_BF16;
    out->grid_x = m_tiles * n_tiles * 128u;
    out->block_x = 128u;
    out->lds_bytes = 0u;
    out->ka_size = (uint32_t)sizeof(*ka);
    dspark_copy_bytes(out->ka, ka, (uint32_t)sizeof(*ka));
}

void dspark_pack_rope_ring_dispatch(DsparkDispatch *out, const DsparkRopeRingKernarg *ka) {
    dspark_zero_bytes(out, (uint32_t)sizeof(*out));
    uint32_t total_heads = (ka->flags == 0u) ? ka->n_kv : (ka->n_q + ka->n_kv);
    out->kind = DSPARK_KERN_ROPE_RING;
    out->grid_x = ka->M * total_heads * 32u;
    out->block_x = 32u;
    out->lds_bytes = 0u;
    out->ka_size = (uint32_t)sizeof(*ka);
    dspark_copy_bytes(out->ka, ka, (uint32_t)sizeof(*ka));
}

void dspark_pack_attn_dispatch(DsparkDispatch *out, const DsparkAttnKernarg *ka) {
    dspark_zero_bytes(out, (uint32_t)sizeof(*out));
    uint32_t splits = ka->n_splits ? ka->n_splits : 1u;
    out->kind = DSPARK_KERN_ATTN_4096;
    out->grid_x = ka->M * ka->n_q * splits * 32u;
    out->block_x = 32u;
    out->lds_bytes = 0u;
    out->ka_size = (uint32_t)sizeof(*ka);
    dspark_copy_bytes(out->ka, ka, (uint32_t)sizeof(*ka));
}

void dspark_pack_markov_dispatch(DsparkDispatch *out, const DsparkState *st, DsparkMarkovKernarg *ka) {
    dspark_zero_bytes(out, (uint32_t)sizeof(*out));
    if (st) {
        ka->cur_slot_idx = st->call_idx % DSPARK_LAMPORT_SLOTS;
        ka->clr_slot_idx = (st->call_idx + DSPARK_LAMPORT_SLOTS - 1u) % DSPARK_LAMPORT_SLOTS;
        if (ka->poll_limit == 0u)
            ka->poll_limit = st->poll_limit;
    }
    uint32_t n_wgs = ka->n_wgs ? ka->n_wgs : 1u;
    ka->n_wgs = n_wgs;
    out->kind = DSPARK_KERN_MARKOV_CONF;
    out->grid_x = n_wgs * 128u;
    out->block_x = 128u;
    out->lds_bytes = 2048u;
    out->ka_size = (uint32_t)sizeof(*ka);
    dspark_copy_bytes(out->ka, ka, (uint32_t)sizeof(*ka));
}

void dspark_pack_mxfp8_linear_dispatch(DsparkDispatch *out, const DsparkMxfp8LinearKernarg *ka) {
    dspark_zero_bytes(out, (uint32_t)sizeof(*out));
    uint32_t m_tiles = (ka->M + 63u) >> 6;
    out->kind = DSPARK_KERN_MXFP8_LINEAR;
    out->grid_x = m_tiles * ka->total_n_tiles * 128u;
    out->block_x = 128u;
    out->lds_bytes = 6400u;
    out->ka_size = (uint32_t)sizeof(*ka);
    dspark_copy_bytes(out->ka, ka, (uint32_t)sizeof(*ka));
}

void dspark_pack_mxfp8_swiglu_dispatch(DsparkDispatch *out, const DsparkMxfp8SwigluKernarg *ka) {
    dspark_zero_bytes(out, (uint32_t)sizeof(*out));
    uint32_t m_tiles = (ka->M + 63u) >> 6;
    uint32_t n_tiles = (ka->N + 63u) >> 6;
    out->kind = DSPARK_KERN_MXFP8_SWIGLU;
    out->grid_x = m_tiles * n_tiles * 128u;
    out->block_x = 128u;
    out->lds_bytes = 6400u;
    out->ka_size = (uint32_t)sizeof(*ka);
    dspark_copy_bytes(out->ka, ka, (uint32_t)sizeof(*ka));
}

void dspark_verify_accept_and_rollback(
    DsparkState *st,
    const uint32_t draft_tokens[7],
    const uint32_t target_argmax[8],
    uint32_t base_pos,
    uint32_t *seq_valid_io,
    DsparkVerifyResult *res) {
    dspark_zero_bytes(res, (uint32_t)sizeof(*res));

    /* Exact greedy verification:
     * target_argmax[i] is the target prediction after position (base_pos + i).
     * Compare target_argmax[0..6] against draft_tokens[0..6]; emit target_argmax[tau]
     * as recovery (tau < 7) or bonus (tau == 7).
     */
    uint32_t tau = 0u;
    for (uint32_t i = 0u; i < DSPARK_K; ++i) {
        uint32_t t_tok = target_argmax[i];
        res->emitted_tokens[i] = t_tok;
        if (t_tok == draft_tokens[i]) {
            tau++;
        } else {
            break;
        }
    }
    if (tau == DSPARK_K) {
        res->emitted_tokens[DSPARK_K] = target_argmax[DSPARK_K];
    }

    uint32_t emitted = tau + 1u;
    uint32_t new_valid = base_pos + emitted;
    uint32_t verify_last_pos = base_pos + DSPARK_K; /* base_pos + 7 */
    uint32_t accepted_last_pos = base_pos + tau;    /* last accepted written KV slot */

    uint32_t verify_blk = verify_last_pos / DSPARK_KV_BLOCK_SIZE;
    uint32_t accepted_blk = accepted_last_pos / DSPARK_KV_BLOCK_SIZE;

    res->accepted = tau;
    res->emitted_count = emitted;
    res->new_valid = new_valid;
    res->rollback_tokens = DSPARK_K - tau;
    res->rolled_back_block = (verify_blk > accepted_blk) ? 1u : 0u;
    res->rolled_back_block_id = res->rolled_back_block ? (accepted_blk + 1u) : 0u;
    /* Only accepted positions [base_pos .. base_pos + tau] enter draft ring KV on the next round. */
    res->next_ctx_start = base_pos;
    res->next_ctx_count = emitted;
    res->used_fallback = 0u;

    *seq_valid_io = new_valid;
    st->pending_ctx_start = base_pos;
    st->pending_ctx_count = emitted;
    st->draft_rounds++;
    st->total_proposed += DSPARK_K;
    st->total_accepted += tau;
    st->total_emitted += emitted;
    if (res->rollback_tokens > 0u)
        st->total_rollbacks++;
    if (res->rolled_back_block)
        st->block_rollbacks++;
}

void dspark_decode_step(
    DsparkState *st,
    const DsparkBackendOps *ops,
    void *ctx,
    uint32_t anchor_token,
    uint32_t *seq_valid_io,
    uint32_t max_emit,
    DsparkVerifyResult *res) {
    dspark_zero_bytes(res, (uint32_t)sizeof(*res));
    uint32_t base_pos = *seq_valid_io;

    /* Fall back to 1-token decode if <= 1 token remains or 8-row verify would exceed max_seq. */
    if (max_emit < 2u || (st->max_seq > 0u && base_pos + DSPARK_VERIFY_ROWS > st->max_seq)) {
        uint32_t tok = ops->forward_one(ctx, anchor_token, base_pos);
        res->emitted_count = 1u;
        res->emitted_tokens[0] = tok;
        res->new_valid = base_pos + 1u;
        res->used_fallback = 1u;
        *seq_valid_io = res->new_valid;
        st->total_emitted += 1u;
        return;
    }

    uint32_t draft_tokens[DSPARK_K];
    float draft_conf[DSPARK_K];
    uint32_t timeout_rec[4] = {0u, 0u, 0u, 0u};
    uint32_t cur_slot = st->call_idx % DSPARK_LAMPORT_SLOTS;
    uint32_t clr_slot = (st->call_idx + DSPARK_LAMPORT_SLOTS - 1u) % DSPARK_LAMPORT_SLOTS;
    st->call_idx++;

    int rc = ops->draft_7(
        ctx,
        anchor_token,
        st->pending_ctx_start,
        st->pending_ctx_count,
        base_pos,
        cur_slot,
        clr_slot,
        st->poll_limit,
        draft_tokens,
        draft_conf,
        timeout_rec);

    /* Advance ring_valid for the accepted context rows projected during draft_7. */
    if (rc == 0 && timeout_rec[0] == 0u && st->pending_ctx_count > 0u) {
        st->ring_valid = st->pending_ctx_start + st->pending_ctx_count;
    }

    /* Bounded-poll timeout or draft error -> clean 1-token fallback, zero hang! */
    if (rc != 0 || timeout_rec[0] != 0u) {
        for (uint32_t i = 0u; i < 4u; ++i)
            st->last_timeout[i] = timeout_rec[i];
        st->markov_timeouts++;
        uint32_t tok = ops->forward_one(ctx, anchor_token, base_pos);
        res->emitted_count = 1u;
        res->emitted_tokens[0] = tok;
        res->new_valid = base_pos + 1u;
        res->used_fallback = 1u;
        *seq_valid_io = res->new_valid;
        st->pending_ctx_start = base_pos;
        st->pending_ctx_count = 1u;
        st->total_emitted += 1u;
        return;
    }

    uint32_t verify_tokens[DSPARK_VERIFY_ROWS];
    verify_tokens[0] = anchor_token;
    for (uint32_t i = 0u; i < DSPARK_K; ++i)
        verify_tokens[1u + i] = draft_tokens[i];

    uint32_t target_argmax[DSPARK_VERIFY_ROWS];
    if (ops->verify_8(ctx, verify_tokens, base_pos, target_argmax) != 0) {
        uint32_t tok = ops->forward_one(ctx, anchor_token, base_pos);
        res->emitted_count = 1u;
        res->emitted_tokens[0] = tok;
        res->new_valid = base_pos + 1u;
        res->used_fallback = 1u;
        *seq_valid_io = res->new_valid;
        st->total_emitted += 1u;
        return;
    }

    dspark_verify_accept_and_rollback(st, draft_tokens, target_argmax, base_pos, seq_valid_io, res);

    if (res->rollback_tokens > 0u && ops->rollback_kv) {
        ops->rollback_kv(
            ctx,
            res->new_valid,
            base_pos + DSPARK_VERIFY_ROWS,
            res->rolled_back_block,
            res->rolled_back_block_id);
    }
}

uint32_t dspark_run_greedy_decode(
    DsparkState *st,
    const DsparkBackendOps *ops,
    void *ctx,
    uint32_t first_token,
    uint32_t *cached_tokens,
    uint32_t *seq_valid_io,
    uint32_t max_tokens,
    int ignore_eos,
    uint32_t *out_tokens) {
    if (max_tokens == 0u)
        return 0u;

    uint32_t sent = 0u;
    uint32_t next = first_token;

    /* Emit token 0 (produced by prefill). */
    out_tokens[sent++] = next;
    if (sent == max_tokens || (next == st->eos_token && !ignore_eos))
        return sent;

    while (sent < max_tokens) {
        uint32_t base_pos = *seq_valid_io;
        uint32_t remaining = max_tokens - sent;
        DsparkVerifyResult res;
        dspark_decode_step(st, ops, ctx, next, seq_valid_io, remaining, &res);

        /* Record accepted anchor + draft tokens in cached_tokens[] for prefix reuse. */
        cached_tokens[base_pos] = next;
        for (uint32_t i = 0u; i + 1u < res.emitted_count; ++i)
            cached_tokens[base_pos + 1u + i] = res.emitted_tokens[i];

        uint32_t stop_hit = 0u;
        for (uint32_t i = 0u; i < res.emitted_count && sent < max_tokens; ++i) {
            uint32_t tok = res.emitted_tokens[i];
            out_tokens[sent++] = tok;
            next = tok;
            if (tok == st->eos_token && !ignore_eos) {
                /* Trim seq_valid to exact EOS position if EOS occurred mid-block. */
                uint32_t eos_valid = base_pos + i + 1u;
                if (eos_valid < *seq_valid_io) {
                    uint32_t old_v = *seq_valid_io;
                    uint32_t blk_crossed = ((old_v - 1u) / DSPARK_KV_BLOCK_SIZE) >
                                           ((eos_valid - 1u) / DSPARK_KV_BLOCK_SIZE);
                    *seq_valid_io = eos_valid;
                    if (ops->rollback_kv) {
                        ops->rollback_kv(
                            ctx, eos_valid, old_v, blk_crossed,
                            blk_crossed ? (((eos_valid - 1u) / DSPARK_KV_BLOCK_SIZE) + 1u) : 0u);
                    }
                }
                stop_hit = 1u;
                break;
            }
        }
        if (stop_hit)
            break;
    }
    return sent;
}
