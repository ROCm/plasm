/*
 * serve_t4.c - Freestanding Zero-Libc Multi-Sequence Loopback HTTP/1.1 + SSE Server
 *
 * Drives the shared serving/ paged KV pool, radix prefix tree, and continuous-batching
 * scheduler (t4_batch.c + t4_paged_kv.o + t4_radix_tree.o + t4_scheduler.o) together
 * with the variable-M paged GPU dispatcher (t4_engine.c) over non-blocking epoll.
 *
 * Supports concurrent POST /v1/completions (streaming SSE), GET /health,
 * POST /flush_cache, POST /shutdown, client-disconnect cancellation, mixed
 * prefill+decode with --max-prefill-rows, and batched speculative drafting.
 */
#include "plasm_serve.h"
#include "t4_batch.h"
#include "t4_engine.h"

#define T4S_MAX_CONNS      32u
#define T4S_MAX_SEQ        1048576u
#define T4S_VOCAB          200064u
#define T4S_EOS            200020u
#define T4S_RX_CAP         (65536u + 8u * T4S_MAX_SEQ)
#define T4S_RADIX_NODES    16384u
#define T4S_RADIX_HASH     32768u
#define T4S_KFD_VRAM_EXEC  0xF0000001u
#define T4S_SOCK_NONBLOCK  2048

/* Globals exported by minimax_main.asm / safetensors_minimax.asm / kfd_mgpu.asm */
extern uint32_t g_max_concurrency;
extern uint32_t g_max_prefill_rows;
extern uint32_t g_max_mixed_prefill_rows;
extern uint32_t g_fused_ar_min_rows;
extern uint32_t g_kv_pool_pages_alloc;
extern uint64_t g_kv_layer_stride_b;
extern uint64_t g_kv_k_pool[4];
extern uint64_t g_kv_v_pool[4];
extern uint64_t g_kv_ik_pool[4];
extern uint64_t g_embed_tokens_vram[4];
extern uint64_t g_final_norm[4];
extern uint64_t g_lm_head[4];
#ifdef MM_DSPARK
#include "dspark_host.h"
extern uint64_t g_dspark_fc[4];
extern uint64_t g_dspark_hidden_norm[4];
extern uint64_t g_dspark_final_norm[4];
extern uint64_t g_dspark_conf_w[4];
extern uint64_t g_dspark_conf_b[4];
extern uint64_t g_dspark_markov_w1[4];
extern uint64_t g_dspark_markov_w2[4];
extern const char *g_dspark_synth_al_str;
extern const char *g_dspark_synth_seed_str;
#endif
extern const uint8_t g_t4_kcode_blob[];
extern const uint64_t g_t4_kcode_bytes;
extern const uint32_t st_expert_layout;

