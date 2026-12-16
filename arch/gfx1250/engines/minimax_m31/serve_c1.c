// Single-request loopback backend for serving/openai_proxy.py. The engine owns
// all KFD queues and keeps the previous sequence's actual KV entries resident.
#include "plasm_serve.h"
#ifdef MM_DSPARK
#include "dspark_host.h"
#endif

#ifdef MM_SPX_TP4
#define MAX_SEQ 1048576
#else
#define MAX_SEQ 2048
#endif
#define STR1(x) #x
#define STR(x) STR1(x)
enum { RX = 65536 + 8 * MAX_SEQ, VOCAB = 200064, EOS = 200020 };
extern unsigned forward_prompt(const unsigned *ids, unsigned start);
extern unsigned forward_one_token(unsigned token, unsigned position);
#ifdef MM_DSPARK
extern int forward_dspark_draft_7(
    uint32_t last_token, uint32_t ctx_start, uint32_t ctx_count, uint32_t query_start_pos,
    uint32_t cur_slot_idx, uint32_t clr_slot_idx, uint32_t poll_limit,
    uint32_t out_draft[7], float out_conf[7], uint32_t out_timeout[4]);
extern int forward_verify_8(const uint32_t verify_tokens[8], uint32_t start_pos, uint32_t out_argmax[8]);
extern void rollback_kv_cache(
    uint32_t new_valid, uint32_t old_end, uint32_t rolled_back_block, uint32_t block_id);
extern const char *g_dspark_synth_al_str;
extern const char *g_dspark_synth_seed_str;

static DsparkState g_dspark;
static int g_dspark_ready;

static void serve_dspark_ensure_init(void) {
    if (g_dspark_ready)
        return;
    dspark_state_init(&g_dspark, MAX_SEQ, EOS, DSPARK_DEFAULT_POLL_LIMIT);
    if (g_dspark_synth_al_str) {
        float al = dspark_parse_al_str(g_dspark_synth_al_str);
        uint64_t seed = 0u;
        if (g_dspark_synth_seed_str)
            dspark_parse_u64_str(g_dspark_synth_seed_str, &seed);
        if (al > 0.0f && dspark_state_set_synthetic(&g_dspark, al, seed) == 0) {
            char msg[192];
            char *q = msg;
            const char *p0 = "[serve_c1] SYNTHETIC ACCEPTANCE active (K=7, target_al=";
            while (*p0) *q++ = *p0++;
            const char *p1 = g_dspark_synth_al_str;
            while (*p1 && (q - msg) < 170) *q++ = *p1++;
            const char *p2 = ")\n";
            while (*p2) *q++ = *p2++;
            plasm_http_write_all(1, msg, (unsigned)(q - msg));
        }
    }
    g_dspark_ready = 1;
}

static int serve_dspark_draft_cb(
    void *ctx, uint32_t last_token, uint32_t ctx_start, uint32_t ctx_count, uint32_t query_start_pos,
    uint32_t cur_slot_idx, uint32_t clr_slot_idx, uint32_t poll_limit,
    uint32_t out_draft[7], float out_conf[7], uint32_t out_timeout[4]) {
    (void)ctx;
    return forward_dspark_draft_7(
        last_token, ctx_start, ctx_count, query_start_pos,
        cur_slot_idx, clr_slot_idx, poll_limit, out_draft, out_conf, out_timeout);
}

static int serve_dspark_verify_cb(
    void *ctx, const uint32_t verify_tokens[8], uint32_t start_pos, uint32_t out_argmax[8]) {
    (void)ctx;
    return forward_verify_8(verify_tokens, start_pos, out_argmax);
}

static void serve_dspark_rollback_cb(
    void *ctx, uint32_t new_valid, uint32_t old_end, uint32_t rolled_back_block, uint32_t block_id) {
    (void)ctx;
    rollback_kv_cache(new_valid, old_end, rolled_back_block, block_id);
}

static uint32_t serve_dspark_fwd1_cb(void *ctx, uint32_t token, uint32_t position) {
    (void)ctx;
    return forward_one_token(token, position);
}

static const DsparkBackendOps g_dspark_ops = {
    serve_dspark_draft_cb,
    serve_dspark_verify_cb,
    serve_dspark_rollback_cb,
    serve_dspark_fwd1_cb,
};
#endif
extern unsigned g_n_prompt, g_decode_steps;
extern uint64_t g_durations[5];
#if defined(MM_SPX_TP4) && defined(MM_BF16_ACT)
extern uint32_t g_max_concurrency;
extern int serve_t4(unsigned port, unsigned max_seq, unsigned vocab, unsigned eos);
#endif

static char rx[RX + 1];
static unsigned prompt[MAX_SEQ], cached[MAX_SEQ], valid;

