// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// iod_probe.hip - home-AID phase of a VRAM buffer on MI450 (input of the AID-aware MoE GEMMs, kernarg wphase).
// Built by build_moe_ksp.py into plasm images (ergo_asm_iod_{drain,probe,classify}); run once per W buffer:
//   iod_drain    evict L2 / MALL (reads a junk buffer of >= 512 MiB)
//   iod_probe    16 single-lane prober WGs (2 per XCC) time one cold load per 16 KiB granule of every 2 MiB page
//                (pass `line` picks a fresh 128 B line of the granule); vx[b] = the prober's virtual XCC (AID = bit 2)
//   iod_classify the home of a granule = the AID whose probers time the lower load latency; the phase of 32 MiB chunk c is the
//                majority of home ^ H(o) over its granules, H(o) = o14^o17^o20^o23^o26 (o = offset in the buffer):
//                mask bit c = phase (<= 64 chunks: W <= 2 GiB); agree[c] = per-mille agreement of the vote
//   iod_swap     W was packed for phase 0 (aid_pack.py): swap the two halves (granules 2r <-> 2r+1, i.e. o14) of
//                every 128 KiB block of the chunks whose mask bit is set, so the data sits where the GEMMs
//                (half ^= chunk phase) read it.
//                Run exactly once per packed W, after iod_classify.
// Bits above o26 of the hash and the physical placement of the buffer only show up as the per-chunk phase, so the
// kernels stay right for any allocator whose physical blocks are >= 32 MiB and 16 MiB aligned (KFD VRAM BOs of
// 2 MiB-multiple size: drm buddy blocks).
#include <hip/hip_runtime.h>

#if K == 1
extern "C" __global__ void __launch_bounds__(64) iod_drain(const uint4* junk, unsigned long long n, unsigned* sink,
                                                           unsigned long long stride) {
    uint32_t acc = 0;
    for (unsigned long long i = blockIdx.x * 64ull + threadIdx.x; i < n; i += stride) acc ^= junk[i].x ^ junk[i].w;
    if (acc == 0x9e3779b9u) sink[0] = acc;
}
#elif K == 2
extern "C" __global__ void __launch_bounds__(64) iod_probe(const unsigned char* base, unsigned npages, unsigned line,
                                                           unsigned* lat, unsigned* vx) {
    if (threadIdx.x) return;
    const unsigned b = blockIdx.x;
    unsigned id;
    asm volatile("s_sendmsg_rtn_b32 %0, sendmsg(MSG_RTN_GET_SE_AID_ID)\n\ts_wait_kmcnt 0" : "=s"(id));
    vx[b] = (id >> 16) & 7;
    const unsigned long long slot = 128ull * ((line * 16 + b) & 127u);
    for (unsigned p = 0; p < npages; ++p)
        for (int g = 0; g < 16; ++g) {
            const unsigned* q =
                (const unsigned*)(base + (unsigned long long)p * (2ull << 20) + (unsigned long long)g * 16384 + slot);
            unsigned long long t0, t1;
            unsigned x;
            asm volatile(
                "s_sendmsg_rtn_b64 %0, sendmsg(MSG_RTN_GET_REALTIME)\n\ts_wait_kmcnt 0\n\t"
                "global_load_b32 %2, %3, off\n\ts_wait_loadcnt 0\n\t"
                "s_sendmsg_rtn_b64 %1, sendmsg(MSG_RTN_GET_REALTIME)\n\ts_wait_kmcnt 0"
                : "=&s"(t0), "=&s"(t1), "=&v"(x)
                : "v"(q)
                : "memory");
            lat[((unsigned long long)b * npages + p) * 16 + g] = unsigned(t1 - t0);
        }
}
#elif K == 4
extern "C" __global__ void __launch_bounds__(64) iod_swap(uint4* base, unsigned long long nbytes,
                                                          const unsigned long long* mask, unsigned long long stride) {
    const unsigned long long m = mask[0], n = (nbytes >> 17) * 4096;  // 16 B elements of the even granules
    for (unsigned long long j = blockIdx.x * 64ull + threadIdx.x; j < n; j += stride) {
        const unsigned long long blk = j >> 12;  // 4 even granules (1024 elements each) a block
        if (!((m >> ((blk << 17) >> 25)) & 1)) continue;
        uint4* a = base + blk * 8192 + ((j >> 10) & 3) * 2048 + (j & 1023);
        const uint4 t = a[0];
        a[0] = a[1024];
        a[1024] = t;
    }
}
#else
// one WG of 64 threads, thread c = chunk c; lat0 / lat1: two probe passes [16][npages][16]
extern "C" __global__ void __launch_bounds__(64) iod_classify(const unsigned* lat0, const unsigned* lat1,
                                                              const unsigned* vx, unsigned npages,
                                                              unsigned long long* mask, unsigned* agree) {
    __shared__ unsigned bits[64];
    const unsigned c = threadIdx.x, p0 = c * 16, p1 = min(npages, p0 + 16);  // 16 pages = 32 MiB
    unsigned votes = 0, total = 0;
    for (unsigned p = p0; p < p1; ++p)
        for (unsigned g = 0; g < 16; ++g) {
            unsigned l[2] = {~0u, ~0u};
            for (unsigned b = 0; b < 16; ++b) {
                const unsigned long long i = ((unsigned long long)b * npages + p) * 16 + g;
                const unsigned v = min(lat0[i], lat1[i]);
                const unsigned a = (vx[b] >> 2) & 1;
                l[a] = min(l[a], v);
            }
            if (l[0] == l[1]) continue;  // no decision
            const unsigned long long o = (unsigned long long)p * (2ull << 20) + g * 16384ull;
            const unsigned h = unsigned(((o >> 14) ^ (o >> 17) ^ (o >> 20) ^ (o >> 23) ^ (o >> 26)) & 1);
            votes += (l[1] < l[0]) ^ h;
            ++total;
        }
    bits[c] = p0 < npages && 2 * votes > total;
    agree[c] = total ? 1000 * max(votes, total - votes) / total : 0;
    __syncthreads();
    if (c == 0) {
        unsigned long long m = 0;
        for (unsigned i = 0; i < 64; ++i) m |= (unsigned long long)bits[i] << i;
        mask[0] = m;
    }
}
#endif
