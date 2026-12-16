// ============================================================================
// arch/gfx1250/engines/muse_spark/serving/muse_step_bench.c
// Freestanding zero-libc synthetic-KV decode step benchmark for Muse Spark 816B.
//
// Features:
//  - Synthetic KV page tables (ZERO prefill) for 1k, 74k, 290k, 366k, 549k x c=1,2,4
//  - pages=linear|shuffle (bijective full-pool permutation to expose TLB effects)
//  - Outer loops: (seq_len, c_users); inner loop: stock -> var1..varN -> stock_end
//    so every variant sees identical KV state and drift vs bracketed stock is reported.
//  - Works with --bench-layers 2..62 for fast 4-layer (~6s) or full 62-layer runs
//  - Runtime switches between steps without server restart:
//      g_bench_n_layers, g_step_bench_active, cb_bench_ts_mode
//  - True concurrent per-GPU completion timestamps (step-end, per-layer, post-attn)
//  - Sysfs GPU NUMA node + /proc/self/numa_maps GTT buffer placement + CPU affinity
//  - Exact argmax parity check vs bracketed stock on every (seq_len, c_users) config
//  - Refuses to run if PLASM_KPROF is set; clean SIGINT/SIGTERM drain between steps;
//    returns 2 on any negative muse_cb_forward_816b rc (idle hold after a GPU wait timeout).
// ============================================================================
#include <stdint.h>
#include <stddef.h>

#ifdef MS_SPX_TP4
#define SB_MAX_REQS       64u
#define SB_KV_POOL_PAGES  262144u
#define SB_MAX_PAGES_REQ  66560u
#else
#define SB_MAX_REQS       128u
#define SB_KV_POOL_PAGES  40960u
#define SB_MAX_PAGES_REQ  640u
#endif

#define SB_MAX_GPUS       8u
#define SB_MAX_LAYERS     62u
#define SB_DF_LAYERS      5u
#define SB_DF_GROUPS      8u
#define SB_MAX_M          512u
#define SB_MAX_LENS       8u
#define SB_MAX_CS         8u
#define SB_MAX_VARS       16u
#define SB_MAX_ITERS      32u
#define SB_B_TOKENS       8u

#define SB_SYS_READ          0L
#define SB_SYS_WRITE         1L
#define SB_SYS_CLOSE         3L
#define SB_SYS_RT_SIGACTION  13L
#define SB_SYS_GETPID        39L
#define SB_SYS_SCHED_GETAFF  204L
#define SB_SYS_OPENAT        257L
#define SB_AT_FDCWD          (-100L)
#define SB_O_RDONLY          0L
#define SB_SIGHUP            1
#define SB_SIGINT            2
#define SB_SIGTERM           15
#define SB_SIG_IGN           ((void (*)(int))1)
#define SB_SA_RESTORER       0x04000000UL

typedef struct {
    uint32_t tok_offset;
    uint32_t seq_pos;
    uint32_t req_slot;
    uint32_t tile_m;
} SbAttnTileDesc;

typedef struct {
    const uint32_t       *tok_ids;
    const uint64_t       *tok_meta;
    const SbAttnTileDesc *attn_tiles;
    const uint32_t       *bt_full;
    const uint32_t       *bt_swa;
    uint32_t             *out_preds;
    uint32_t              M;
    uint32_t              n_tiles;
    uint32_t              max_reqs;
    uint32_t              max_pages_req;
    uint32_t              capture_taps;
    uint32_t              lm_start_tok;
    uint64_t              n_decode_reqs;
    const uint32_t       *lm_row_idx;
    uint32_t              n_lm;
    uint32_t              _pad_lm;
} SbCbFwdArgs;

typedef struct {
    const uint32_t *ctx_src_idx;
    const uint64_t *ctx_tok_meta;
    const uint32_t *cur_toks;
    const void     *req_slots;      // u64[c_draft] on TP4, u32[c_draft] on TP8
    const void     *req_base_pos;   // u64[c_draft] on TP4, u32[c_draft] on TP8
    uint32_t       *out_draft_ids;
    uint32_t        n_ctx;
    uint32_t        c_draft;
} SbCbDfArgs;

typedef struct {
    char     name[32];
    uint32_t swa_splits;
    uint32_t full_splits;
    uint32_t meta_vram;
    uint32_t m8_qkv;
    uint32_t m8_b;
    uint32_t s3_mode;
    uint32_t s4_mode;
    uint32_t s7_mode;
    uint32_t df_s4_mode;
} SbVariant;

typedef struct {
    uint32_t  lens[SB_MAX_LENS];
    uint32_t  n_lens;
    uint32_t  cs[SB_MAX_CS];
    uint32_t  n_cs;
    SbVariant vars[SB_MAX_VARS];
    uint32_t  n_vars;
    uint32_t  warmup;
    uint32_t  iters;
    uint32_t  ts_iters;
    uint32_t  run_ts0;
    uint32_t  ts_mode;     // 0=none, 1=layer-end, 2=attn+layer-end / draft-groups
    uint32_t  check_parity;
    uint32_t  batch_b;     // tokens/user (default 8)
    uint32_t  page_shuffle;// 0=linear, 1=bijective shuffle
    uint32_t  draft_mode;  // 0=target only, 1=target+draft, 2=draft only
    uint32_t  draft_ring;  // synthetic draft ring length (default 2048)
} SbSpec;

typedef struct {
    uint64_t p50_ns;
    uint64_t tot_p50_ns;
    uint64_t host_p50_ns;
    int32_t  diff_idx;
    uint32_t got_tok;
    uint32_t ref_tok;
} SbRunResult;

// External symbols from muse_main.asm, muse_batch_816b.asm, kfd_mgpu.asm
extern int32_t  g_n_gpus;
extern void    *g_dflash2_dir;
extern uint32_t g_bench_n_layers;
extern uint32_t g_step_bench_active;
extern uint32_t cb_bench_ts_mode;

extern void    *cb_shared_meta;
extern uint64_t cb_fwd_entry_ns;
extern uint64_t cb_step_t0_ns;
extern uint64_t cb_step_gpu_ns[SB_MAX_GPUS];
extern uint64_t cb_emb_gpu_ns[SB_MAX_GPUS];
extern uint64_t cb_layer_t0_ns[SB_MAX_LAYERS];
extern uint64_t cb_attn_gpu_ns[SB_MAX_LAYERS * SB_MAX_GPUS];
extern uint64_t cb_attn_done_ns[SB_MAX_LAYERS];
extern uint64_t cb_layer_gpu_ns[SB_MAX_LAYERS * SB_MAX_GPUS];
extern uint64_t cb_df_emb_gpu_ns[SB_MAX_GPUS];
extern uint64_t cb_df_grp_t0_ns[SB_DF_LAYERS * SB_DF_GROUPS];
extern uint64_t cb_df_grp_gpu_ns[SB_DF_LAYERS * SB_DF_GROUPS * SB_MAX_GPUS];
extern uint64_t cb_df_lm_t0_ns;
extern uint64_t cb_df_lm_gpu_ns[SB_MAX_GPUS];

extern void    *kfd_mgpu_alloc_shared(uint64_t bytes);
extern int32_t  muse_cb_init(void);
extern int32_t  muse_cb_forward_816b(const SbCbFwdArgs *args);
extern int32_t  muse_cb_dflash2_step(const SbCbDfArgs *args);
#ifdef CB_WTRACE
extern volatile uint32_t g_wtrace_paused;
extern uint32_t g_prof_step;
extern void wtrace_step_boundary(void);
extern void wtrace_begin_case(uint32_t expected_steps);
extern int  wtrace_end_case(uint32_t expected_steps);
#endif

static inline int64_t sb_sc1(int64_t n, int64_t a1) {
    int64_t ret;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(n), "D"(a1) : "rcx", "r11", "memory");
    return ret;
}
static inline int64_t sb_sc3(int64_t n, int64_t a1, int64_t a2, int64_t a3) {
    int64_t ret;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(n), "D"(a1), "S"(a2), "d"(a3) : "rcx", "r11", "memory");
    return ret;
}
static inline int64_t sb_sc4(int64_t n, int64_t a1, int64_t a2, int64_t a3, int64_t a4) {
    int64_t ret;
    register int64_t r10 __asm__("r10") = a4;
    __asm__ volatile("syscall" : "=a"(ret) : "a"(n), "D"(a1), "S"(a2), "d"(a3), "r"(r10) : "rcx", "r11", "memory");
    return ret;
}

static volatile uint32_t sb_stop_flag = 0;

static void sb_sig_handler(int sig) {
    (void)sig;
    sb_stop_flag = 1;
}

__attribute__((naked)) static void sb_sig_restorer(void) {
    __asm__ volatile("mov $15, %eax\n\tsyscall\n");
}

typedef struct {
    void (*sa_handler)(int);
    uint64_t sa_flags;
    void (*sa_restorer)(void);
    uint64_t sa_mask;
} SbKernelSigaction;

static void sb_install_signals(void) {
    SbKernelSigaction sa;
    sa.sa_handler = sb_sig_handler;
    sa.sa_flags = SB_SA_RESTORER;
    sa.sa_restorer = sb_sig_restorer;
    sa.sa_mask = 0;
    sb_sc4(SB_SYS_RT_SIGACTION, SB_SIGINT, (int64_t)&sa, 0, 8);
    sb_sc4(SB_SYS_RT_SIGACTION, SB_SIGTERM, (int64_t)&sa, 0, 8);
}

