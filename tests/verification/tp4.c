// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#define main tp4_main
#include "test_tp4_kernels.c"
#undef main
#include <assert.h>

static int queued, drained;

void *kfd_mgpu_alloc_vram(int gpu, uint64_t size, uint32_t flags) {
    return calloc(1, size);
}

int64_t kfd_mgpu_enqueue(int gpu, void *code, void *args, uint32_t grid, uint32_t wg, uint32_t lds) {
    ++queued;
    return 0;
}

int64_t kfd_mgpu_sync_all(void) {
    ++drained;
    return -1;
}

int main(void) {
    ka_buf[0] = calloc(1, 4096);
    assert(test_moe_bucket(1) == 1);
    assert(queued == 1 && drained == 1);
    return 0;
}
