// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

#include <hip/hip_runtime.h>

#include "mla_v41_prefill_a8w8_16mx1_16nx4.hpp"

// Own file: a second kernel in mla_v41_prefill_a8w8_16mx1_16nx4.cu changes the code of the FP8 ones there.
using opus_mla_v41_prefill_a8w8_16mx1_16nx4_t =
    opus_mla_v41_prefill_a8w8_16mx1_16nx4_traits<16, 64, 4, fp8_t, bf16_t, bf16_t>;

// KV4: the prefix (compressed) rows are packed FP4 (256 B E2M1 + 32 B E4M3, one scale per 16 channels)
extern "C" __global__ __launch_bounds__(opus_mla_v41_prefill_a8w8_16mx1_16nx4_t::BLOCK_SIZE, 2) void
opus_mla_v41_prefill_a8w8_16mx1_16nx4_kv4_kernel(opus_mla_v41_prefill_kargs kargs)
{
    opus_mla_v41_prefill_a8w8_16mx1_16nx4_fwd<opus_mla_v41_prefill_a8w8_16mx1_16nx4_t, false, true>(kargs);
}