static void sb_ignore_fault_signals(void) {
    SbKernelSigaction sa;
    sa.sa_handler = SB_SIG_IGN;
    sa.sa_flags = 0;
    sa.sa_restorer = 0;
    sa.sa_mask = 0;
    sb_sc4(SB_SYS_RT_SIGACTION, SB_SIGHUP, (int64_t)&sa, 0, 8);
    sb_sc4(SB_SYS_RT_SIGACTION, SB_SIGINT, (int64_t)&sa, 0, 8);
    sb_sc4(SB_SYS_RT_SIGACTION, SB_SIGTERM, (int64_t)&sa, 0, 8);
}

static char     sb_out_buf[4096];
static uint32_t sb_out_pos = 0;

static void sb_flush(void) {
    uint32_t off = 0;
    while (off < sb_out_pos) {
        int64_t w = sb_sc3(SB_SYS_WRITE, 1, (int64_t)(sb_out_buf + off), (int64_t)(sb_out_pos - off));
        if (w <= 0) break;
        off += (uint32_t)w;
    }
    sb_out_pos = 0;
}

static void sb_putc(char c) {
    if (sb_out_pos >= sizeof(sb_out_buf)) sb_flush();
    sb_out_buf[sb_out_pos++] = c;
    if (c == '\n') sb_flush();
}

static void sb_puts(const char *s) {
    while (*s) sb_putc(*s++);
}

static void sb_put_u64(uint64_t v) {
    char tmp[24];
    uint32_t n = 0;
    if (v == 0) {
        sb_putc('0');
        return;
    }
    while (v > 0 && n < sizeof(tmp)) {
        tmp[n++] = (char)('0' + (v % 10u));
        v /= 10u;
    }
    while (n > 0) sb_putc(tmp[--n]);
}

static void sb_put_i64(int64_t v) {
    if (v < 0) {
        sb_putc('-');
        sb_put_u64((uint64_t)(-(v + 1)) + 1u);
    } else {
        sb_put_u64((uint64_t)v);
    }
}

static void sb_put_hex64(uint64_t v) {
    static const char hex[] = "0123456789abcdef";
    sb_puts("0x");
    int started = 0;
    for (int sh = 60; sh >= 0; sh -= 4) {
        uint32_t d = (uint32_t)((v >> sh) & 0xFu);
        if (d || started || sh == 0) {
            sb_putc(hex[d]);
            started = 1;
        }
    }
}

static void sb_put_ms3(uint64_t ns) {
    uint64_t us = (ns + 500u) / 1000u;
    uint64_t ms = us / 1000u;
    uint64_t frac = us % 1000u;
    sb_put_u64(ms);
    sb_putc('.');
    sb_putc((char)('0' + (frac / 100u)));
    sb_putc((char)('0' + ((frac / 10u) % 10u)));
    sb_putc((char)('0' + (frac % 10u)));
}

static void sb_put_us1(uint64_t ns) {
    uint64_t t10 = (ns + 50u) / 100u;
    sb_put_u64(t10 / 10u);
    sb_putc('.');
    sb_putc((char)('0' + (t10 % 10u)));
}

static void sb_put_signed_us1(int64_t diff_ns) {
    if (diff_ns < 0) {
        sb_putc('-');
        sb_put_us1((uint64_t)(-(diff_ns + 1)) + 1u);
    } else {
        sb_putc('+');
        sb_put_us1((uint64_t)diff_ns);
    }
}

static uint32_t sb_streq(const char *a, const char *b) {
    while (*a && *b) {
        if (*a != *b) return 0;
        a++;
        b++;
    }
    return (*a == 0 && *b == 0);
}

static uint32_t sb_starts(const char *s, const char *pfx) {
    while (*pfx) {
        if (*s != *pfx) return 0;
        s++;
        pfx++;
    }
    return 1;
}

static void sb_strcpy_n(char *dst, const char *src, uint32_t cap) {
    uint32_t i = 0;
    if (cap == 0) return;
    while (src[i] && i + 1 < cap) {
        dst[i] = src[i];
        i++;
    }
    dst[i] = 0;
}

static uint32_t sb_parse_u32_span(const char *s, const char *end, uint32_t *out) {
    if (s >= end) return 0;
    uint64_t v = 0;
    while (s < end) {
        if (*s < '0' || *s > '9') return 0;
        v = v * 10u + (uint64_t)(*s - '0');
        if (v > 0xFFFFFFFFULL) return 0;
        s++;
    }
    *out = (uint32_t)v;
    return 1;
}

static int64_t sb_read_file(const char *path, char *buf, uint32_t cap) {
    int64_t fd = sb_sc4(SB_SYS_OPENAT, SB_AT_FDCWD, (int64_t)path, SB_O_RDONLY, 0);
    if (fd < 0) return -1;
    uint32_t tot = 0;
    while (tot + 1 < cap) {
        int64_t r = sb_sc3(SB_SYS_READ, fd, (int64_t)(buf + tot), (int64_t)(cap - 1 - tot));
        if (r <= 0) break;
        tot += (uint32_t)r;
    }
    sb_sc1(SB_SYS_CLOSE, fd);
    buf[tot] = 0;
    return (int64_t)tot;
}

static uint32_t sb_kprof_is_set(void) {
    static char env_buf[16384];
    int64_t n = sb_read_file("/proc/self/environ", env_buf, sizeof(env_buf));
    if (n <= 0) return 0;
    int64_t i = 0;
    while (i < n) {
        if (sb_starts(env_buf + i, "PLASM_KPROF=")) {
            const char *val = env_buf + i + 12;
            if (val[0] != 0 && !(val[0] == '0' && val[1] == 0)) return 1;
        }
        while (i < n && env_buf[i] != 0) i++;
        i++;
    }
    return 0;
}

static void sb_print_affinity(void) {
    uint64_t mask[16];
    for (uint32_t i = 0; i < 16; i++) mask[i] = 0;
    int64_t rc = sb_sc3(SB_SYS_SCHED_GETAFF, 0, (int64_t)sizeof(mask), (int64_t)mask);
    if (rc <= 0) {
        sb_puts("unknown");
        return;
    }
    uint32_t n_bits = (uint32_t)rc * 8u;
    if (n_bits > 1024u) n_bits = 1024u;
    uint32_t first = 1;
    uint32_t c = 0;
    while (c < n_bits) {
        if (!((mask[c >> 6] >> (c & 63u)) & 1ULL)) {
            c++;
            continue;
        }
        uint32_t s = c;
        while (c + 1 < n_bits && ((mask[(c + 1) >> 6] >> ((c + 1) & 63u)) & 1ULL)) c++;
        if (!first) sb_putc(',');
        first = 0;
        sb_put_u64(s);
        if (c > s) {
            sb_putc('-');
            sb_put_u64(c);
        }
        c++;
    }
    if (first) sb_puts("none");
}

static void sb_report_sysfs_gpu_numa(void) {
    char path[96];
    char num_buf[64];
    uint32_t found = 0;
    for (uint32_t card = 0; card < 16; card++) {
        uint32_t p = 0;
        const char *a = "/sys/class/drm/card";
        while (*a) path[p++] = *a++;
        if (card >= 10) path[p++] = (char)('0' + (card / 10u));
        path[p++] = (char)('0' + (card % 10u));
        const char *b = "/device/numa_node";
        while (*b) path[p++] = *b++;
        path[p] = 0;

        int64_t n = sb_read_file(path, num_buf, sizeof(num_buf));
        if (n <= 0) continue;
        while (n > 0 && (num_buf[n - 1] == '\n' || num_buf[n - 1] == '\r' || num_buf[n - 1] == ' ')) {
            num_buf[--n] = 0;
        }
        found++;
        sb_puts("SB_GPU_NUMA drm_card=");
        sb_put_u64(card);
        sb_puts(" numa_node=");
        sb_puts(num_buf);
        sb_putc('\n');
    }
    if (!found) {
        sb_puts("SB_GPU_NUMA sysfs=unavailable\n");
    }
}

static uint32_t sb_parse_hex_prefix(const char *s, uint64_t *out) {
    uint64_t v = 0;
    uint32_t nd = 0;
    while (*s) {
        char c = *s;
        uint32_t d;
        if (c >= '0' && c <= '9') d = (uint32_t)(c - '0');
        else if (c >= 'a' && c <= 'f') d = (uint32_t)(c - 'a' + 10);
        else if (c >= 'A' && c <= 'F') d = (uint32_t)(c - 'A' + 10);
        else break;
        v = (v << 4) | d;
        nd++;
        s++;
    }
    *out = v;
    return nd;
}