static uint64_t now_ns(void) {
    long ts[2];
    long ret;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(228), "D"(1), "S"(ts) : "rcx", "r11", "memory");
    return ret == 0 ? ts[0] * 1000000000UL + ts[1] : 0;
}

static char *str(char *p, const char *s) {
    while (*s)
        *p++ = *s++;
    return p;
}

static char *num(char *p, uint64_t x) {
    if (x >= 10)
        p = num(p, x / 10);
    *p++ = '0' + x % 10;
    return p;
}

static int send_bytes(int fd, char *p, unsigned n) {
    while (n) {
        // MSG_NOSIGNAL keeps client disconnects from killing the resident engine.
        register long flags __asm__("r10") = 0x4000;
        register long addr __asm__("r8") = 0;
        register long len __asm__("r9") = 0;
        long r;
        __asm__ volatile("syscall"
                         : "=a"(r)
                         : "a"(44), "D"(fd), "S"(p), "d"(n), "r"(flags), "r"(addr), "r"(len)
                         : "rcx", "r11", "memory");
        if (r == -4)
            continue;
        if (r <= 0)
            return 0;
        p += r;
        n -= r;
    }
    return 1;
}

#define SEND(fd, s) send_bytes(fd, s, sizeof(s) - 1)
#define REPLY(fd, status, data)                                                                    \
    SEND(fd, "HTTP/1.1 " status                                                                    \
             "\r\nConnection: close\r\nContent-Type: application/json\r\n\r\n" data)

static int consume(char **p, const char *s) {
    char *q = *p;
    while (*s)
        if (*q++ != *s++)
            return 0;
    *p = q;
    return 1;
}

static void ws(char **p) {
    while (**p == ' ' || **p == '\n' || **p == '\t' || **p == '\r')
        ++*p;
}

static int integer(char **p, unsigned *v) {
    ws(p);
    if (**p < '0' || **p > '9')
        return 0;
    *v = 0;
    do {
        if (*v > 10000000)
            return 0;
        *v = *v * 10 + (*(*p)++ - '0');
    } while (**p >= '0' && **p <= '9');
    return 1;
}

static int string_value(char **p) {
    if (!consume(p, "\""))
        return 0;
    while (**p && **p != '"') {
        if (**p == '\\' && !*++*p)
            return 0;
        ++*p;
    }
    return consume(p, "\"");
}

// This private endpoint accepts only the token-ID request shape of the proxy.
// Reject unsupported sampling, overlong contexts and unknown fields explicitly.
static int parse(char *p, unsigned *max, int *ignore) {
    ws(&p);
    if (!consume(&p, "{"))
        return 400;
    unsigned n = 0;
    for (;;) {
        ws(&p);
        char *key = p;
        if (!string_value(&p))
            return 400;
        ws(&p);
        if (!consume(&p, ":"))
            return 400;
        ws(&p);
        if (consume(&key, "\"prompt_token_ids\"")) {
            if (n || !consume(&p, "["))
                return 400;
            do {
                if (n >= MAX_SEQ)
                    return 413;
                if (!integer(&p, &prompt[n]) || prompt[n] >= VOCAB)
                    return 400;
                n++;
                ws(&p);
            } while (consume(&p, ","));
            if (!consume(&p, "]"))
                return 400;
        } else if (consume(&key, "\"max_tokens\"")) {
            if (!integer(&p, max) || !*max)
                return 400;
        } else if (consume(&key, "\"ignore_eos\"")) {
            *ignore = consume(&p, "true");
            if (!*ignore && !consume(&p, "false"))
                return 400;
        } else if (consume(&key, "\"stream\"")) {
            if (!consume(&p, "true"))
                return 400;
        } else if (consume(&key, "\"model\"")) {
            if (!string_value(&p))
                return 400;
        } else if (consume(&key, "\"temperature\"")) {
            if (!consume(&p, "0"))
                return 400;
            if (consume(&p, ".0"))
                while (*p == '0')
                    ++p;
        } else {
            return 400;
        }
        ws(&p);
        if (consume(&p, "}"))
            break;
        if (!consume(&p, ","))
            return 400;
    }
    ws(&p);
    if (*p || !n)
        return 400;
    if (*max > MAX_SEQ - n)
        return 413;
    g_n_prompt = n;
    return 0;
}

