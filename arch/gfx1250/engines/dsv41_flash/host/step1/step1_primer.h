// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Test only. Included by step1_tp8.c. The real and repeated arms differ only
 * in the source addresses uploaded at startup. No decode storage is borrowed. */
#include "step1_pack.h"
#include "step1_hi_kernel.h"

enum { P_OFF, P_NONE, P_REPEAT, P_REAL };
enum { P_N=43, P_ROWS=20, P_DATA=512*P_ROWS, P_SCALE=16*P_ROWS,
       P_STRIDE=10624, P_DESC=128, P_OUT=4096, P_BYTES=P_OUT+P_N*P_STRIDE };
_Static_assert(P_N == (int)STEP1_HO_SWA_LAYERS && P_DATA+P_SCALE <= P_STRIDE &&
               P_DESC + sizeof(Step1HiDesc) <= P_OUT && !(P_ROWS & 1), "primer layout");
static const char *const primer_name[] = {"off","none","repeat","real"};
static int primer_mode;
static unsigned char *primer_mem[4];
static struct PrimerEvent {
    uint64_t start, queued, done, step;
    uint32_t prompt;
} primer_events[4096];
static size_t primer_count;

static int primer_parse(const char *s) {
    if (!s) return P_OFF;
    for (int i = P_NONE; i <= P_REAL; i++) if (!strcmp(s, primer_name[i])) return i;
    return -1;
}

/* Called after the weight tables, hi_copy and the ordinary status buffers exist.
 * All three measurements reserve the same space and initialize the same bytes. */
static int primer_setup(Step1Gpu4Ctx *g, char *err, size_t cap) {
    if (!primer_mode) return 0;
    const int nw = step1_pack_key("nw"), gb = step1_pack_key("gbias");
    if (nw < 0 || gb < 0 || !g->hi_kfd.initialized || !g->kfd.enqueue_sys || !g->kfd.alloc_vram_coarse)
        return fail(err, cap, "primer needs hi_copy and both layer keys");
    for (int r=0; r<4; ++r) {
        const Step1HiKfdRank *hi = &g->hi_kfd.rk[r];
        if (!hi->desc_va || hi->gpu != g->rk[r].gpu || hi->kernarg_size != 8 ||
            hi->group_seg_fixed || hi->priv_seg_fixed || hi->max_flat_wg < STEP1_HI_THREADS)
            return fail(err, cap, "primer hi_copy rank %d", r);
        unsigned char *p = g->kfd.alloc_vram_coarse(g->kfd_ctx, hi->gpu, P_BYTES);
        if (!p || ((uintptr_t)p & 127)) return fail(err, cap, "primer allocation rank %d", r);
        primer_mem[r] = p;
        Step1HiDesc d = {.seq_len=P_ROWS, .swa_pages=2, .swa_page_ids={0,1}};
        for (int j=0; j<P_N; j++) {
            const uint64_t *a = g->rk[r].fp_host.layer[j];
            if (!a[nw] || !a[gb] || ((a[nw] | a[gb]) & 15) ||
                step1_gpu4_min_layer_weight_bytes(j,nw) < P_DATA ||
                step1_gpu4_min_layer_weight_bytes(j,gb) < P_SCALE)
                return fail(err, cap, "primer sources rank %d layer %d", r, j);
            const uint64_t *src = g->rk[r].fp_host.layer[primer_mode == P_REPEAT ? 0 : j];
            d.swa_kv[j] = src[nw]; d.swa_sc[j] = src[gb];
            d.kwd[j] = (uintptr_t)(p + P_OUT + j*P_STRIDE);
            d.kws[j] = d.kwd[j] + P_DATA;
        }
        const uint64_t va = (uintptr_t)(p + P_DESC);
        memset(p, 0, P_BYTES);
        memcpy(p, &va, sizeof va);
        memcpy(p+P_DESC, &d, sizeof d);
    }
    _mm_sfence();
    return 0;
}

/* Match the server's final prompt rule, including when mid-prefill logits
 * are enabled. The caller has not advanced the live state yet. */
static uint32_t primer_prompt(const Dsv41Serve *s, const Dsv41TextBatch *t) {
    if (!t->seed || t->verifies || t->plain || t->no_logits || t->batch != 1 || !t->rows) return 0;
    for (uint32_t i=0; i<s->max_reqs; ++i) if (t->live[0] == &s->st[i]) {
        const uint32_t n = s->reqs[i].prompt_len;
        return !s->emitted[i] && (uint64_t)t->before[0].position + t->rows == n ? n : 0;
    }
    return 0;
}

static int primer_packets(Step1Gpu4Ctx *g) {
    if (primer_mode <= P_NONE) return 0;
    for (int r=0; r<4; ++r) {
        const Step1HiKfdRank *hi = &g->hi_kfd.rk[r];
        unsigned char *arg = primer_mem[r];
        if (!arg) return -1;
#ifdef SV_DRY
        /* Engine readback uses fake_kfd, separate from standin's decode FIFO.
         * Model this engine-side packet directly, leaving that FIFO empty. */
        uint64_t ptr;
        memcpy(&ptr, arg, sizeof ptr);
        if (!hi->desc_va || ptr != (uintptr_t)(arg+P_DESC) ||
            step1_hi_copy_cpu_exec((const Step1HiDesc *)(uintptr_t)ptr)) return -1;
#else
        if (g->kfd.enqueue_sys(g->kfd_ctx, hi->gpu, hi->desc_va, arg,
                               STEP1_HI_WGS*STEP1_HI_THREADS, STEP1_HI_THREADS, STEP1_HI_LDS_BYTES)) return -1;
#endif
    }
    return 0;
}

static void primer_print(int tray) {
    if (!primer_mode) return;
    for (size_t i=0; i<primer_count && i<sizeof primer_events/sizeof *primer_events; ++i) {
        const struct PrimerEvent *p = primer_events+i;
        fprintf(stderr,"TP8PRIME %d %s %zu %llu %u %llu %llu %llu\n", tray, primer_name[primer_mode],
                i, ULL(p->step), p->prompt, ULL(p->start), ULL(p->queued), ULL(p->done));
    }
    fprintf(stderr,"TP8PRIME_COUNT %d %s %zu\n", tray, primer_name[primer_mode], primer_count);
}