static void sb_report_buf_numa(const char *name, const void *ptr) {
    static char maps_buf[65536];
    uint64_t addr = (uint64_t)(uintptr_t)ptr;
    sb_puts("SB_BUF_NUMA name=");
    sb_puts(name);
    sb_puts(" addr=");
    sb_put_hex64(addr);

    if (addr == 0) {
        sb_puts(" numa=null\n");
        return;
    }
    int64_t fd = sb_sc4(SB_SYS_OPENAT, SB_AT_FDCWD, (int64_t)"/proc/self/numa_maps", SB_O_RDONLY, 0);
    if (fd < 0) {
        sb_puts(" numa=unavailable\n");
        return;
    }
    uint64_t best_start = 0;
    char best_line[160];
    best_line[0] = 0;

    uint32_t carry = 0;
    for (;;) {
        int64_t r = sb_sc3(SB_SYS_READ, fd, (int64_t)(maps_buf + carry), (int64_t)(sizeof(maps_buf) - 1 - carry));
        if (r <= 0) break;
        uint32_t len = carry + (uint32_t)r;
        maps_buf[len] = 0;

        uint32_t ls = 0;
        for (uint32_t i = 0; i < len; i++) {
            if (maps_buf[i] != '\n') continue;
            maps_buf[i] = 0;
            uint64_t vma_start = 0;
            if (sb_parse_hex_prefix(maps_buf + ls, &vma_start) > 0) {
                if (vma_start <= addr && vma_start >= best_start) {
                    best_start = vma_start;
                    sb_strcpy_n(best_line, maps_buf + ls, sizeof(best_line));
                }
            }
            ls = i + 1;
        }
        carry = len - ls;
        if (carry > 0 && carry < sizeof(maps_buf) - 1) {
            for (uint32_t k = 0; k < carry; k++) maps_buf[k] = maps_buf[ls + k];
        } else {
            carry = 0;
        }
    }
    sb_sc1(SB_SYS_CLOSE, fd);

    if (best_line[0]) {
        sb_puts(" vma_line=\"");
        sb_puts(best_line);
        sb_puts("\"\n");
    } else {
        sb_puts(" numa=not_found\n");
    }
}

static void sb_sort_u64(uint64_t *a, uint32_t n) {
    for (uint32_t i = 1; i < n; i++) {
        uint64_t key = a[i];
        uint32_t j = i;
        while (j > 0 && a[j - 1] > key) {
            a[j] = a[j - 1];
            j--;
        }
        a[j] = key;
    }
}

static uint64_t sb_pct_u64(const uint64_t *sorted, uint32_t n, uint32_t p) {
    if (n == 0) return 0;
    uint32_t idx = ((n - 1u) * p + 50u) / 100u;
    if (idx >= n) idx = n - 1u;
    return sorted[idx];
}

static uint32_t sb_parse_variant(const char *s, const char *end, SbVariant *v) {
    uint32_t len = (uint32_t)(end - s);
    if (len == 0 || len >= sizeof(v->name)) return 0;
    for (uint32_t i = 0; i < len; i++) v->name[i] = s[i];
    v->name[len] = 0;
    v->swa_splits = 0;
    v->full_splits = 0;
    v->meta_vram = 0;
    v->m8_qkv = 0;
    v->m8_b = 0;
    v->s3_mode = 1;
    v->s4_mode = 0;
    v->s7_mode = 0;
    v->df_s4_mode = 0;

    if (sb_streq(v->name, "stock") || sb_streq(v->name, "stock_end")) return 1;
    return 0;
}

static void sb_init_default_spec(SbSpec *sp) {
    sp->lens[0] = 1024;
    sp->lens[1] = 74000;
    sp->lens[2] = 290000;
    sp->lens[3] = 366000;
    sp->lens[4] = 549000;
    sp->n_lens = 5;

    sp->cs[0] = 1;
    sp->cs[1] = 2;
    sp->cs[2] = 4;
    sp->n_cs = 3;

    sp->n_vars = 0;
    sb_parse_variant("stock", "stock" + 5, &sp->vars[sp->n_vars++]);

    sp->warmup = 2;
    sp->iters = 10;
    sp->ts_iters = 5;
    sp->run_ts0 = 1;
    sp->ts_mode = 2;
    sp->check_parity = 1;
    sp->batch_b = SB_B_TOKENS;
    sp->page_shuffle = 0;
    sp->draft_mode = 0;
    sp->draft_ring = 2048u;
}

static uint32_t sb_parse_spec(const char *spec_str, SbSpec *sp) {
    sb_init_default_spec(sp);
    if (!spec_str || !spec_str[0]) return 0;
    if (sb_streq(spec_str, "default")) return 1;

    uint32_t n_fields = 0;
    uint32_t explicit_lens = 0;
    const char *p = spec_str;
    while (*p) {
        while (*p == ';' || *p == ' ') p++;
        if (!*p) break;
        const char *semi = p;
        while (*semi && *semi != ';') semi++;
        const char *eq = p;
        while (eq < semi && *eq != '=') eq++;
        if (eq == semi) return 0;

        const char *val = eq + 1;
        uint32_t klen = (uint32_t)(eq - p);
        uint32_t vlen = (uint32_t)(semi - val);
        if (klen == 0 || vlen == 0) return 0;
        n_fields++;
        if (klen == 4 && sb_starts(p, "lens")) {
            sp->n_lens = 0;
            explicit_lens = 1;
            const char *q = val;
            while (q < semi) {
                const char *c = q;
                while (c < semi && *c != ',') c++;
                uint32_t lv = 0;
                if (sp->n_lens >= SB_MAX_LENS || !sb_parse_u32_span(q, c, &lv) || lv == 0) return 0;
                sp->lens[sp->n_lens++] = lv;
                q = (c < semi) ? (c + 1) : semi;
            }
            if (sp->n_lens == 0) return 0;
        } else if (klen == 2 && sb_starts(p, "cs")) {
            sp->n_cs = 0;
            const char *q = val;
            while (q < semi) {
                const char *c = q;
                while (c < semi && *c != ',') c++;
                uint32_t cv = 0;
                if (sp->n_cs >= SB_MAX_CS || !sb_parse_u32_span(q, c, &cv) || cv == 0 || cv > SB_MAX_REQS) return 0;
                sp->cs[sp->n_cs++] = cv;
                q = (c < semi) ? (c + 1) : semi;
            }
            if (sp->n_cs == 0) return 0;
        } else if (klen == 8 && sb_starts(p, "variants")) {
            sp->n_vars = 0;
            const char *q = val;
            while (q < semi) {
                const char *c = q;
                while (c < semi && *c != ',') c++;
                if (sp->n_vars >= SB_MAX_VARS || !sb_parse_variant(q, c, &sp->vars[sp->n_vars])) return 0;
                sp->n_vars++;
                q = (c < semi) ? (c + 1) : semi;
            }
            if (sp->n_vars == 0) return 0;
        } else if (klen == 6 && sb_starts(p, "warmup")) {
            if (!sb_parse_u32_span(val, semi, &sp->warmup) || sp->warmup > 32u) return 0;
        } else if (klen == 5 && sb_starts(p, "iters")) {
            if (!sb_parse_u32_span(val, semi, &sp->iters) || sp->iters == 0 || sp->iters > SB_MAX_ITERS) return 0;
        } else if (klen == 8 && sb_starts(p, "ts_iters")) {
            if (!sb_parse_u32_span(val, semi, &sp->ts_iters) || sp->ts_iters == 0 || sp->ts_iters > SB_MAX_ITERS) return 0;
        } else if (klen == 2 && sb_starts(p, "ts")) {
            sp->run_ts0 = 0;
            sp->ts_mode = 0;
            const char *q = val;
            while (q < semi) {
                const char *c = q;
                while (c < semi && *c != ',') c++;
                uint32_t tv = 0;
                if (!sb_parse_u32_span(q, c, &tv) || tv > 2u) return 0;
                if (tv == 0) sp->run_ts0 = 1;
                else sp->ts_mode = tv;
                q = (c < semi) ? (c + 1) : semi;
            }
        } else if (klen == 6 && sb_starts(p, "parity")) {
            if (!sb_parse_u32_span(val, semi, &sp->check_parity) || sp->check_parity > 1u) return 0;
        } else if (klen == 5 && sb_starts(p, "pages")) {
            if (vlen == 6 && sb_starts(val, "linear")) sp->page_shuffle = 0;
            else if (vlen == 7 && sb_starts(val, "shuffle")) sp->page_shuffle = 1;
            else return 0;
        } else if (klen == 5 && sb_starts(p, "draft")) {
            if (vlen == 4 && sb_starts(val, "only")) sp->draft_mode = 2u;
            else if (!sb_parse_u32_span(val, semi, &sp->draft_mode) || sp->draft_mode > 2u) return 0;
        } else if (klen == 4 && sb_starts(p, "ring")) {
            if (!sb_parse_u32_span(val, semi, &sp->draft_ring) || sp->draft_ring > 2048u) return 0;
        } else if (klen == 1 && p[0] == 'b') {
            if (!sb_parse_u32_span(val, semi, &sp->batch_b) || sp->batch_b == 0 || sp->batch_b > 8u) return 0;
        } else {
            return 0;
        }
        p = semi;
    }
    if (n_fields == 0) return 0;
    if (explicit_lens) {
        uint64_t max_seq = (uint64_t)SB_MAX_PAGES_REQ * 16ULL - (uint64_t)sp->batch_b;
        for (uint32_t i = 0; i < sp->n_lens; i++) {
            if ((uint64_t)sp->lens[i] > max_seq) return 0;
        }
    }
    return 1;
}