static void run(int fd, unsigned max, int ignore) {
    char buf[512];
    unsigned hit = 0;
    // Recompute the last prompt token for logits even on a complete cache hit.
    while (hit < valid && hit + 1 < g_n_prompt && prompt[hit] == cached[hit])
        hit++;
    char *p = str(buf, "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Type: "
                       "text/event-stream\r\nX-Plasm-Radix-Hit-Tokens: ");
    p = str(num(p, hit), "\r\n\r\n");
    if (!send_bytes(fd, buf, p - buf))
        return;
    g_decode_steps = 0;
    for (unsigned i = 0; i < 5; ++i)
        g_durations[i] = 0;
    uint64_t start = now_ns();
    for (unsigned i = hit; i < g_n_prompt; ++i)
        cached[i] = prompt[i];
    unsigned next = forward_prompt(cached, hit);
    valid = g_n_prompt;
#ifdef MM_DSPARK
    serve_dspark_ensure_init();
    if (g_dspark.synthetic_enabled)
        g_dspark.synthetic_req_idx++;
    uint64_t ds_rounds0 = g_dspark.draft_rounds;
    uint64_t ds_acc0 = g_dspark.total_accepted;
    uint64_t ds_emit0 = g_dspark.total_emitted;
    dspark_on_prefill_done(&g_dspark, hit, g_n_prompt);
#endif
    uint64_t first = now_ns();
    unsigned sent = 0;
#ifdef MM_DSPARK
    /* Send prefill token 0 first, then loop speculative 8-row verify + rollback steps. */
    if (max > 0) {
        p = str(buf, "data: {\"choices\":[{\"text\":\"");
        p = str(num(p, next), "\"}]}\n\n");
        if (send_bytes(fd, buf, p - buf)) {
            sent++;
            while (sent < max && !(next == EOS && !ignore)) {
                uint32_t base_pos = valid;
                DsparkVerifyResult vr;
                dspark_decode_step(&g_dspark, &g_dspark_ops, 0, next, &valid, max - sent, &vr);
                ++g_decode_steps;
                cached[base_pos] = next;
                for (uint32_t i = 0; i + 1u < vr.emitted_count; ++i)
                    cached[base_pos + 1u + i] = vr.emitted_tokens[i];
                uint32_t kept = 0;
                int stop = 0;
                for (uint32_t i = 0; i < vr.emitted_count && sent < max; ++i) {
                    next = vr.emitted_tokens[i];
                    p = str(buf, "data: {\"choices\":[{\"text\":\"");
                    p = str(num(p, next), "\"}]}\n\n");
                    if (!send_bytes(fd, buf, p - buf)) {
                        stop = 1;
                        break;
                    }
                    sent++;
                    kept = i + 1u;
                    if (next == EOS && !ignore) {
                        stop = 1;
                        break;
                    }
                }
                if (stop || sent >= max) {
                    uint32_t keep_v = base_pos + kept;
                    if (keep_v < valid) {
                        uint32_t old_v = valid;
                        uint32_t bc = (keep_v > 0u) &&
                                      (((old_v - 1u) / DSPARK_KV_BLOCK_SIZE) >
                                       ((keep_v - 1u) / DSPARK_KV_BLOCK_SIZE));
                        valid = keep_v;
                        g_dspark.pending_ctx_start = base_pos;
                        g_dspark.pending_ctx_count = kept;
                        rollback_kv_cache(keep_v, old_v, bc, bc ? (((keep_v - 1u) / DSPARK_KV_BLOCK_SIZE) + 1u) : 0u);
                    }
                    break;
                }
            }
        }
    }
#else
    while (sent < max) {
        p = str(buf, "data: {\"choices\":[{\"text\":\"");
        p = str(num(p, next), "\"}]}\n\n");
        if (!send_bytes(fd, buf, p - buf))
            break;
        sent++;
        if (sent == max || (next == EOS && !ignore))
            break;
        cached[valid] = next;
        ++g_decode_steps;
        next = forward_one_token(next, valid);
        valid++;
    }
#endif
    uint64_t end = now_ns();
    SEND(fd, "data: [DONE]\n\n");
    p = str(buf, "{\"prompt\":");
    p = str(num(p, g_n_prompt), ",\"cached\":");
    p = str(num(p, hit), ",\"sent\":");
    p = str(num(p, sent), ",\"prefill_ns\":");
    p = str(num(p, first - start), ",\"decode_ns\":");
    p = str(num(p, end - first), ",\"decode_steps\":");
    p = str(num(p, g_decode_steps), ",\"phase_ns\":[");
    for (unsigned i = 0; i < 5; ++i) {
        if (i)
            *p++ = ',';
        p = num(p, g_durations[i]);
    }
    p = str(p, "]");
#ifdef MM_DSPARK
    if (g_dspark.synthetic_enabled) {
        p = str(p, ",\"mode\":\"SYNTHETIC ACCEPTANCE\",\"synthetic_al\":");
        p = str(p, g_dspark_synth_al_str ? g_dspark_synth_al_str : "4.04");
        p = str(p, ",\"draft_rounds\":");
        p = num(p, g_dspark.draft_rounds - ds_rounds0);
        p = str(p, ",\"accepted_drafts\":");
        p = num(p, g_dspark.total_accepted - ds_acc0);
        p = str(p, ",\"emitted_tokens\":");
        p = num(p, g_dspark.total_emitted - ds_emit0);
    }
#endif
    p = str(p, "}\n");
    plasm_http_write_all(1, buf, p - buf);
}

