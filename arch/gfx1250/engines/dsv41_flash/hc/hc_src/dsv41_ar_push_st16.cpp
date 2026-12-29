// Copyright (c) 2026 Advanced Micro Devices, Inc. All rights reserved.
// SPDX-License-Identifier: MIT
// DSv4.1 TP all-reduce, producer side (Plasm, own source): dsv41_ar_push with 16 bytes a lane in place of 4. Same arguments (72 bytes),
// same values, same layout: sums the rank's f32 partials (one or two) and writes canonical bf16 (-0.0 as +0.0, because 0x8000 is the empty
// marker of the inbox) into slot `rank` of every rank's inbox, with system scope.
// A wave writes 512 bytes (4 lines) to each destination. A row has 5120 values = 10240 bytes = 20 waves, so no wave crosses a row and no
// store is cut. grid = ceil(M * 2560 / 1024) workgroups of 256 lanes = 2.5 a row: with odd M the last group has 4 idle waves.
// The rows must have ld = 5120 and the slots must start at a multiple of 16 bytes (both are fixed in the planner).
#include <hip/hip_runtime.h>
typedef unsigned u32; typedef u32 v4 __attribute__((ext_vector_type(4)));
#define DEV static __device__ inline __attribute__((always_inline))
typedef struct {
    const float *a, *b;      // f32 [M][ld]; b may be null
    u32*      dst[4];        // bf16 slot bases (as dwords), [M][ld/2] each
    long long ld;            // elements
    int       M, n_dst;
    int       zero_src, _pad;// 1: write 0 to the a/b elements read
} Dsv41ArPushArgs;
DEV u32 canon(float f) { u32 u = __builtin_bit_cast(u32, f); u += 0x7fffu + ((u >> 16) & 1u); u >>= 16; return u == 0x8000u ? 0 : u; }
constexpr int SYS_NT = 3 << 3 | 1;   // cache policy: scope system, no allocation hint. HIP has no 16-byte atomic store, hence the buffer store
DEV void st128(void* p, u32 off, v4 v) { __builtin_amdgcn_raw_buffer_store_b128(v, __builtin_amdgcn_make_buffer_rsrc(p, 0, 0x7fffffff, 0x31004000u), off, 0, SYS_NT); }
extern "C" __global__ __launch_bounds__(256) void k_dsv41_ar_push_st16(Dsv41ArPushArgs p) {
    const u32 wave = threadIdx.x >> 5, lane = threadIdx.x & 31, all = (u32)p.M * 2560;
    const u32 dw = ((blockIdx.x * 8 + wave) * 32 + lane) * 4;             // dword of the [M][2560] slot
    if (dw >= all) return;
    const u32 t = dw / 2560, c = dw % 2560; const long long s = t * p.ld + c * 2; float v[8];
#pragma unroll
    for (u32 i = 0; i < 8; i += 4) { const float4 x = *(const float4*)(p.a + s + i); v[i] = x.x; v[i + 1] = x.y; v[i + 2] = x.z; v[i + 3] = x.w; }
    if (p.b)
#pragma unroll
        for (u32 i = 0; i < 8; i += 4) { const float4 x = *(const float4*)(p.b + s + i); v[i] += x.x; v[i + 1] += x.y; v[i + 2] += x.z; v[i + 3] += x.w; }
    if (p.zero_src)
#pragma unroll
        for (int q = 0; q < 2; ++q) { float* z = (float*)(q ? p.b : p.a); if (z)
#pragma unroll
            for (u32 i = 0; i < 8; i += 4) *(float4*)(z + s + i) = float4{0.f, 0.f, 0.f, 0.f}; }
    u32 w[4];
#pragma unroll
    for (u32 i = 0; i < 4; ++i) w[i] = canon(v[2 * i]) | canon(v[2 * i + 1]) << 16;
    const long long o = t * (p.ld / 2) + c;
    for (int r = 0; r < p.n_dst; ++r) st128(p.dst[r], (u32)(o * 4), v4{w[0], w[1], w[2], w[3]});
}