int32_t muse_step_bench_validate_spec(const char *spec_str) {
    SbSpec sp;
    return sb_parse_spec(spec_str, &sp) ? 0 : 1;
}

static void sb_apply_variant(const SbVariant *v) {
    (void)v;
}

static uint32_t sb_is_full_layer(uint32_t l) {
    return ((l & 3u) == 1u) ? 1u : 0u;
}

static uint32_t       sb_tok_ids[SB_MAX_M];
static uint64_t       sb_tok_meta[SB_MAX_M];
static SbAttnTileDesc sb_attn_tiles[SB_MAX_REQS];
static uint32_t       sb_out_preds[SB_MAX_M];
static uint32_t       sb_cfg_ref_preds[SB_MAX_M];

static uint64_t       sb_step_samples[SB_MAX_GPUS][SB_MAX_ITERS];
static uint64_t       sb_max_samples[SB_MAX_ITERS];
static uint64_t       sb_host_samples[SB_MAX_ITERS];
static uint64_t       sb_tot_samples[SB_MAX_ITERS];
static uint64_t       sb_layer_attn_samp[SB_MAX_LAYERS][SB_MAX_GPUS][SB_MAX_ITERS];
static uint64_t       sb_layer_moe_samp[SB_MAX_LAYERS][SB_MAX_GPUS][SB_MAX_ITERS];
static uint64_t       sb_layer_tot_samp[SB_MAX_LAYERS][SB_MAX_GPUS][SB_MAX_ITERS];

static uint32_t       sb_df_cur_toks[SB_MAX_REQS];
static uint64_t       sb_df_req_slots64[SB_MAX_REQS];
static uint64_t       sb_df_req_basepos64[SB_MAX_REQS];
static uint32_t       sb_df_req_slots32[SB_MAX_REQS];
static uint32_t       sb_df_req_basepos32[SB_MAX_REQS];
static uint32_t       sb_df_out_ids[SB_MAX_M];
static uint32_t       sb_df_ref_ids[SB_MAX_M];
static uint64_t       sb_df_emb_samp[SB_MAX_GPUS][SB_MAX_ITERS];
static uint64_t       sb_df_grp_samp[SB_DF_LAYERS][SB_DF_GROUPS][SB_MAX_GPUS][SB_MAX_ITERS];
static uint64_t       sb_df_lm_samp[SB_MAX_GPUS][SB_MAX_ITERS];

static uint64_t sb_fnv1a_u32(const uint32_t *a, uint32_t n) {
    uint64_t h = 1469598103934665603ULL;
    for (uint32_t i = 0; i < n; i++) {
        h ^= (uint64_t)a[i];
        h *= 1099511628211ULL;
    }
    return h;
}

// Bijective permutation of [0 .. SB_KV_POOL_PAGES - 1]:
// gcd(161803, 262144) == 1 and gcd(161803, 40960) == 1 -> zero collisions!
static uint32_t sb_map_full_page(uint32_t linear_idx, uint32_t shuffle) {
    if (!shuffle) return linear_idx;
    return (uint32_t)(((uint64_t)linear_idx * 161803ULL + 31337ULL) % (uint64_t)SB_KV_POOL_PAGES);
}

static uint32_t sb_setup_synthetic_batch(
    uint32_t *bt_full, uint32_t *bt_swa,
    uint32_t seq_len, uint32_t c_users, uint32_t batch_b, uint32_t page_shuffle,
    SbCbFwdArgs *args)
{
    uint32_t M = c_users * batch_b;
    if (c_users == 0 || c_users > SB_MAX_REQS || M > SB_MAX_M) return 0;

    uint64_t max_seq = (uint64_t)SB_MAX_PAGES_REQ * 16ULL - (uint64_t)batch_b;
    if (seq_len == 0 || (uint64_t)seq_len > max_seq) return 0;
    uint64_t n_pages64 = ((uint64_t)seq_len + (uint64_t)batch_b + 15ULL) >> 4;
    if (n_pages64 == 0 || n_pages64 > (uint64_t)SB_MAX_PAGES_REQ) return 0;
    uint32_t n_pages = (uint32_t)n_pages64;
    if ((uint64_t)c_users * (uint64_t)n_pages > (uint64_t)SB_KV_POOL_PAGES) return 0;
    if ((uint64_t)c_users * 256ULL > (uint64_t)SB_KV_POOL_PAGES) return 0;

    uint32_t next_full_page = 0;
    for (uint32_t u = 0; u < c_users; u++) {
        uint32_t row_base = u * SB_MAX_PAGES_REQ;
        for (uint32_t p = 0; p < n_pages; p++) {
            bt_full[row_base + p] = sb_map_full_page(next_full_page++, page_shuffle);
            bt_swa[row_base + p] = u * 256u + (p & 255u);
        }
        sb_attn_tiles[u].tok_offset = u * batch_b;
        sb_attn_tiles[u].seq_pos = seq_len;
        sb_attn_tiles[u].req_slot = u;
        sb_attn_tiles[u].tile_m = batch_b;

        for (uint32_t j = 0; j < batch_b; j++) {
            uint32_t idx = u * batch_b + j;
            sb_tok_ids[idx] = 1000u + u * 97u + j * 13u;
            sb_tok_meta[idx] = ((uint64_t)u << 32) | (uint64_t)(seq_len + j);
            sb_out_preds[idx] = 0;
        }
    }

    args->tok_ids = sb_tok_ids;
    args->tok_meta = sb_tok_meta;
    args->attn_tiles = sb_attn_tiles;
    args->bt_full = bt_full;
    args->bt_swa = bt_swa;
    args->out_preds = sb_out_preds;
    args->M = M;
    args->n_tiles = c_users;
    args->max_reqs = SB_MAX_REQS;
    args->max_pages_req = SB_MAX_PAGES_REQ;
    args->capture_taps = 0;
    args->lm_start_tok = 0;
    args->n_decode_reqs = (uint64_t)c_users;
    args->lm_row_idx = (const uint32_t *)0;
    args->n_lm = 0;
    args->_pad_lm = 0;
    return 1;
}

static void sb_print_u64_arr_ms3(const uint64_t *vals, uint32_t n) {
    sb_putc('[');
    for (uint32_t i = 0; i < n; i++) {
        if (i) sb_putc(',');
        sb_put_ms3(vals[i]);
    }
    sb_putc(']');
}

static void sb_print_u64_arr_us1(const uint64_t *vals, uint32_t n) {
    sb_putc('[');
    for (uint32_t i = 0; i < n; i++) {
        if (i) sb_putc(',');
        sb_put_us1(vals[i]);
    }
    sb_putc(']');
}

// Build bracketed variant schedule: [stock, non-stock requested variants..., stock_end]
static uint32_t sb_build_bracket_list(const SbSpec *sp, SbVariant *out_list) {
    uint32_t n = 0;
    sb_parse_variant("stock", "stock" + 5, &out_list[n++]);
    for (uint32_t i = 0; i < sp->n_vars && n + 1 < SB_MAX_VARS + 2u; i++) {
        if (sb_streq(sp->vars[i].name, "stock") || sb_streq(sp->vars[i].name, "stock_end")) continue;
        out_list[n++] = sp->vars[i];
    }
    sb_parse_variant("stock_end", "stock_end" + 9, &out_list[n++]);
    return n;
}

