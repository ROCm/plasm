// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#include "df_cpu_bridge.c"
#include <assert.h>

uint64_t g_output_w = 1;
static unsigned int calls, syncs, lose, fail_sync;

uint64_t kfd_alloc(uint64_t size, uint64_t flags) {
    return (uint64_t)calloc(1, size);
}

int64_t kfd_enqueue(uint64_t code, uint64_t args, uint32_t grid, uint32_t wg, uint32_t lds, uint32_t barrier) {
    assert(code == g_gpu_code_va + calls * 0x2000);
    assert(args == g_gpu_io_va + 0x800 + calls * 0x100);
    assert(grid > 0 && grid % wg == 0 && lds <= 65536 && barrier == 2 - calls);
    return ++calls == lose ? -1 : 0;
}

int64_t kfd_sync(void) {
    assert(calls == (lose == 1 ? 1 : 2));
    ++syncs;
    return fail_sync ? -1 : 0;
}

int main(void) {
    static float hidden[DF_CPU_DRAFT_TOKS * DF_CPU_HIDDEN_SIZE];
    int32_t ids[DF_CPU_DRAFT_TOKS * DF_CPU_SEL_TOPK];
    float logits[DF_CPU_DRAFT_TOKS * DF_CPU_SEL_TOPK];
    for (lose = 0; lose < 3; ++lose) {
        for (fail_sync = 0; fail_sync < 2; ++fail_sync) {
            calls = syncs = 0;
            ids[0] = 77;
            logits[0] = 17;
            int failed = lose || fail_sync;
            assert(run_gpu_lmhead_topk16(hidden, ids, logits) == (failed ? -12 : 0));
            assert(syncs == 1 && calls == (lose == 1 ? 1 : 2));
            assert(ids[0] == (failed ? 77 : 0) && logits[0] == (failed ? 17 : 0));
        }
    }
    return 0;
}