extern const T4LayerPtrs *st_get_layer(uint32_t gpu, uint32_t layer_idx);
extern uint64_t kfd_mgpu_alloc_vram(uint32_t gpu, uint64_t size, uint32_t flags);
extern uint64_t kfd_mgpu_alloc_vram_p2p(uint32_t gpu, uint64_t size);
extern uint64_t kfd_mgpu_alloc_shared(uint64_t size);
extern void kfd_mgpu_enqueue(uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                             uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_mgpu_enqueue_norel(uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                                   uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_mgpu_enqueue_sys(uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                                 uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_mgpu_enqueue_nobar(uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                                   uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_mgpu_enqueue_nobar_norel(uint32_t gpu, uint64_t desc_va, uint64_t kernarg_va,
                                         uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern int64_t kfd_mgpu_sync_all(void);
extern uint64_t kfd_mgpu_ib_alloc(uint32_t gpu, uint64_t bytes);
extern void kfd_mgpu_ib_begin(uint32_t gpu, uint64_t ib_va, uint32_t max_bytes);
extern uint32_t kfd_mgpu_ib_end(uint32_t gpu);
extern void kfd_mgpu_enqueue_ib(uint32_t gpu, uint64_t ib_va, uint32_t ib_dw_count);
extern int kfd_mgpu_get_fd(void);
extern void kfd_mgpu_queue_snapshot(uint32_t gpu, uint64_t *out3);

/* --- Linux KFD memory-exception event ioctl ABI --- */
#define KFD_IOC_CREATE_EVENT_NR  0xC0204B08ul
#define KFD_IOC_DESTROY_EVENT_NR 0x40084B09ul
#define KFD_IOC_WAIT_EVENTS_NR   0xC0184B0Cul
#define KFD_EVENT_TYPE_MEM       8u
#define KFD_WAIT_COMPLETE        0u

typedef struct {
    uint64_t event_page_offset;
    uint32_t event_trigger_data;
    uint32_t event_type;
    uint32_t auto_reset;
    uint32_t node_id;
    uint32_t event_id;
    uint32_t event_slot_index;
} KfdCreateEventArgs;
_Static_assert(sizeof(KfdCreateEventArgs) == 32, "KfdCreateEventArgs size");

typedef struct {
    uint32_t event_id;
    uint32_t pad;
} KfdDestroyEventArgs;
_Static_assert(sizeof(KfdDestroyEventArgs) == 8, "KfdDestroyEventArgs size");

typedef struct {
    uint32_t not_present;
    uint32_t read_only;
    uint32_t no_execute;
    uint32_t imprecise;
    uint64_t va;
    uint32_t gpu_id;
    uint32_t error_type;
    uint64_t ext_ptr;
    uint32_t event_id;
    uint32_t pad;
} KfdMemEventData;
_Static_assert(sizeof(KfdMemEventData) == 48, "KfdMemEventData size");

typedef struct {
    uint64_t events_ptr;
    uint32_t num_events;
    uint32_t wait_for_all;
    uint32_t timeout;
    uint32_t wait_result;
} KfdWaitEventsArgs;
_Static_assert(sizeof(KfdWaitEventsArgs) == 24, "KfdWaitEventsArgs size");

static int g_kfd_mem_ev_valid = 0;
static uint32_t g_kfd_mem_ev_id = 0;

/* --- Raw Linux syscalls (zero libc) --- */

static long sys_ioctl(int fd, unsigned long req, void *arg) {
    long ret;
    __asm__ volatile("syscall"
                     : "=a"(ret)
                     : "a"(16), "D"(fd), "S"(req), "d"(arg)
                     : "rcx", "r11", "memory");
    return ret;
}

static void *sys_mmap_anon(size_t size) {
    register long r10 __asm__("r10") = 0x22; /* MAP_PRIVATE | MAP_ANONYMOUS */
    register long r8 __asm__("r8") = -1;
    register long r9 __asm__("r9") = 0;
    long ret;
    __asm__ volatile("syscall"
                     : "=a"(ret)
                     : "a"(9), "D"(0), "S"(size), "d"(3), "r"(r10), "r"(r8), "r"(r9)
                     : "rcx", "r11", "memory");
    if (ret < 0 && ret > -4096)
        return NULL;
    return (void *)(uintptr_t)ret;
}

static uint64_t now_ns(void) {
    long ts[2];
    long ret;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(228), "D"(1), "S"(ts) : "rcx", "r11", "memory");
    return ret == 0 ? (uint64_t)ts[0] * 1000000000ull + (uint64_t)ts[1] : 0ull;
}

static int send_bytes(int fd, const char *p, unsigned n) {
    while (n) {
        register long flags __asm__("r10") = 0x4000; /* MSG_NOSIGNAL */
        register long addr __asm__("r8") = 0;
        register long len __asm__("r9") = 0;
        long r;
        __asm__ volatile("syscall"
                         : "=a"(r)
                         : "a"(44), "D"(fd), "S"(p), "d"(n), "r"(flags), "r"(addr), "r"(len)
                         : "rcx", "r11", "memory");
        if (r == -4 || r == -11)
            continue;
        if (r <= 0)
            return 0;
        p += r;
        n -= (unsigned)r;
    }
    return 1;
}

#define SEND_LIT(fd, s) send_bytes((fd), (s), (unsigned)(sizeof(s) - 1))
#define REPLY_LIT(fd, status, body) \
    SEND_LIT((fd), "HTTP/1.1 " status "\r\nConnection: close\r\nContent-Type: application/json\r\n\r\n" body)

static char *str_append(char *p, const char *s) {
    while (*s)
        *p++ = *s++;
    return p;
}

static char *u64_append(char *p, uint64_t x) {
    if (x >= 10)
        p = u64_append(p, x / 10);
    *p++ = (char)('0' + (x % 10));
    return p;
}

static char *i64_append(char *p, int64_t x) {
    if (x < 0) {
        *p++ = '-';
        return u64_append(p, (uint64_t)(-(x + 1)) + 1ull);
    }
    return u64_append(p, (uint64_t)x);
}

static char *hex64_append(char *p, uint64_t x) {
    static const char hx[] = "0123456789abcdef";
    *p++ = '0';
    *p++ = 'x';
    for (int sh = 60; sh >= 0; sh -= 4)
        *p++ = hx[(x >> sh) & 0xFu];
    return p;
}

static int kfd_mem_event_init(void) {
    char buf[256];
    int fd = kfd_mgpu_get_fd();
    long rc = -9;
    g_kfd_mem_ev_valid = 0;
    g_kfd_mem_ev_id = 0u;
    if (fd >= 0) {
        KfdCreateEventArgs ca;
        for (size_t i = 0; i < sizeof(ca); i++)
            ((uint8_t *)&ca)[i] = 0;
        ca.event_type = KFD_EVENT_TYPE_MEM;
        ca.auto_reset = 1u;
        ca.node_id = 0u;
        rc = sys_ioctl(fd, KFD_IOC_CREATE_EVENT_NR, &ca);
        if (rc == 0) {
            g_kfd_mem_ev_id = ca.event_id;
            g_kfd_mem_ev_valid = 1;
        }
    }
    char *p = str_append(buf, "[serve-phase] kfd_mem_event_init fd=");
    p = i64_append(p, fd);
    p = str_append(p, " rc=");
    p = i64_append(p, rc);
    p = str_append(p, " valid=");
    p = u64_append(p, (uint64_t)g_kfd_mem_ev_valid);
    p = str_append(p, " event_id=");
    p = u64_append(p, g_kfd_mem_ev_id);
    p = str_append(p, "\n");
    plasm_http_write_all(2, buf, (uint64_t)(p - buf));
    return g_kfd_mem_ev_valid ? 0 : -6;
}

static void kfd_mem_event_fini(void) {
    if (!g_kfd_mem_ev_valid)
        return;
    int fd = kfd_mgpu_get_fd();
    if (fd >= 0) {
        KfdDestroyEventArgs da;
        da.event_id = g_kfd_mem_ev_id;
        da.pad = 0u;
        sys_ioctl(fd, KFD_IOC_DESTROY_EVENT_NR, &da);
    }
    g_kfd_mem_ev_valid = 0;
    g_kfd_mem_ev_id = 0u;
}

static void log_kfd_fault_and_queues(const T4Engine *eng, const char *phase, int rc) {
    char buf[512];
    int fd = kfd_mgpu_get_fd();
    if (g_kfd_mem_ev_valid && fd >= 0) {
        KfdMemEventData ev;
        for (size_t i = 0; i < sizeof(ev); i++)
            ((uint8_t *)&ev)[i] = 0;
        ev.event_id = g_kfd_mem_ev_id;
        KfdWaitEventsArgs wa;
        wa.events_ptr = (uint64_t)(uintptr_t)&ev;
        wa.num_events = 1u;
        wa.wait_for_all = 0u;
        wa.timeout = 0u;
        wa.wait_result = 0u;
        long r = sys_ioctl(fd, KFD_IOC_WAIT_EVENTS_NR, &wa);
        char *p = str_append(buf, "[serve-phase] kfd_mem_event phase=");
        p = str_append(p, phase);
        p = str_append(p, " rc=");
        p = i64_append(p, rc);
        if (r == 0 && wa.wait_result == KFD_WAIT_COMPLETE) {
            p = str_append(p, " FAULT va=");
            p = hex64_append(p, ev.va);
            p = str_append(p, " gpu_id=");
            p = u64_append(p, ev.gpu_id);
            p = str_append(p, " err_type=");
            p = u64_append(p, ev.error_type);
            p = str_append(p, " np=");
            p = u64_append(p, ev.not_present);
            p = str_append(p, " ro=");
            p = u64_append(p, ev.read_only);
            p = str_append(p, " nx=");
            p = u64_append(p, ev.no_execute);
            p = str_append(p, " imp=");
            p = u64_append(p, ev.imprecise);
            p = str_append(p, "\n");
        } else {
            p = str_append(p, " none wait_res=");
            p = u64_append(p, wa.wait_result);
            p = str_append(p, " ioctl=");
            p = i64_append(p, r);
            p = str_append(p, "\n");
        }
        plasm_http_write_all(2, buf, (uint64_t)(p - buf));
    }
    if (eng && eng->initialized) {
        const volatile uint32_t *errs = (const volatile uint32_t *)(uintptr_t)eng->sh_err_flags;
        const volatile uint32_t *tos = (const volatile uint32_t *)(uintptr_t)eng->sh_timeout_rec;
        const volatile uint32_t *mk_to = eng->sh_ds_mk_to
            ? (const volatile uint32_t *)(uintptr_t)eng->sh_ds_mk_to
            : NULL;
        for (uint32_t g = 0; g < eng->cfg.n_gpus; g++) {
            uint64_t snap[3] = {0, 0, 0};
            kfd_mgpu_queue_snapshot(g, snap);
            char *p = str_append(buf, "[serve-phase] gpu=");
            p = u64_append(p, g);
            p = str_append(p, " rptr=");
            p = u64_append(p, snap[0]);
            p = str_append(p, " wptr=");
            p = u64_append(p, snap[1]);
            p = str_append(p, " sig=");
            p = u64_append(p, snap[2]);
            p = str_append(p, " err=");
            p = u64_append(p, errs ? errs[g * 4u] : 0u);
            p = str_append(p, " ar_to=");
            p = u64_append(p, tos ? tos[g * 4u] : 0u);
            p = str_append(p, " mk_to=");
            p = u64_append(p, mk_to ? mk_to[g * 4u] : 0u);
            p = str_append(p, " mk_stage=");
            p = u64_append(p, mk_to ? mk_to[g * 4u + 3u] : 0u);
            p = str_append(p, "\n");
            plasm_http_write_all(2, buf, (uint64_t)(p - buf));
        }
    }
}

static void kfd_cb_phase_log(void *ctx, const char *phase, uint32_t a, uint32_t b, int rc) {
    if (rc >= 0 && !(phase[0] == 'd' && phase[1] == 'e'))
        return;
    const T4Engine *eng = (const T4Engine *)ctx;
    char buf[256];
    char *p = str_append(buf, "[serve-phase] ");
    p = str_append(p, phase);
    p = str_append(p, " a=");
    p = u64_append(p, a);
    p = str_append(p, " b=");
    p = u64_append(p, b);
    p = str_append(p, " rc=");
    p = i64_append(p, rc);
    p = str_append(p, "\n");
    plasm_http_write_all(2, buf, (uint64_t)(p - buf));
    if (rc < 0)
        log_kfd_fault_and_queues(eng, phase, rc);
}

static int consume_lit(char **p, const char *s) {
    char *q = *p;
    while (*s)
        if (*q++ != *s++)
            return 0;
    *p = q;
    return 1;
}

static void skip_ws(char **p) {
    while (**p == ' ' || **p == '\n' || **p == '\t' || **p == '\r')
        ++*p;
}

static int parse_u32_tok(char **p, uint32_t *v) {
    skip_ws(p);
    if (**p < '0' || **p > '9')
        return 0;
    uint32_t acc = 0;
    do {
        if (acc > 10000000u)
            return 0;
        acc = acc * 10u + (uint32_t)(*(*p)++ - '0');
    } while (**p >= '0' && **p <= '9');
    *v = acc;
    return 1;
}

static int skip_json_str(char **p) {
    if (!consume_lit(p, "\""))
        return 0;
    while (**p && **p != '"') {
        if (**p == '\\' && !*++*p)
            return 0;
        ++*p;
    }
    return consume_lit(p, "\"");
}

static int parse_completion_body(char *p, uint32_t *out_prompt, uint32_t max_seq,
                                 uint32_t *out_n, uint32_t *out_max, int *out_ignore) {
    skip_ws(&p);
    if (!consume_lit(&p, "{"))
        return 400;
    uint32_t n = 0;
    for (;;) {
        skip_ws(&p);
        char *key = p;
        if (!skip_json_str(&p))
            return 400;
        skip_ws(&p);
        if (!consume_lit(&p, ":"))
            return 400;
        skip_ws(&p);
        if (consume_lit(&key, "\"prompt_token_ids\"")) {
            if (n || !consume_lit(&p, "["))
                return 400;
            do {
                if (n >= max_seq)
                    return 413;
                if (!parse_u32_tok(&p, &out_prompt[n]) || out_prompt[n] >= T4S_VOCAB)
                    return 400;
                n++;
                skip_ws(&p);
            } while (consume_lit(&p, ","));
            if (!consume_lit(&p, "]"))
                return 400;
        } else if (consume_lit(&key, "\"max_tokens\"")) {
            if (!parse_u32_tok(&p, out_max) || !*out_max)
                return 400;
        } else if (consume_lit(&key, "\"ignore_eos\"")) {
            *out_ignore = consume_lit(&p, "true");
            if (!*out_ignore && !consume_lit(&p, "false"))
                return 400;
        } else if (consume_lit(&key, "\"stream\"")) {
            if (!consume_lit(&p, "true"))
                return 400;
        } else if (consume_lit(&key, "\"model\"")) {
            if (!skip_json_str(&p))
                return 400;
        } else if (consume_lit(&key, "\"temperature\"")) {
            if (!consume_lit(&p, "0"))
                return 400;
            if (consume_lit(&p, ".0"))
                while (*p == '0')
                    ++p;
        } else {
            return 400;
        }
        skip_ws(&p);
        if (consume_lit(&p, "}"))
            break;
        if (!consume_lit(&p, ","))
            return 400;
    }
    skip_ws(&p);
    if (*p || !n)
        return 400;
    if (*out_max > max_seq - n)
        return 413;
    *out_n = n;
    return 0;
}

/* --- KFD Backend Ops Adapter for T4Engine --- */

static uint64_t kfd_cb_alloc_vram(void *ctx, uint32_t g, uint64_t sz, uint32_t fl) {
    (void)ctx;
    return kfd_mgpu_alloc_vram(g, sz, fl);
}
static uint64_t kfd_cb_alloc_p2p(void *ctx, uint32_t g, uint64_t sz) {
    (void)ctx;
    return kfd_mgpu_alloc_vram_p2p(g, sz);
}
static uint64_t kfd_cb_alloc_sh(void *ctx, uint64_t sz) {
    (void)ctx;
    return kfd_mgpu_alloc_shared(sz);
}
static void kfd_cb_enq(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    (void)ctx;
    kfd_mgpu_enqueue(g, d, k, gx, bx, l);
}
static void kfd_cb_enq_nr(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    (void)ctx;
    kfd_mgpu_enqueue_norel(g, d, k, gx, bx, l);
}
static void kfd_cb_enq_sys(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    (void)ctx;
    kfd_mgpu_enqueue_sys(g, d, k, gx, bx, l);
}
static void kfd_cb_enq_nb(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    (void)ctx;
    kfd_mgpu_enqueue_nobar(g, d, k, gx, bx, l);
}
static void kfd_cb_enq_nb_nr(void *ctx, uint32_t g, uint64_t d, uint64_t k, uint32_t gx, uint32_t bx, uint32_t l) {
    (void)ctx;
    kfd_mgpu_enqueue_nobar_norel(g, d, k, gx, bx, l);
}
static int64_t kfd_cb_sync(void *ctx) {
    (void)ctx;
    return kfd_mgpu_sync_all();
}
static const T4LayerPtrs *kfd_cb_layer(void *ctx, uint32_t g, uint32_t l) {
    (void)ctx;
    return st_get_layer(g, l);
}
static const T4DraftLayerPtrs *kfd_cb_dlayer(void *ctx, uint32_t g, uint32_t dl) {
    (void)ctx;
    return (const T4DraftLayerPtrs *)st_get_layer(g, 60u + dl);
}
static uint64_t kfd_cb_ib_alloc(void *ctx, uint32_t g, uint64_t bytes) {
    (void)ctx;
    return kfd_mgpu_ib_alloc(g, bytes);
}
static void kfd_cb_ib_begin(void *ctx, uint32_t g, uint64_t ib_va, uint32_t max_bytes) {
    (void)ctx;
    kfd_mgpu_ib_begin(g, ib_va, max_bytes);
}
static uint32_t kfd_cb_ib_end(void *ctx, uint32_t g) {
    (void)ctx;
    return kfd_mgpu_ib_end(g);
}
static void kfd_cb_enqueue_ib(void *ctx, uint32_t g, uint64_t ib_va, uint32_t ib_dw_count) {
    (void)ctx;
    kfd_mgpu_enqueue_ib(g, ib_va, ib_dw_count);
}

/* --- Per-connection state --- */

enum {
    CONN_FREE = 0,
    CONN_READING = 1,
    CONN_STREAMING = 2,
};

typedef struct {
    int fd;
    int state;
    uint32_t seq_slot;
    uint32_t sent_count;
    uint32_t used;
    uint32_t body;
    uint32_t content_len;
    uint32_t prompt_len;
    uint32_t radix_hit;
    uint64_t t_start;
    uint64_t t_first;
    char *rx_buf;
} T4Conn;

static T4Runtime g_t4_rt;
static T4Engine g_t4_eng;
static T4StepPlan g_t4_plan;
static T4Conn g_conns[T4S_MAX_CONNS];
static uint32_t *g_parse_prompt;

static void close_conn(int ep, T4Conn *c) {
    if (c->fd >= 0) {
        plasm_sys_epoll_ctl(ep, 2 /* EPOLL_CTL_DEL */, c->fd, NULL);
        plasm_sys_close(c->fd);
    }
    c->fd = -1;
    c->state = CONN_FREE;
    c->seq_slot = T4_INVALID_SLOT;
    c->sent_count = 0;
    c->used = 0;
    c->body = 0;
    c->content_len = 0;
}

static int init_t4_runtime_and_engine(uint32_t max_conc, uint32_t max_prefill,
                                      uint32_t max_mixed_prefill, uint32_t max_seq, uint32_t eos) {
    uint32_t kv_pages = g_kv_pool_pages_alloc ? g_kv_pool_pages_alloc : 8192u;
    uint32_t max_pages_req = (max_seq + T4_PAGE_SIZE - 1u) >> T4_PAGE_SHIFT;
    if (max_pages_req > kv_pages)
        max_pages_req = kv_pages;
    uint32_t max_reqs = max_conc * 2u;
    if (max_reqs > T4S_MAX_CONNS)
        max_reqs = T4S_MAX_CONNS;

    T4Config rcfg;
    rcfg.pool_pages = kv_pages;
    rcfg.max_reqs = max_reqs;
    rcfg.max_pages_req = max_pages_req;
    rcfg.token_budget = T4_TOKEN_BUDGET;
    rcfg.max_prefill_rows = max_prefill;
    rcfg.retain_draft_slots = (max_reqs * 2u > 64u) ? 64u : (max_reqs * 2u);
    rcfg.eos_token = eos;
    rcfg.max_mixed_prefill_rows = max_mixed_prefill;

    size_t arena_sz = t4_runtime_arena_bytes(&rcfg);
    void *arena = sys_mmap_anon(arena_sz);
    if (!arena)
        return -1;
    if (t4_runtime_init(&g_t4_rt, &rcfg, arena, arena_sz) != 0)
        return -2;
#ifdef MM_DSPARK
    if (g_dspark_synth_al_str) {
        float al = dspark_parse_al_str(g_dspark_synth_al_str);
        uint64_t seed = 0u;
        if (g_dspark_synth_seed_str)
            dspark_parse_u64_str(g_dspark_synth_seed_str, &seed);
        if (al > 0.0f && t4_runtime_set_synthetic(&g_t4_rt, al, seed) == 0) {
            char msg[192];
            char *q = str_append(msg, "[serve_t4] SYNTHETIC ACCEPTANCE active (K=7, target_al=");
            const char *p1 = g_dspark_synth_al_str;
            while (*p1 && (q - msg) < 170)
                *q++ = *p1++;
            q = str_append(q, ")\n");
            plasm_http_write_all(1, msg, (uint64_t)(q - msg));
        }
    }
#endif

    T4EngineConfig ecfg;
    for (size_t i = 0; i < sizeof(ecfg); i++)
        ((uint8_t *)&ecfg)[i] = 0;
    ecfg.n_gpus = MM_N_GPUS;
    ecfg.n_layers = MM_BASE_N_LAYERS;
    ecfg.n_dense_layers = MM_DENSE_N_LAYERS;
    ecfg.hidden = MM_HIDDEN;
    ecfg.q_per_gpu = MM_Q_PER_GPU;
    ecfg.kv_per_gpu = MM_KV_PER_GPU;
    ecfg.dense_inter_gpu = MM_MLP_INTER_GPU;
    ecfg.shared_inter_gpu = MM_SHARED_INTER_GPU;
    ecfg.experts_per_gpu = MM_EXPERTS_PER_GPU;
    ecfg.vocab_local = MM_VOCAB_PER_GPU;
    ecfg.max_rows = T4_TOKEN_BUDGET;
    ecfg.max_reqs = max_reqs;
    ecfg.max_pages_req = max_pages_req;
    ecfg.kv_pool_pages = kv_pages;
    ecfg.aux_ring_slots = 4096u;
    ecfg.fused_ar_min_rows = g_fused_ar_min_rows ? g_fused_ar_min_rows : 32u;
    ecfg.n_draft_leases = g_t4_rt.n_leases;
    ecfg.draft_ring_slots = T4_DRAFT_WINDOW;
    ecfg.draft_cos_max_pos = max_seq;
    for (uint32_t t = 0; t < 5u; t++)
        ecfg.tap_layers[t] = g_mm_dspark_tap_layers[t];
    ecfg.kv_layer_stride_b = g_kv_layer_stride_b;
#ifdef MM_DSPARK
    ecfg.enable_dspark = 1u;
#else
    ecfg.enable_dspark = 0u;
#endif

    /* Reject mismatched expert weight layout before uploading any multi-sequence kernel code. */
    {
        uint32_t gu_tag = 0u, dn_tag = 0u;
        const uint8_t *gu_p = g_t4_kcode_blob + (uint64_t)T4K_MOE_W4A16_GU * T4_KSLOT_BYTES + 64u;
        const uint8_t *dn_p = g_t4_kcode_blob + (uint64_t)T4K_MOE_W4A16_DN * T4_KSLOT_BYTES + 64u;
        for (uint32_t i = 0; i < 4u; i++) {
            gu_tag |= (uint32_t)gu_p[i] << (8u * i);
            dn_tag |= (uint32_t)dn_p[i] << (8u * i);
        }
        if (gu_tag != st_expert_layout || dn_tag != st_expert_layout) {
            static const char msg[] = "[serve-phase] expert layout mismatch in embedded multi-sequence kernels\n";
            plasm_http_write_all(2, msg, sizeof(msg) - 1u);
            return -7;
        }
    }

    for (uint32_t g = 0; g < 4u; g++) {
        uint64_t code_va = kfd_mgpu_alloc_vram(g, g_t4_kcode_bytes + 4096u, T4S_KFD_VRAM_EXEC);
        if (!code_va)
            return -3;
        volatile uint8_t *dst = (volatile uint8_t *)(uintptr_t)code_va;
        for (uint64_t b = 0; b < g_t4_kcode_bytes; b++)
            dst[b] = g_t4_kcode_blob[b];
        for (uint64_t b = 0; b < 4096u; b++)
            dst[g_t4_kcode_bytes + b] = 0;
        __asm__ volatile("mfence" ::: "memory");
        for (uint64_t b = 0; b < g_t4_kcode_bytes; b++) {
            if (dst[b] != g_t4_kcode_blob[b])
                return -31;
        }
        for (uint32_t k = 0; k < T4K_COUNT; k++)
            ecfg.kcode_va[g][k] = code_va + (uint64_t)k * T4_KSLOT_BYTES;
#ifndef MM_DSPARK
        ecfg.kcode_va[g][T4K_DS_FC] = 0;
        ecfg.kcode_va[g][T4K_DS_MARKOV] = 0;
#endif
#ifndef MM_TP_EXPERTS
        ecfg.kcode_va[g][T4K_MOE_GROUP8] = 0;
        ecfg.kcode_va[g][T4K_MOE_W4A16_GU8] = 0;
        ecfg.kcode_va[g][T4K_MOE_W4A16_DN8] = 0;
        ecfg.kcode_va[g][T4K_MOE_FOLD8] = 0;
#endif
        ecfg.embed_vram[g] = g_embed_tokens_vram[g];
        ecfg.final_norm_vram[g] = g_final_norm[g];
        ecfg.lm_head_vram[g] = g_lm_head[g];
        ecfg.kv_k_pool[g] = g_kv_k_pool[g];
        ecfg.kv_v_pool[g] = g_kv_v_pool[g];
        ecfg.kv_ik_pool[g] = g_kv_ik_pool[g];
#ifdef MM_DSPARK
        ecfg.ds_fc[g] = g_dspark_fc[g];
        ecfg.ds_hidden_norm[g] = g_dspark_hidden_norm[g];
        ecfg.ds_final_norm[g] = g_dspark_final_norm[g];
        ecfg.ds_conf_w[g] = g_dspark_conf_w[g];
        ecfg.ds_conf_b_bf16[g] = g_dspark_conf_b[g];
        ecfg.ds_markov_w1[g] = g_dspark_markov_w1[g];
        ecfg.ds_markov_w2[g] = g_dspark_markov_w2[g];
#endif
    }

    T4BackendOps ops = {
        NULL,
        kfd_cb_alloc_vram,
        kfd_cb_alloc_p2p,
        kfd_cb_alloc_sh,
        kfd_cb_enq,
        kfd_cb_enq_nr,
        kfd_cb_enq_sys,
        kfd_cb_enq_nb,
        kfd_cb_enq_nb_nr,
        kfd_cb_sync,
        kfd_cb_layer,
        kfd_cb_dlayer,
        kfd_cb_ib_alloc,
        kfd_cb_ib_begin,
        kfd_cb_ib_end,
        kfd_cb_enqueue_ib,
    };
    if (t4_engine_init(&g_t4_eng, &ecfg, &ops) != 0)
        return -4;
    if (kfd_mem_event_init() != 0)
        return -6;
    t4_engine_set_phase_logger(&g_t4_eng, kfd_cb_phase_log, &g_t4_eng);

    g_parse_prompt = (uint32_t *)sys_mmap_anon((size_t)max_seq * 4u);
    if (!g_parse_prompt)
        return -5;

    for (uint32_t i = 0; i < T4S_MAX_CONNS; i++) {
        g_conns[i].fd = -1;
        g_conns[i].state = CONN_FREE;
        g_conns[i].seq_slot = T4_INVALID_SLOT;
        g_conns[i].rx_buf = NULL;
    }
    return 0;
}

static int handle_http_request(int ep, T4Conn *c, uint32_t max_seq, uint32_t max_conc) {
    char *rx = c->rx_buf;
    if (c->used != c->body + c->content_len) {
        REPLY_LIT(c->fd, "400 Bad Request", "{\"error\":\"malformed request\"}");
        close_conn(ep, c);
        return 0;
    }
    for (uint32_t i = 0; i < c->used; i++) {
        if (!rx[i]) {
            REPLY_LIT(c->fd, "400 Bad Request", "{\"error\":\"invalid body\"}");
            close_conn(ep, c);
            return 0;
        }
    }

    char *path = rx;
    if (consume_lit(&path, "GET /health ")) {
        char buf[320];
        char *p = str_append(buf, "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Type: application/json\r\n\r\n"
                                  "{\"status\":\"ok\",\"max_seq\":");
        p = u64_append(p, max_seq);
        p = str_append(p, ",\"max_concurrency\":");
        p = u64_append(p, max_conc);
        p = str_append(p, ",\"free_pages\":");
        p = u64_append(p, g_t4_rt.full_pool.free_top);
#ifdef MM_DSPARK
        if (g_t4_rt.synth_enabled)
            p = str_append(p, ",\"mode\":\"SYNTHETIC ACCEPTANCE\"");
#endif
        p = str_append(p, "}");
        send_bytes(c->fd, buf, (unsigned)(p - buf));
        close_conn(ep, c);
        return 0;
    }
    if (consume_lit(&path, "POST /flush_cache ")) {
        if (g_t4_rt.sched.n_active == 0 && g_t4_rt.sched.n_waiting == 0) {
            radix_evict_lru(&g_t4_rt.radix, g_t4_rt.full_pool.num_pages, 0u);
            for (uint32_t i = 0; i < g_t4_rt.n_leases; i++)
                g_t4_rt.leases[i].valid = 0;
        }
        REPLY_LIT(c->fd, "200 OK", "{}");
        close_conn(ep, c);
        return 0;
    }
    if (consume_lit(&path, "POST /shutdown ")) {
        REPLY_LIT(c->fd, "200 OK", "{}");
        close_conn(ep, c);
        return 1;
    }
    if (consume_lit(&path, "POST /v1/completions ")) {
        uint32_t prompt_len = 0, max_new = 16u;
        int ignore_eos = 0;
        int st = parse_completion_body(rx + c->body, g_parse_prompt, max_seq, &prompt_len, &max_new, &ignore_eos);
        if (st == 413) {
            REPLY_LIT(c->fd, "413 Content Too Large", "{\"error\":\"prompt exceeds max_seq\"}");
            close_conn(ep, c);
            return 0;
        }
        if (st != 0) {
            REPLY_LIT(c->fd, "400 Bad Request", "{\"error\":\"invalid completion request\"}");
            close_conn(ep, c);
            return 0;
        }
#ifdef MM_DSPARK
        uint32_t draft_b = T4_VERIFY_ROWS;
#else
        uint32_t draft_b = 1u;
#endif
        int slot = t4_admit_request(&g_t4_rt, g_parse_prompt, prompt_len, max_new, draft_b, (uint32_t)ignore_eos);
        if (slot < 0) {
            REPLY_LIT(c->fd, "503 Service Unavailable", "{\"error\":\"server busy or insufficient KV pages\"}");
            close_conn(ep, c);
            return 0;
        }
        c->seq_slot = (uint32_t)slot;
        c->prompt_len = prompt_len;
        c->radix_hit = g_t4_rt.seqs[slot].radix_hit_toks;
        c->sent_count = 0;
        c->t_start = now_ns();
        c->t_first = 0;
        c->state = CONN_STREAMING;

        char hdr[256];
        char *p = str_append(hdr, "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Type: text/event-stream\r\n"
                                  "X-Plasm-Radix-Hit-Tokens: ");
        p = u64_append(p, c->radix_hit);
        p = str_append(p, "\r\n\r\n");
        if (!send_bytes(c->fd, hdr, (unsigned)(p - hdr))) {
            t4_cancel_request(&g_t4_rt, c->seq_slot);
            close_conn(ep, c);
        }
        return 0;
    }

    REPLY_LIT(c->fd, "404 Not Found", "{\"error\":\"unknown path\"}");
    close_conn(ep, c);
    return 0;
}

int serve_t4(unsigned port, unsigned max_seq, unsigned vocab, unsigned eos) {
    if (vocab != T4S_VOCAB || eos != T4S_EOS || max_seq > T4S_MAX_SEQ)
        return 1;
    uint32_t max_conc = g_max_concurrency;
    if (max_conc < 1u) max_conc = 1u;
    if (max_conc > T4S_MAX_CONNS) max_conc = T4S_MAX_CONNS;
    uint32_t max_prefill = g_max_prefill_rows ? g_max_prefill_rows : T4_DEFAULT_MAX_PREFILL_ROWS;
    if (max_prefill < 32u) max_prefill = 32u;
    if (max_prefill > T4_TOKEN_BUDGET) max_prefill = T4_TOKEN_BUDGET;
    uint32_t max_mixed_prefill = g_max_mixed_prefill_rows ? g_max_mixed_prefill_rows : max_prefill;
    if (max_mixed_prefill < 32u) max_mixed_prefill = 32u;
    if (max_mixed_prefill > T4_TOKEN_BUDGET) max_mixed_prefill = T4_TOKEN_BUDGET;

    if (init_t4_runtime_and_engine(max_conc, max_prefill, max_mixed_prefill, max_seq, eos) != 0)
        return 1;

    int listener = (int)plasm_http_listen_tcp((uint16_t)port, NULL);
    int ep = (int)plasm_sys_epoll_create1(0);
    struct __attribute__((packed)) {
        uint32_t events;
        uint64_t data;
    } ev, events[32];
    ev.events = 1u; /* EPOLLIN */
    ev.data = 0xFFFFFFFFull;
    if (listener < 0 || ep < 0 || plasm_sys_epoll_ctl(ep, 1, listener, &ev) < 0)
        return 1;

    uint32_t head_toks[T4_TOKEN_BUDGET];
    uint32_t draft_slots[T4S_MAX_CONNS];
    uint64_t idle_accum_ns = 0ull;
    int shutdown = 0;

    int exit_rc = 0;
    while (!shutdown) {
        int has_work = (g_t4_rt.sched.n_active > 0 || g_t4_rt.sched.n_waiting > 0);
        uint64_t t_ep0 = has_work ? 0ull : now_ns();
        int n_ev = (int)plasm_sys_epoll_wait(ep, events, 32, has_work ? 0 : -1);
        if (!has_work)
            idle_accum_ns += now_ns() - t_ep0;
        if (n_ev < 0 && n_ev != -4)
            break;

        for (int e = 0; e < n_ev; e++) {
            if (events[e].data == 0xFFFFFFFFull) {
                for (;;) {
                    int fd = (int)plasm_sys_accept4(listener, NULL, NULL, T4S_SOCK_NONBLOCK);
                    if (fd == -11 || fd == -4)
                        break;
                    if (fd < 0)
                        break;
                    uint32_t idx = T4S_MAX_CONNS;
                    for (uint32_t i = 0; i < T4S_MAX_CONNS; i++) {
                        if (g_conns[i].state == CONN_FREE) {
                            idx = i;
                            break;
                        }
                    }
                    if (idx == T4S_MAX_CONNS) {
                        REPLY_LIT(fd, "503 Service Unavailable", "{\"error\":\"too many connections\"}");
                        plasm_sys_close(fd);
                        continue;
                    }
                    if (!g_conns[idx].rx_buf) {
                        g_conns[idx].rx_buf = (char *)sys_mmap_anon(T4S_RX_CAP + 1u);
                        if (!g_conns[idx].rx_buf) {
                            plasm_sys_close(fd);
                            continue;
                        }
                    }
                    int one = 1;
                    plasm_sys_setsockopt(fd, 6, 1, &one, sizeof(one)); /* TCP_NODELAY */
                    g_conns[idx].fd = fd;
                    g_conns[idx].state = CONN_READING;
                    g_conns[idx].used = 0;
                    g_conns[idx].body = 0;
                    g_conns[idx].content_len = 0;
                    ev.events = 1u;
                    ev.data = idx;
                    plasm_sys_epoll_ctl(ep, 1, fd, &ev);
                }
            } else {
                uint32_t idx = (uint32_t)events[e].data;
                if (idx >= T4S_MAX_CONNS)
                    continue;
                T4Conn *c = &g_conns[idx];
                if (c->state == CONN_READING) {
                    for (;;) {
                        if (c->used >= T4S_RX_CAP) {
                            REPLY_LIT(c->fd, "413 Content Too Large", "{\"error\":\"request too large\"}");
                            close_conn(ep, c);
                            break;
                        }
                        long cnt = plasm_sys_read(c->fd, c->rx_buf + c->used, T4S_RX_CAP - c->used);
                        if (cnt == -11 || cnt == -4)
                            break;
                        if (cnt <= 0) {
                            close_conn(ep, c);
                            break;
                        }
                        uint32_t prev = c->used;
                        c->used += (uint32_t)cnt;
                        c->rx_buf[c->used] = 0;
                        if (!c->body) {
                            for (uint32_t i = (prev > 3u ? prev - 3u : 0u); i + 4u <= c->used; i++) {
                                char *q = c->rx_buf + i;
                                if (consume_lit(&q, "\r\n\r\n")) {
                                    c->body = i + 4u;
                                    break;
                                }
                            }
                            if (c->body) {
                                for (uint32_t i = 0; i + 2u < c->body; i++) {
                                    if (c->rx_buf[i] != '\n')
                                        continue;
                                    char *q = c->rx_buf + i + 1u;
                                    if (consume_lit(&q, "Content-Length:") || consume_lit(&q, "content-length:")) {
                                        if (!parse_u32_tok(&q, &c->content_len)) {
                                            REPLY_LIT(c->fd, "400 Bad Request", "{\"error\":\"bad content-length\"}");
                                            close_conn(ep, c);
                                            break;
                                        }
                                    }
                                }
                            }
                        }
                        if (c->state == CONN_READING && c->body && c->used >= c->body + c->content_len) {
                            if (handle_http_request(ep, c, max_seq, max_conc) != 0)
                                shutdown = 1;
                            break;
                        }
                    }
                } else if (c->state == CONN_STREAMING && (events[e].events & (8u | 16u))) {
                    /* Client closed/hung up while streaming: cancel and recycle immediately. */
                    t4_cancel_request(&g_t4_rt, c->seq_slot);
                    close_conn(ep, c);
                }
            }
        }

        if (shutdown || (g_t4_rt.sched.n_active == 0 && g_t4_rt.sched.n_waiting == 0))
            continue;

        /* 1. Batched speculative draft for all active decoding sequences */
        uint64_t ts0 = now_ns();
        uint32_t n_draft = 0;
#ifdef MM_DSPARK
        for (uint32_t s = 0; s < g_t4_rt.cfg.max_reqs; s++) {
            if (g_t4_rt.seqs[s].state == T4_SEQ_DECODING && g_t4_rt.sched_reqs[s].draft_b > 1u)
                draft_slots[n_draft++] = s;
        }
        if (n_draft > 0) {
            if (t4_engine_exec_batched_draft(&g_t4_eng, &g_t4_rt, draft_slots, n_draft) != 0) {
                exit_rc = 2;
                break;
            }
        }
#else
        (void)draft_slots;
#endif
        uint64_t ts1 = now_ns();

        /* 2. Build and execute one multi-sequence forward step */
        if (t4_build_step(&g_t4_rt, &g_t4_plan) != 0) {
            exit_rc = 2;
            break;
        }
        if (g_t4_plan.m_valid == 0)
            continue;
        uint32_t max_ctx_len = 0u;
        for (uint32_t r = 0; r < g_t4_plan.m_valid; r++) {
            uint32_t c_len = g_t4_plan.row_meta[r].pos + 1u;
            if (c_len > max_ctx_len)
                max_ctx_len = c_len;
        }
        uint64_t ts2 = now_ns();
        if (t4_engine_exec_step(&g_t4_eng, &g_t4_rt, &g_t4_plan, head_toks, NULL) != 0) {
            exit_rc = 2;
            break;
        }
        uint64_t ts3 = now_ns();
        if (t4_complete_step(&g_t4_rt, &g_t4_plan, head_toks) != 0) {
            exit_rc = 2;
            break;
        }
        uint64_t ts4 = now_ns();
        {
            uint64_t rvals[11] = {
                n_draft,
                g_t4_plan.n_prefill_toks,
                g_t4_plan.n_decode_toks,
                ts1 - ts0,
                ts2 - ts1,
                ts3 - ts2,
                ts4 - ts3,
                ts4,
                idle_accum_ns,
                g_t4_plan.n_decode_reqs,
                max_ctx_len,
            };
            idle_accum_ns = 0ull;
            char rbuf[256];
            char *rp = str_append(rbuf, "ROUND");
            for (unsigned k = 0; k < 11u; k++) {
                *rp++ = ' ';
                rp = u64_append(rp, rvals[k]);
            }
            *rp++ = '\n';
            plasm_http_write_all(2, rbuf, (uint64_t)(rp - rbuf));
        }

        /* 3. Stream newly emitted tokens and finish completed sequences */
        for (uint32_t i = 0; i < T4S_MAX_CONNS; i++) {
            T4Conn *c = &g_conns[i];
            if (c->state != CONN_STREAMING || c->seq_slot == T4_INVALID_SLOT)
                continue;
            T4SeqState *seq = &g_t4_rt.seqs[c->seq_slot];
            int broken = 0;
            while (c->sent_count < seq->gen_toks) {
                if (c->t_first == 0)
                    c->t_first = now_ns();
                char buf[128];
                char *p = str_append(buf, "data: {\"choices\":[{\"text\":\"");
                p = u64_append(p, seq->emitted_toks[c->sent_count & (T4_MAX_EMIT_BUF - 1u)]);
                p = str_append(p, "\"}]}\n\n");
                if (!send_bytes(c->fd, buf, (unsigned)(p - buf))) {
                    broken = 1;
                    break;
                }
                c->sent_count++;
            }
            if (broken) {
                t4_cancel_request(&g_t4_rt, c->seq_slot);
                close_conn(ep, c);
            } else if (seq->state == T4_SEQ_FINISHED) {
                uint64_t t_end = now_ns();
                SEND_LIT(c->fd, "data: [DONE]\n\n");
                char log[384];
                char *p = str_append(log, "{\"prompt\":");
                p = u64_append(p, c->prompt_len);
                p = str_append(p, ",\"cached\":");
                p = u64_append(p, c->radix_hit);
                p = str_append(p, ",\"sent\":");
                p = u64_append(p, c->sent_count);
                p = str_append(p, ",\"prefill_ns\":");
                p = u64_append(p, c->t_first ? (c->t_first - c->t_start) : 0ull);
                p = str_append(p, ",\"decode_ns\":");
                p = u64_append(p, c->t_first ? (t_end - c->t_first) : 0ull);
                p = str_append(p, ",\"start_ns\":");
                p = u64_append(p, c->t_start);
                p = str_append(p, ",\"end_ns\":");
                p = u64_append(p, t_end);
#ifdef MM_DSPARK
                if (g_t4_rt.synth_enabled) {
                    p = str_append(p, ",\"mode\":\"SYNTHETIC ACCEPTANCE\",\"synthetic_al\":");
                    p = str_append(p, g_dspark_synth_al_str ? g_dspark_synth_al_str : "4.04");
                }
                p = str_append(p, ",\"draft_rounds\":");
                p = u64_append(p, seq->draft_rounds);
                p = str_append(p, ",\"accepted_drafts\":");
                p = u64_append(p, seq->draft_accepted);
                p = str_append(p, ",\"emitted_tokens\":");
                p = u64_append(p, seq->draft_emitted);
#endif
                p = str_append(p, "}\n");
                plasm_http_write_all(1, log, (uint64_t)(p - log));
                t4_release_finished(&g_t4_rt, c->seq_slot);
                close_conn(ep, c);
            }
        }
    }

    kfd_cb_phase_log(&g_t4_eng, "destroy_begin", (uint32_t)exit_rc, 0u, 0);
    for (uint32_t i = 0; i < T4S_MAX_CONNS; i++) {
        if (g_conns[i].state != CONN_FREE) {
            if (g_conns[i].seq_slot != T4_INVALID_SLOT)
                t4_cancel_request(&g_t4_rt, g_conns[i].seq_slot);
            close_conn(ep, &g_conns[i]);
        }
    }
    kfd_mem_event_fini();
    plasm_sys_close(ep);
    plasm_sys_close(listener);
    kfd_cb_phase_log(&g_t4_eng, "destroy_end", (uint32_t)exit_rc, 0u, 0);
    return exit_rc;
}