// Run one variant at (seq_len, c_users) in ts=0 mode.
// Returns 0=ok, 2=GPU wait fault.
static int32_t sb_run_one_ts0(
    const SbVariant *v, const SbCbFwdArgs *args, uint32_t seq_len, uint32_t c_users,
    uint32_t n_gpus, uint32_t warmup, uint32_t iters, uint32_t check_parity,
    uint32_t is_ref_capture, uint32_t page_shuffle, SbRunResult *out_res)
{
    sb_apply_variant(v);
    cb_bench_ts_mode = 0;
#ifdef CB_WTRACE
    g_wtrace_paused = 1u;
#endif

    for (uint32_t w = 0; w < warmup && !sb_stop_flag; w++) {
        int32_t rc = muse_cb_forward_816b(args);
        if (rc < 0) {
            sb_puts("WAIT FAILED stage=warmup var=");
            sb_puts(v->name);
            sb_puts(" seq=");
            sb_put_u64(seq_len);
            sb_puts(" c=");
            sb_put_u64(c_users);
            sb_puts(" rc=");
            sb_put_i64(rc);
            sb_putc('\n');
            sb_ignore_fault_signals();
            return 2;
        }
    }
    if (sb_stop_flag) return 0;

#ifdef CB_WTRACE
    g_prof_step = 0u;
    wtrace_begin_case(iters);
#endif
    uint32_t done_it = 0;
    uint64_t sum_max_ns = 0;
    for (uint32_t it = 0; it < iters && !sb_stop_flag; it++) {
#ifdef CB_WTRACE
        wtrace_step_boundary();
#endif
        int32_t rc = muse_cb_forward_816b(args);
        if (rc < 0) {
            sb_puts("WAIT FAILED stage=step var=");
            sb_puts(v->name);
            sb_puts(" seq=");
            sb_put_u64(seq_len);
            sb_puts(" c=");
            sb_put_u64(c_users);
            sb_puts(" rc=");
            sb_put_i64(rc);
            sb_putc('\n');
            sb_ignore_fault_signals();
            return 2;
        }
        uint64_t t_ent = cb_fwd_entry_ns;
        uint64_t t0 = cb_step_t0_ns;
        uint64_t host_dt = (t0 >= t_ent) ? (t0 - t_ent) : 0ULL;
        uint64_t mx = 0;
        uint64_t mx_tot = 0;
        for (uint32_t g = 0; g < n_gpus; g++) {
            uint64_t dt = (cb_step_gpu_ns[g] >= t0) ? (cb_step_gpu_ns[g] - t0) : 0ULL;
            uint64_t tot_dt = (cb_step_gpu_ns[g] >= t_ent) ? (cb_step_gpu_ns[g] - t_ent) : 0ULL;
            sb_step_samples[g][done_it] = dt;
            if (dt > mx) mx = dt;
            if (tot_dt > mx_tot) mx_tot = tot_dt;
        }
        sb_host_samples[done_it] = host_dt;
        sb_max_samples[done_it] = mx;
        sb_tot_samples[done_it] = mx_tot;
        sum_max_ns += mx;
        done_it++;
    }
#ifdef CB_WTRACE
    if (!sb_stop_flag && wtrace_end_case(done_it) != 0) return -1;
#endif
    if (done_it == 0) return 0;

    sb_sort_u64(sb_max_samples, done_it);
    sb_sort_u64(sb_host_samples, done_it);
    sb_sort_u64(sb_tot_samples, done_it);
    uint64_t p10 = sb_pct_u64(sb_max_samples, done_it, 10);
    uint64_t p50 = sb_pct_u64(sb_max_samples, done_it, 50);
    uint64_t p90 = sb_pct_u64(sb_max_samples, done_it, 90);
    uint64_t mean = sum_max_ns / done_it;
    uint64_t host_p50 = sb_pct_u64(sb_host_samples, done_it, 50);
    uint64_t tot_p50 = sb_pct_u64(sb_tot_samples, done_it, 50);

    uint64_t g_med[SB_MAX_GPUS];
    uint64_t g_min = ~0ULL;
    uint64_t g_max = 0ULL;
    for (uint32_t g = 0; g < n_gpus; g++) {
        sb_sort_u64(sb_step_samples[g], done_it);
        g_med[g] = sb_pct_u64(sb_step_samples[g], done_it, 50);
        if (g_med[g] < g_min) g_min = g_med[g];
        if (g_med[g] > g_max) g_max = g_med[g];
    }
    uint64_t spread_ns = (g_max >= g_min) ? (g_max - g_min) : 0ULL;

    uint32_t M = args->M;
    uint64_t phash = sb_fnv1a_u32(sb_out_preds, M);
    int32_t diff_idx = -1;
    uint32_t got_tok = 0, ref_tok = 0;
    if (check_parity) {
        if (is_ref_capture) {
            for (uint32_t m = 0; m < M; m++) sb_cfg_ref_preds[m] = sb_out_preds[m];
        } else {
            for (uint32_t m = 0; m < M; m++) {
                if (sb_out_preds[m] != sb_cfg_ref_preds[m]) {
                    diff_idx = (int32_t)m;
                    got_tok = sb_out_preds[m];
                    ref_tok = sb_cfg_ref_preds[m];
                    break;
                }
            }
        }
    }

    out_res->p50_ns = p50;
    out_res->tot_p50_ns = tot_p50;
    out_res->host_p50_ns = host_p50;
    out_res->diff_idx = diff_idx;
    out_res->got_tok = got_tok;
    out_res->ref_tok = ref_tok;

    sb_puts("SB_STEP var=");
    sb_puts(v->name);
    sb_puts(" pages=");
    sb_puts(page_shuffle ? "shuffle" : "linear");
    sb_puts(" seq=");
    sb_put_u64(seq_len);
    sb_puts(" c=");
    sb_put_u64(c_users);
    sb_puts(" M=");
    sb_put_u64(M);
    sb_puts(" iters=");
    sb_put_u64(done_it);
    sb_puts(" p10_ms=");
    sb_put_ms3(p10);
    sb_puts(" p50_ms=");
    sb_put_ms3(p50);
    sb_puts(" p90_ms=");
    sb_put_ms3(p90);
    sb_puts(" mean_ms=");
    sb_put_ms3(mean);
    sb_puts(" host_p50_us=");
    sb_put_us1(host_p50);
    sb_puts(" tot_p50_ms=");
    sb_put_ms3(tot_p50);
    sb_puts(" gpu_p50_ms=");
    sb_print_u64_arr_ms3(g_med, n_gpus);
    sb_puts(" spread_us=");
    sb_put_us1(spread_ns);
    sb_puts(" sw=");
    sb_put_u64(v->swa_splits); sb_putc('/');
    sb_put_u64(v->full_splits); sb_putc('/');
    sb_put_u64(v->meta_vram); sb_putc('/');
    sb_put_u64(v->m8_qkv); sb_putc('/');
    sb_put_u64(v->m8_b); sb_putc('/');
    sb_put_u64(v->s3_mode); sb_putc('/');
    sb_put_u64(v->s4_mode); sb_putc('/');
    sb_put_u64(v->s7_mode);
    sb_puts(" preds_hash=");
    sb_put_hex64(phash);
    if (check_parity) {
        if (diff_idx < 0) {
            sb_puts(" parity=EXACT");
        } else {
            sb_puts(" parity=DIFF(idx=");
            sb_put_i64(diff_idx);
            sb_puts(",got=");
            sb_put_u64(got_tok);
            sb_puts(",ref=");
            sb_put_u64(ref_tok);
            sb_putc(')');
        }
    }
    sb_putc('\n');
    return 0;
}

static int32_t sb_run_one_ts_layers(
    const SbVariant *v, const SbCbFwdArgs *args, uint32_t seq_len, uint32_t c_users,
    uint32_t n_gpus, uint32_t n_layers, uint32_t ts_mode, uint32_t ts_iters)
{
    sb_apply_variant(v);
    cb_bench_ts_mode = ts_mode;
#ifdef CB_WTRACE
    g_wtrace_paused = 1u;
#endif

    int32_t wrc = muse_cb_forward_816b(args);
    if (wrc < 0) {
        sb_puts("WAIT FAILED stage=ts_warmup var=");
        sb_puts(v->name);
        sb_puts(" seq=");
        sb_put_u64(seq_len);
        sb_puts(" rc=");
        sb_put_i64(wrc);
        sb_putc('\n');
        sb_ignore_fault_signals();
        return 2;
    }

    uint32_t done_it = 0;
    for (uint32_t it = 0; it < ts_iters && !sb_stop_flag; it++) {
        int32_t rc = muse_cb_forward_816b(args);
        if (rc < 0) {
            sb_puts("WAIT FAILED stage=ts_step var=");
            sb_puts(v->name);
            sb_puts(" seq=");
            sb_put_u64(seq_len);
            sb_puts(" rc=");
            sb_put_i64(rc);
            sb_putc('\n');
            sb_ignore_fault_signals();
            return 2;
        }
        for (uint32_t l = 0; l < n_layers; l++) {
            uint64_t lt0 = cb_layer_t0_ns[l];
            uint64_t adone = cb_attn_done_ns[l];
            for (uint32_t g = 0; g < n_gpus; g++) {
                uint64_t l_end = cb_layer_gpu_ns[l * SB_MAX_GPUS + g];
                uint64_t tot_dt = (l_end >= lt0) ? (l_end - lt0) : 0ULL;
                sb_layer_tot_samp[l][g][done_it] = tot_dt;
                if (ts_mode >= 2u) {
                    uint64_t a_end = cb_attn_gpu_ns[l * SB_MAX_GPUS + g];
                    uint64_t a_dt = (a_end >= lt0) ? (a_end - lt0) : 0ULL;
                    uint64_t m_dt = (l_end >= adone) ? (l_end - adone) : 0ULL;
                    sb_layer_attn_samp[l][g][done_it] = a_dt;
                    sb_layer_moe_samp[l][g][done_it] = m_dt;
                } else {
                    sb_layer_attn_samp[l][g][done_it] = 0ULL;
                    sb_layer_moe_samp[l][g][done_it] = 0ULL;
                }
            }
        }
        done_it++;
    }
    if (done_it == 0) return 0;

    uint64_t swa_tot_sum[SB_MAX_GPUS] = {0};
    uint64_t full_tot_sum[SB_MAX_GPUS] = {0};
    uint64_t swa_attn_sum[SB_MAX_GPUS] = {0};
    uint64_t full_attn_sum[SB_MAX_GPUS] = {0};
    uint32_t swa_cnt = 0, full_cnt = 0;

    for (uint32_t l = 0; l < n_layers; l++) {
        uint64_t a_med[SB_MAX_GPUS], m_med[SB_MAX_GPUS], t_med[SB_MAX_GPUS];
        for (uint32_t g = 0; g < n_gpus; g++) {
            sb_sort_u64(sb_layer_tot_samp[l][g], done_it);
            t_med[g] = sb_pct_u64(sb_layer_tot_samp[l][g], done_it, 50);
            sb_sort_u64(sb_layer_attn_samp[l][g], done_it);
            a_med[g] = sb_pct_u64(sb_layer_attn_samp[l][g], done_it, 50);
            sb_sort_u64(sb_layer_moe_samp[l][g], done_it);
            m_med[g] = sb_pct_u64(sb_layer_moe_samp[l][g], done_it, 50);
        }
        uint32_t is_full = sb_is_full_layer(l);
        if (is_full) {
            full_cnt++;
            for (uint32_t g = 0; g < n_gpus; g++) {
                full_tot_sum[g] += t_med[g];
                full_attn_sum[g] += a_med[g];
            }
        } else {
            swa_cnt++;
            for (uint32_t g = 0; g < n_gpus; g++) {
                swa_tot_sum[g] += t_med[g];
                swa_attn_sum[g] += a_med[g];
            }
        }

        if (n_layers <= 8u || l <= 5u || l == n_layers - 1u) {
            sb_puts("SB_LAYER var=");
            sb_puts(v->name);
            sb_puts(" seq=");
            sb_put_u64(seq_len);
            sb_puts(" L=");
            sb_put_u64(l);
            sb_puts(" type=");
            sb_puts(is_full ? "FULL" : "SWA");
            if (ts_mode >= 2u) {
                sb_puts(" attn_us=");
                sb_print_u64_arr_us1(a_med, n_gpus);
                sb_puts(" moe_us=");
                sb_print_u64_arr_us1(m_med, n_gpus);
            }
            sb_puts(" tot_us=");
            sb_print_u64_arr_us1(t_med, n_gpus);
            sb_putc('\n');
        }
    }

    uint64_t swa_avg[SB_MAX_GPUS] = {0}, full_avg[SB_MAX_GPUS] = {0};
    uint64_t swa_a_avg[SB_MAX_GPUS] = {0}, full_a_avg[SB_MAX_GPUS] = {0};
    for (uint32_t g = 0; g < n_gpus; g++) {
        if (swa_cnt) {
            swa_avg[g] = swa_tot_sum[g] / swa_cnt;
            swa_a_avg[g] = swa_attn_sum[g] / swa_cnt;
        }
        if (full_cnt) {
            full_avg[g] = full_tot_sum[g] / full_cnt;
            full_a_avg[g] = full_attn_sum[g] / full_cnt;
        }
    }
    sb_puts("SB_LAYER_SUMMARY var=");
    sb_puts(v->name);
    sb_puts(" seq=");
    sb_put_u64(seq_len);
    sb_puts(" c=");
    sb_put_u64(c_users);
    sb_puts(" ts=");
    sb_put_u64(ts_mode);
    sb_puts(" swa_n=");
    sb_put_u64(swa_cnt);
    sb_puts(" full_n=");
    sb_put_u64(full_cnt);
    sb_puts(" swa_avg_us=");
    sb_print_u64_arr_us1(swa_avg, n_gpus);
    sb_puts(" full_avg_us=");
    sb_print_u64_arr_us1(full_avg, n_gpus);
    if (ts_mode >= 2u) {
        sb_puts(" swa_attn_avg_us=");
        sb_print_u64_arr_us1(swa_a_avg, n_gpus);
        sb_puts(" full_attn_avg_us=");
        sb_print_u64_arr_us1(full_a_avg, n_gpus);
    }
    sb_putc('\n');
    return 0;
}