static int handle(int fd) {
    unsigned used = 0, body = 0, length = 0;
    for (;;) {
        if (used >= RX)
            goto large;
        long count = plasm_sys_read(fd, rx + used, RX - used);
        if (count <= 0)
            return 0;
        unsigned prev = used;
        used += count;
        rx[used] = 0;
        if (!body) {
            for (unsigned i = prev > 3 ? prev - 3 : 0; i + 4 <= used; i++) {
                char *q = rx + i;
                if (consume(&q, "\r\n\r\n")) {
                    body = i + 4;
                    break;
                }
            }
            if (!body)
                continue;
            for (unsigned i = 0; i < body - 2; ++i) {
                if (rx[i] != '\n')
                    continue;
                char *q = rx + i + 1;
                if (consume(&q, "Content-Length:") || consume(&q, "content-length:")) {
                    if (!integer(&q, &length) || !consume(&q, "\r\n"))
                        goto bad;
                    if (length > RX - body)
                        goto large;
                }
            }
        }
        if (used >= body + length)
            break;
    }
    if (used != body + length)
        goto bad;
    for (unsigned i = 0; i < used; ++i)
        if (!rx[i])
            goto bad;
    char *path = rx;
    if (consume(&path, "GET /health ")) {
#ifdef MM_DSPARK
        if (g_dspark.synthetic_enabled) {
            REPLY(fd, "200 OK",
                  "{\"status\":\"ok\",\"max_seq\":" STR(MAX_SEQ)
                  ",\"mode\":\"SYNTHETIC ACCEPTANCE\",\"synthetic_acceptance\":true}");
        } else {
            REPLY(fd, "200 OK", "{\"status\":\"ok\",\"max_seq\":" STR(MAX_SEQ) "}");
        }
#else
        REPLY(fd, "200 OK", "{\"status\":\"ok\",\"max_seq\":" STR(MAX_SEQ) "}");
#endif
    } else if (consume(&path, "POST /flush_cache ")) {
        valid = 0;
#ifdef MM_DSPARK
        if (g_dspark_ready)
            dspark_state_reset(&g_dspark);
#endif
        REPLY(fd, "200 OK", "{}");
    } else if (consume(&path, "POST /shutdown ")) {
        REPLY(fd, "200 OK", "{}");
        return 1;
    } else if (consume(&path, "POST /v1/completions ")) {
        unsigned max = 16;
        int ignore = 0;
        int status = parse(rx + body, &max, &ignore);
        if (status == 413)
            goto large;
        if (status)
            goto bad;
        run(fd, max, ignore);
    } else {
        REPLY(fd, "404 Not Found", "{\"error\":\"unknown path\"}");
    }
    return 0;
bad:
    REPLY(fd, "400 Bad Request",
          "{\"error\":\"expected streaming prompt_token_ids and greedy decoding\"}");
    return 0;
large:
    REPLY(fd, "413 Content Too Large", "{\"error\":\"prompt and output must fit " STR(MAX_SEQ) " positions\"}");
    return 0;
}

int serve_c1(unsigned port, unsigned max_seq, unsigned vocab, unsigned eos) {
#if defined(MM_SPX_TP4) && defined(MM_BF16_ACT)
    if (g_max_concurrency > 1u)
        return serve_t4(port, max_seq, vocab, eos);
#endif
    if (max_seq != MAX_SEQ || vocab != VOCAB || eos != EOS)
        return 1;
#ifdef MM_DSPARK
    serve_dspark_ensure_init();
#endif
    int listener = plasm_http_listen_tcp(port, 0);
    int ep = plasm_sys_epoll_create1(0);
    struct __attribute__((packed)) {
        unsigned events;
        uint64_t data;
    } event = {1, 0};
    if (listener < 0 || ep < 0 || plasm_sys_epoll_ctl(ep, 1, listener, &event) < 0)
        return 1;
    int done = 0;
    while (!done) {
        int n = plasm_sys_epoll_wait(ep, &event, 1, -1);
        if (n == -4)
            continue;
        if (n < 0)
            return 1;
        int fd = plasm_sys_accept4(listener, 0, 0, 0);
        if (fd == -11 || fd == -4)
            continue;
        if (fd < 0)
            return 1;
        int one = 1;
        long timeout[2] = {15, 0};
        plasm_sys_setsockopt(fd, 6, 1, &one, sizeof(one)); // TCP_NODELAY
        plasm_sys_setsockopt(fd, 1, 20, timeout, sizeof(timeout));
        plasm_sys_setsockopt(fd, 1, 21, timeout, sizeof(timeout));
        done = handle(fd);
        plasm_sys_close(fd);
    }
    plasm_sys_close(ep);
    plasm_sys_close(listener);
    return 0;
}
