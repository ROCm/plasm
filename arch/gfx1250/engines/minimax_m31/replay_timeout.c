// Map queue progress back to the original host packet list. The live ring
// may have wrapped, and the GPU may already have invalidated packet headers.
#include <stdint.h>

typedef struct {
    uint64_t read, write, signal;
} Snapshot;
extern void kfd_mgpu_queue_snapshot(unsigned rank, Snapshot *out);
extern void write_cstr(const char *);
extern void write_u64(uint64_t);

// Same kernel slot order as kbin_ptrs in minimax_main.asm.
enum { SLOT = 4096, REDUCE = 15, DWORDS = 16 };
static const char *const names[] = {
    "k_embed_bf16",
    "k_rmsnorm_gemma",
    "k_gemv_mxfp8",
    "k_gemv_mxfp4",
    "k_gemv_bf16",
    "k_gemv_f32",
    "k_qk_norm_rope_kv",
    "k_gqa_decode",
    "k_swigluoai",
    "k_router_topk4",
    "k_allreduce_8gpu_res",
    "k_argmax_f32",
    "k_mlp_gu_swigluoai_mxfp8",
    "k_moe_gu_swigluoai_mxfp4",
    "k_moe_dn_accum_mxfp4",
    "k_lamport_ar_8gpu_res",
    "k_gqa_merge",
    "k_index_score",
    "k_index_topk",
#if !defined(MM_DSPARK) || defined(MM_GROUPED_MOE)
    "k_moe_group8",
    "k_moe_fold",
#endif
#ifdef MM_DSPARK
    "k_aux_capture_bf16",
#endif
};

static void field(const char *label, uint64_t value) {
    write_cstr(label);
    write_u64(value);
}

// 'back' counts from the next free slot. sync_all appends one barrier.
// Never read VRAM or index beyond the submitted range, even for a bad cursor.
static void packet(const uint64_t *ib, uintptr_t base, unsigned first, unsigned end,
                   unsigned layers, uint64_t back) {
    if (!back)
        return write_cstr("past-end");
    if (back == 1)
        return write_cstr("completion-barrier");
    if (back > end - first + 1)
        return write_cstr("outside-range");
    unsigned index = end + 1 - back;
    unsigned reductions = 0;
    for (unsigned i = 0; i < index; i++)
        reductions += ib[8 * i + 4] == base + REDUCE * SLOT;
    uintptr_t offset = ib[8 * index + 4] - base;
    unsigned id = offset / SLOT;
    if (offset >= sizeof names / sizeof *names * SLOT || offset % SLOT)
        return write_cstr("unknown");
    write_cstr(names[id]);
    field(" packet=", index);
    if (index && reductions < 2 * layers)
        field(" layer=", reductions / 2);
}

void report_replay_timeout(const uint64_t *const *ib, const uintptr_t *bases, unsigned start_dw,
                           unsigned end_dw, unsigned ranks, unsigned layers) {
    Snapshot q[8];
    for (unsigned g = 0; g < ranks; g++)
        kfd_mgpu_queue_snapshot(g, &q[g]);
    for (unsigned g = 0; g < ranks; g++) {
        field("rank=", g);
        field(" read_dispatch_id=", q[g].read);
        field(" write_dispatch_id=", q[g].write);
        field(" signal=", q[g].signal);
        uint64_t back = q[g].write - q[g].read;
        write_cstr(" read=");
        packet(ib[g], bases[g], start_dw / DWORDS, end_dw / DWORDS, layers, back);
        write_cstr(" previous=");
        packet(ib[g], bases[g], start_dw / DWORDS, end_dw / DWORDS, layers, back + 1);
        write_cstr("\n");
    }
}