static uint32_t sb_setup_synthetic_draft(uint32_t c_users, uint32_t ring_len, SbCbDfArgs *dargs) {
    if (c_users == 0 || c_users > SB_MAX_REQS || c_users * 8u > SB_MAX_M) return 0;
    if (ring_len > 2048u) ring_len = 2048u;
    for (uint32_t u = 0; u < c_users; u++) {
        sb_df_cur_toks[u] = 1000u + u * 97u;
        /* TP4: lo32=(donor<<8)|slot, hi32=prefix_len=0; base_pos: lo32=ring_end, hi32=req_ring_begin=0 */
        sb_df_req_slots64[u] = ((uint64_t)u << 8) | (uint64_t)u;
        sb_df_req_basepos64[u] = (uint64_t)ring_len;
        /* TP8: (u<<8)|u and ring_len in lo16 */
        sb_df_req_slots32[u] = (u << 8) | u;
        sb_df_req_basepos32[u] = ring_len;
        for (uint32_t j = 0; j < 8u; j++) sb_df_out_ids[u * 8u + j] = 0;
    }
    dargs->ctx_src_idx = (const uint32_t *)0;
    dargs->ctx_tok_meta = (const uint64_t *)0;
    dargs->cur_toks = sb_df_cur_toks;
#ifdef MS_SPX_TP4
    dargs->req_slots = sb_df_req_slots64;
    dargs->req_base_pos = sb_df_req_basepos64;
#else
    dargs->req_slots = sb_df_req_slots32;
    dargs->req_base_pos = sb_df_req_basepos32;
#endif
    dargs->out_draft_ids = sb_df_out_ids;
    dargs->n_ctx = 0;
    dargs->c_draft = c_users;
    return 1;
}

static int32_t sb_run_draft_ts0(
    const SbVariant *v, const SbCbDfArgs *dargs, uint32_t ring_len, uint32_t c_users,
    uint32_t n_gpus, uint32_t warmup, uint32_t iters, uint32_t check_parity,
    uint32_t is_ref_capture, SbRunResult *out_res)
{
    sb_apply_variant(v);
    cb_bench_ts_mode = 0;
#ifdef CB_WTRACE
    g_wtrace_paused = 1u;
#endif

    for (uint32_t w = 0; w < warmup && !sb_stop_flag; w++) {
        int32_t rc = muse_cb_dflash2_step(dargs);
        if (rc < 0) {
            sb_puts("WAIT FAILED stage=draft_warmup var=");
            sb_puts(v->name);
            sb_puts(" ring=");
            sb_put_u64(ring_len);
            sb_puts(" c=");
            sb_put_u64(c_users);
            sb_puts(" rc=");
            sb_put_i64(rc);
            sb_putc('\n');
            sb_ignore_fault_signals();
            return 2;
        }
    }
    if (sb_stop_flag) return 0;

#ifdef CB_WTRACE
    g_prof_step = 0u;
    wtrace_begin_case(iters);
#endif
    uint32_t done_it = 0;
    uint64_t sum_max_ns = 0;
    for (uint32_t it = 0; it < iters && !sb_stop_flag; it++) {
#ifdef CB_WTRACE
        wtrace_step_boundary();
        g_prof_step++;
#endif
        int32_t rc = muse_cb_dflash2_step(dargs);
        if (rc < 0) {
            sb_puts("WAIT FAILED stage=draft_step var=");
            sb_puts(v->name);
            sb_puts(" ring=");
            sb_put_u64(ring_len);
            sb_puts(" c=");
            sb_put_u64(c_users);
            sb_puts(" rc=");
            sb_put_i64(rc);
            sb_putc('\n');
            sb_ignore_fault_signals();
            return 2;
        }
        uint64_t t_ent = cb_fwd_entry_ns;
        uint64_t t0 = cb_step_t0_ns;
        uint64_t host_dt = (t0 >= t_ent) ? (t0 - t_ent) : 0ULL;
        uint64_t mx = 0, mx_tot = 0;
        for (uint32_t g = 0; g < n_gpus; g++) {
            uint64_t dt = (cb_step_gpu_ns[g] >= t0) ? (cb_step_gpu_ns[g] - t0) : 0ULL;
            uint64_t tot_dt = (cb_step_gpu_ns[g] >= t_ent) ? (cb_step_gpu_ns[g] - t_ent) : 0ULL;
            sb_step_samples[g][done_it] = dt;
            if (dt > mx) mx = dt;
            if (tot_dt > mx_tot) mx_tot = tot_dt;
        }
        sb_host_samples[done_it] = host_dt;
        sb_max_samples[done_it] = mx;
        sb_tot_samples[done_it] = mx_tot;
        sum_max_ns += mx;
        done_it++;
    }
#ifdef CB_WTRACE
    if (!sb_stop_flag && wtrace_end_case(done_it) != 0) return -1;
#endif
    if (done_it == 0) return 0;

    sb_sort_u64(sb_max_samples, done_it);
    sb_sort_u64(sb_host_samples, done_it);
    sb_sort_u64(sb_tot_samples, done_it);
    uint64_t p10 = sb_pct_u64(sb_max_samples, done_it, 10);
    uint64_t p50 = sb_pct_u64(sb_max_samples, done_it, 50);
    uint64_t p90 = sb_pct_u64(sb_max_samples, done_it, 90);
    uint64_t mean = sum_max_ns / done_it;
    uint64_t host_p50 = sb_pct_u64(sb_host_samples, done_it, 50);
    uint64_t tot_p50 = sb_pct_u64(sb_tot_samples, done_it, 50);

    uint64_t g_med[SB_MAX_GPUS];
    uint64_t g_min = ~0ULL, g_max = 0ULL;
    for (uint32_t g = 0; g < n_gpus; g++) {
        sb_sort_u64(sb_step_samples[g], done_it);
        g_med[g] = sb_pct_u64(sb_step_samples[g], done_it, 50);
        if (g_med[g] < g_min) g_min = g_med[g];
        if (g_med[g] > g_max) g_max = g_med[g];
    }
    uint64_t spread_ns = (g_max >= g_min) ? (g_max - g_min) : 0ULL;

    uint32_t M_df = c_users * 8u;
    uint64_t phash = sb_fnv1a_u32(sb_df_out_ids, M_df);
    int32_t diff_idx = -1;
    uint32_t got_tok = 0, ref_tok = 0;
    if (check_parity) {
        if (is_ref_capture) {
            for (uint32_t m = 0; m < M_df; m++) sb_df_ref_ids[m] = sb_df_out_ids[m];
        } else {
            for (uint32_t m = 0; m < M_df; m++) {
                if (sb_df_out_ids[m] != sb_df_ref_ids[m]) {
                    diff_idx = (int32_t)m;
                    got_tok = sb_df_out_ids[m];
                    ref_tok = sb_df_ref_ids[m];
                    break;
                }
            }
        }
    }

    out_res->p50_ns = p50;
    out_res->tot_p50_ns = tot_p50;
    out_res->host_p50_ns = host_p50;
    out_res->diff_idx = diff_idx;
    out_res->got_tok = got_tok;
    out_res->ref_tok = ref_tok;

    sb_puts("SB_DF_STEP var=");
    sb_puts(v->name);
    sb_puts(" ring=");
    sb_put_u64(ring_len);
    sb_puts(" c=");
    sb_put_u64(c_users);
    sb_puts(" M=");
    sb_put_u64(M_df);
    sb_puts(" iters=");
    sb_put_u64(done_it);
    sb_puts(" p10_ms=");
    sb_put_ms3(p10);
    sb_puts(" p50_ms=");
    sb_put_ms3(p50);
    sb_puts(" p90_ms=");
    sb_put_ms3(p90);
    sb_puts(" mean_ms=");
    sb_put_ms3(mean);
    sb_puts(" host_p50_us=");
    sb_put_us1(host_p50);
    sb_puts(" tot_p50_ms=");
    sb_put_ms3(tot_p50);
    sb_puts(" gpu_p50_ms=");
    sb_print_u64_arr_ms3(g_med, n_gpus);
    sb_puts(" spread_us=");
    sb_put_us1(spread_ns);
    sb_puts(" df_s4=");
    sb_put_u64(v->df_s4_mode);
    sb_puts(" preds_hash=");
    sb_put_hex64(phash);
    if (check_parity) {
        if (diff_idx < 0) sb_puts(" parity=EXACT");
        else {
            sb_puts(" parity=DIFF(idx="); sb_put_i64(diff_idx);
            sb_puts(",got="); sb_put_u64(got_tok);
            sb_puts(",ref="); sb_put_u64(ref_tok); sb_putc(')');
        }
    }
    sb_putc('\n');
    return 0;
}

static int32_t sb_run_draft_ts2(
    const SbVariant *v, const SbCbDfArgs *dargs, uint32_t ring_len, uint32_t c_users,
    uint32_t n_gpus, uint32_t ts_iters)
{
    static const char *const grp_names[SB_DF_GROUPS] = {
        "conv_a", "qkv_rope", "df_attn", "oproj", "att_ar", "conv_m", "mlp", "mlp_ar_res"
    };
    sb_apply_variant(v);
    cb_bench_ts_mode = 2;

    int32_t wrc = muse_cb_dflash2_step(dargs);
    if (wrc < 0) {
        sb_puts("WAIT FAILED stage=draft_ts_warmup var=");
        sb_puts(v->name);
        sb_puts(" rc=");
        sb_put_i64(wrc);
        sb_putc('\n');
        sb_ignore_fault_signals();
        return 2;
    }

    uint32_t done_it = 0;
    for (uint32_t it = 0; it < ts_iters && !sb_stop_flag; it++) {
        int32_t rc = muse_cb_dflash2_step(dargs);
        if (rc < 0) {
            sb_puts("WAIT FAILED stage=draft_ts_step var=");
            sb_puts(v->name);
            sb_puts(" rc=");
            sb_put_i64(rc);
            sb_putc('\n');
            sb_ignore_fault_signals();
            return 2;
        }
        uint64_t t0 = cb_step_t0_ns;
        for (uint32_t g = 0; g < n_gpus; g++) {
            sb_df_emb_samp[g][done_it] = (cb_df_emb_gpu_ns[g] >= t0) ? (cb_df_emb_gpu_ns[g] - t0) : 0ULL;
            sb_df_lm_samp[g][done_it] = (cb_df_lm_gpu_ns[g] >= cb_df_lm_t0_ns) ? (cb_df_lm_gpu_ns[g] - cb_df_lm_t0_ns) : 0ULL;
        }
        for (uint32_t l = 0; l < SB_DF_LAYERS; l++) {
            for (uint32_t gr = 0; gr < SB_DF_GROUPS; gr++) {
                uint64_t gt0 = cb_df_grp_t0_ns[l * SB_DF_GROUPS + gr];
                uint32_t base = (l * SB_DF_GROUPS + gr) * SB_MAX_GPUS;
                for (uint32_t g = 0; g < n_gpus; g++) {
                    uint64_t ge = cb_df_grp_gpu_ns[base + g];
                    sb_df_grp_samp[l][gr][g][done_it] = (ge >= gt0) ? (ge - gt0) : 0ULL;
                }
            }
        }
        done_it++;
    }
    if (done_it == 0) return 0;

    uint64_t emb_med[SB_MAX_GPUS], lm_med[SB_MAX_GPUS];
    for (uint32_t g = 0; g < n_gpus; g++) {
        sb_sort_u64(sb_df_emb_samp[g], done_it);
        emb_med[g] = sb_pct_u64(sb_df_emb_samp[g], done_it, 50);
        sb_sort_u64(sb_df_lm_samp[g], done_it);
        lm_med[g] = sb_pct_u64(sb_df_lm_samp[g], done_it, 50);
    }
    sb_puts("SB_DF_GRP var="); sb_puts(v->name);
    sb_puts(" ring="); sb_put_u64(ring_len);
    sb_puts(" c="); sb_put_u64(c_users);
    sb_puts(" grp=emb tot_us="); sb_print_u64_arr_us1(emb_med, n_gpus);
    sb_putc('\n');

    uint64_t layer5_sum[SB_MAX_GPUS] = {0};
    for (uint32_t gr = 0; gr < SB_DF_GROUPS; gr++) {
        uint64_t gsum[SB_MAX_GPUS] = {0}, gavg[SB_MAX_GPUS] = {0};
        for (uint32_t l = 0; l < SB_DF_LAYERS; l++) {
            for (uint32_t g = 0; g < n_gpus; g++) {
                sb_sort_u64(sb_df_grp_samp[l][gr][g], done_it);
                uint64_t m = sb_pct_u64(sb_df_grp_samp[l][gr][g], done_it, 50);
                gsum[g] += m;
                layer5_sum[g] += m;
            }
        }
        for (uint32_t g = 0; g < n_gpus; g++) gavg[g] = gsum[g] / SB_DF_LAYERS;
        sb_puts("SB_DF_GRP var="); sb_puts(v->name);
        sb_puts(" ring="); sb_put_u64(ring_len);
        sb_puts(" c="); sb_put_u64(c_users);
        sb_puts(" grp="); sb_puts(grp_names[gr]);
        sb_puts(" avg_us="); sb_print_u64_arr_us1(gavg, n_gpus);
        sb_puts(" sum5_us="); sb_print_u64_arr_us1(gsum, n_gpus);
        sb_putc('\n');
    }

    sb_puts("SB_DF_GRP var="); sb_puts(v->name);
    sb_puts(" ring="); sb_put_u64(ring_len);
    sb_puts(" c="); sb_put_u64(c_users);
    sb_puts(" grp=lm tot_us="); sb_print_u64_arr_us1(lm_med, n_gpus);
    sb_puts(" layers5_sum_us="); sb_print_u64_arr_us1(layer5_sum, n_gpus);
    sb_putc('\n');
    return 0;
}

// Entry point called from muse_main.asm:
// Returns 0 = clean complete / SIGINT drain, 1 = init/config error, 2 = GPU wait fault (idle hold after a GPU wait timeout).
int32_t muse_step_bench_run(const char *spec_str) {
    sb_stop_flag = 0;
    sb_install_signals();

    if (sb_kprof_is_set()) {
        sb_puts("SB_ERROR: REFUSED because PLASM_KPROF is set\n");
        return 1;
    }

    SbSpec sp;
    if (!sb_parse_spec(spec_str, &sp)) {
        sb_puts("SB_ERROR: invalid --step-bench spec: ");
        sb_puts(spec_str ? spec_str : "(null)");
        sb_putc('\n');
        return 1;
    }

    uint32_t n_gpus = (g_n_gpus > 0 && g_n_gpus <= (int32_t)SB_MAX_GPUS) ? (uint32_t)g_n_gpus : 1u;
    uint32_t n_layers = (g_bench_n_layers >= 1u && g_bench_n_layers <= SB_MAX_LAYERS) ? g_bench_n_layers : SB_MAX_LAYERS;

    if (muse_cb_init() < 0) {
        sb_puts("SB_ERROR: muse_cb_init failed\n");
        return 1;
    }

    uint64_t bt_bytes = (uint64_t)SB_MAX_REQS * (uint64_t)SB_MAX_PAGES_REQ * 4ULL;
    uint32_t *bt_full = (uint32_t *)kfd_mgpu_alloc_shared(bt_bytes);
    uint32_t *bt_swa  = (uint32_t *)kfd_mgpu_alloc_shared(bt_bytes);
    if (!bt_full || !bt_swa) {
        sb_puts("SB_ERROR: kfd_mgpu_alloc_shared failed for block tables\n");
        return 1;
    }

    sb_puts("SB_HOST pid=");
    sb_put_i64(sb_sc1(SB_SYS_GETPID, 0));
    sb_puts(" n_gpus=");
    sb_put_u64(n_gpus);
    sb_puts(" layers=");
    sb_put_u64(n_layers);
    sb_puts(" kv_pool_pages=");
    sb_put_u64(SB_KV_POOL_PAGES);
    sb_puts(" pages=");
    sb_puts(sp.page_shuffle ? "shuffle" : "linear");
    sb_puts(" cpus=");
    sb_print_affinity();
    sb_putc('\n');
    sb_puts("SB_NOTE synthetic_kv=zero_init routing_approx=true\n");

    sb_report_sysfs_gpu_numa();
    sb_report_buf_numa("bt_full", bt_full);
    sb_report_buf_numa("bt_swa", bt_swa);
    sb_report_buf_numa("cb_shared_meta", cb_shared_meta);

    SbVariant blist[SB_MAX_VARS + 2u];
    uint32_t n_blist = sb_build_bracket_list(&sp, blist);

    g_step_bench_active = 1;
    cb_bench_ts_mode = 0;

    // Phase 1: Outer loops = (seq_len, c_users); inner loop = [stock, var1..varN, stock_end]
    if (sp.draft_mode != 2u && sp.run_ts0) {
        for (uint32_t li = 0; li < sp.n_lens && !sb_stop_flag; li++) {
            for (uint32_t ci = 0; ci < sp.n_cs && !sb_stop_flag; ci++) {
                uint32_t seq_len = sp.lens[li];
                uint32_t c_users = sp.cs[ci];
                SbCbFwdArgs args;
                if (!sb_setup_synthetic_batch(bt_full, bt_swa, seq_len, c_users, sp.batch_b, sp.page_shuffle, &args)) {
                    sb_puts("SB_SKIP seq=");
                    sb_put_u64(seq_len);
                    sb_puts(" c=");
                    sb_put_u64(c_users);
                    sb_puts(" reason=exceeds_kv_capacity\n");
                    continue;
                }

                SbRunResult bres[SB_MAX_VARS + 2u];
                uint32_t ran = 0;
                for (uint32_t bi = 0; bi < n_blist && !sb_stop_flag; bi++) {
                    int32_t rc = sb_run_one_ts0(
                        &blist[bi], &args, seq_len, c_users, n_gpus,
                        sp.warmup, sp.iters, sp.check_parity, (bi == 0u), sp.page_shuffle, &bres[bi]);
                    if (rc != 0) {
                        cb_bench_ts_mode = 0;
                        g_step_bench_active = 0;
                        return rc;
                    }
                    ran++;
                }

                if (ran == n_blist && n_blist >= 2u && !sb_stop_flag) {
                    uint64_t stock_mean_ns = (bres[0].tot_p50_ns + bres[n_blist - 1u].tot_p50_ns) / 2u;
                    int64_t drift_ns = (int64_t)bres[n_blist - 1u].tot_p50_ns - (int64_t)bres[0].tot_p50_ns;
                    for (uint32_t bi = 1u; bi + 1u < n_blist; bi++) {
                        int64_t delta_ns = (int64_t)bres[bi].tot_p50_ns - (int64_t)stock_mean_ns;
                        sb_puts("SB_CMP var=");
                        sb_puts(blist[bi].name);
                        sb_puts(" pages=");
                        sb_puts(sp.page_shuffle ? "shuffle" : "linear");
                        sb_puts(" seq=");
                        sb_put_u64(seq_len);
                        sb_puts(" c=");
                        sb_put_u64(c_users);
                        sb_puts(" stock_mean_ms=");
                        sb_put_ms3(stock_mean_ns);
                        sb_puts(" var_ms=");
                        sb_put_ms3(bres[bi].tot_p50_ns);
                        sb_puts(" delta_vs_stock_us=");
                        sb_put_signed_us1(delta_ns);
                        sb_puts(" drift_us=");
                        sb_put_signed_us1(drift_ns);
                        sb_puts(" parity=");
                        sb_puts((bres[bi].diff_idx < 0) ? "EXACT" : "DIFF");
                        sb_putc('\n');
                    }
                }
            }
        }
    }

    // Phase 2: Per-layer (+ post-attn) per-GPU breakdown: outer = seq_len, inner = [stock, var1..varN, stock_end]
    if (sp.draft_mode != 2u && sp.ts_mode >= 1u && !sb_stop_flag) {
        uint32_t c_users = sp.cs[0];
        for (uint32_t li = 0; li < sp.n_lens && !sb_stop_flag; li++) {
            uint32_t seq_len = sp.lens[li];
            SbCbFwdArgs args;
            if (!sb_setup_synthetic_batch(bt_full, bt_swa, seq_len, c_users, sp.batch_b, sp.page_shuffle, &args)) continue;
            for (uint32_t bi = 0; bi < n_blist && !sb_stop_flag; bi++) {
                int32_t rc = sb_run_one_ts_layers(
                    &blist[bi], &args, seq_len, c_users, n_gpus, n_layers, sp.ts_mode, sp.ts_iters);
                if (rc != 0) {
                    cb_bench_ts_mode = 0;
                    g_step_bench_active = 0;
                    return rc;
                }
            }
        }
    }

    // Phase 3: Synthetic DFlash2 Draft Step Benchmark (draft=1 or draft=only)
    if (sp.draft_mode >= 1u && !sb_stop_flag) {
        if (!g_dflash2_dir) {
            sb_puts("SB_DF_SKIP reason=dflash2_not_loaded\n");
        } else {
            if (sp.run_ts0) {
                for (uint32_t ci = 0; ci < sp.n_cs && !sb_stop_flag; ci++) {
                    uint32_t c_users = sp.cs[ci];
                    SbCbDfArgs dargs;
                    if (!sb_setup_synthetic_draft(c_users, sp.draft_ring, &dargs)) {
                        sb_puts("SB_DF_SKIP c="); sb_put_u64(c_users);
                        sb_puts(" reason=invalid_c\n");
                        continue;
                    }
                    SbRunResult bres[SB_MAX_VARS + 2u];
                    uint32_t ran = 0;
                    for (uint32_t bi = 0; bi < n_blist && !sb_stop_flag; bi++) {
                        int32_t rc = sb_run_draft_ts0(
                            &blist[bi], &dargs, sp.draft_ring, c_users, n_gpus,
                            sp.warmup, sp.iters, sp.check_parity, (bi == 0u), &bres[bi]);
                        if (rc != 0) {
                            cb_bench_ts_mode = 0;
                            g_step_bench_active = 0;
                            return rc;
                        }
                        ran++;
                    }
                    if (ran == n_blist && n_blist >= 2u && !sb_stop_flag) {
                        uint64_t stock_mean_ns = (bres[0].tot_p50_ns + bres[n_blist - 1u].tot_p50_ns) / 2u;
                        int64_t drift_ns = (int64_t)bres[n_blist - 1u].tot_p50_ns - (int64_t)bres[0].tot_p50_ns;
                        for (uint32_t bi = 1u; bi + 1u < n_blist; bi++) {
                            int64_t delta_ns = (int64_t)bres[bi].tot_p50_ns - (int64_t)stock_mean_ns;
                            sb_puts("SB_DF_CMP var="); sb_puts(blist[bi].name);
                            sb_puts(" ring="); sb_put_u64(sp.draft_ring);
                            sb_puts(" c="); sb_put_u64(c_users);
                            sb_puts(" stock_mean_ms="); sb_put_ms3(stock_mean_ns);
                            sb_puts(" var_ms="); sb_put_ms3(bres[bi].tot_p50_ns);
                            sb_puts(" delta_vs_stock_us="); sb_put_signed_us1(delta_ns);
                            sb_puts(" drift_us="); sb_put_signed_us1(drift_ns);
                            sb_puts(" parity="); sb_puts((bres[bi].diff_idx < 0) ? "EXACT" : "DIFF");
                            sb_putc('\n');
                        }
                    }
                }
            }
            if (sp.ts_mode >= 2u && !sb_stop_flag) {
                uint32_t c_users = sp.cs[0];
                SbCbDfArgs dargs;
                if (sb_setup_synthetic_draft(c_users, sp.draft_ring, &dargs)) {
                    for (uint32_t bi = 0; bi < n_blist && !sb_stop_flag; bi++) {
                        int32_t rc = sb_run_draft_ts2(
                            &blist[bi], &dargs, sp.draft_ring, c_users, n_gpus, sp.ts_iters);
                        if (rc != 0) {
                            cb_bench_ts_mode = 0;
                            g_step_bench_active = 0;
                            return rc;
                        }
                    }
                }
            }
        }
    }

    cb_bench_ts_mode = 0;
    g_step_bench_active = 0;


    if (sb_stop_flag) {
        sb_puts("SB_DONE status=interrupted_clean\n");
    } else {
        sb_puts("SB_DONE status=ok\n");
    }
    return 0;
}
