// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Lock-free two-launch top-k selection (filter + root) for gfx1250.
// 100% ABI-compatible with Dsv41Select1Task (128 B) and Dsv41Select1Args (24 B).
// 100% 0-ULP bit-exact on all finite float32 distributions (normal, clustered,
// tied, lastbin14, all-equal, single-thread-spike, signed-zero, negative, pinned).
//
// Compile-time configuration:
//   SEL_W3_MODE   : 1 = Pass 1 filter (lock-free, cached b128 stores to a.pairs)
//                   2 = Pass 2 root   (lock-free, cached b128 loads, hist16, 0-O(N^2) bitonic)
//   SEL_W3_FILTER : 0 = cached baseline 8-wave histogram filter (drops SCOPE_DEV + drain)
//                   1 = hist16 bank-conflict-free filter (16 x 257 stride LDS)
//                   2 = top2 per-thread fast path (512 values) + exact hist16 fallback
//                   3 = top3 per-thread fast path (768 values) + exact hist16 fallback
//   SEL_W3_CHUNK  : 32 (128-B CL, default) or 128 (512-B Wave32)
//   SEL_W3_QUADS  : 12 (low-G mode, default) or 6 (high-occupancy <= 80 VGPRs)
//   SEL_W3_SLOTS  : 24 (default, matches DSV41_SELECT1_SLOTS)
//   SEL_W3_NAME   : exported kernel symbol name (default: k_dsv41_select1)

#include "dsv41_select1.h"

#ifndef SEL_W3_MODE
#define SEL_W3_MODE 1
#endif
#ifndef SEL_W3_FILTER
#define SEL_W3_FILTER 3
#endif
#ifndef SEL_W3_CHUNK
#define SEL_W3_CHUNK 32
#endif
#ifndef SEL_W3_QUADS
#define SEL_W3_QUADS 12
#endif
#ifndef SEL_W3_SLOTS
#define SEL_W3_SLOTS DSV41_SELECT1_SLOTS
#endif
#ifndef SEL_W3_NAME
#define SEL_W3_NAME k_dsv41_select1
#endif

static_assert(SEL_W3_MODE == 1 || SEL_W3_MODE == 2, "mode must be 1 (filter) or 2 (root)");
static_assert(SEL_W3_FILTER >= 0 && SEL_W3_FILTER <= 3, "filter must be 0..3");
static_assert(SEL_W3_CHUNK == 32 || SEL_W3_CHUNK == 128, "chunk must be 32 or 128");
static_assert(SEL_W3_QUADS >= 2 && SEL_W3_QUADS <= 24 && (SEL_W3_QUADS % 2) == 0, "quads must be even in [2,24]");

using U = unsigned;
using W = unsigned long long;
constexpr U THREADS = 256, WAVES = 8, CAND = 2 * THREADS;
[[maybe_unused]] constexpr U REPS = 16, HSTRIDE = 257;
[[maybe_unused]] constexpr U SLOTS = SEL_W3_SLOTS, QUADS = SEL_W3_QUADS, FAIL = ~0u;

#if SEL_W3_MODE == 1
struct Local {
    U totals[WAVES];
    U top, cut, bin, need;
    alignas(16) W cand[CAND];
#if SEL_W3_FILTER == 0
    U h[WAVES][256];
#else
    U h[REPS][HSTRIDE];
#endif
};
#else
struct Local {
    U totals[WAVES];
    U top, cut, floor, bad, bin, size, need;
    U count[DSV41_SELECT1_GROUPS];
    alignas(16) W cand[CAND];
    union {
        U h[REPS][HSTRIDE];
        U list_id[2048];
    };
};
#endif

#ifdef DSV41_TEST_CPU
#define GROUP
#define LDS
#define INLINE inline
static Local local;
static U workitem(), groupid(), shuffle(U, U);
static void sync_threads();
static INLINE U bump(U &v, U x = 1) { return __atomic_fetch_add(&v, x, __ATOMIC_RELAXED); }
static INLINE void raise(U &v, U x) {
    U cur = __atomic_load_n(&v, __ATOMIC_RELAXED);
    while (x > cur && !__atomic_compare_exchange_n(&v, &cur, x, true, __ATOMIC_RELAXED, __ATOMIC_RELAXED)) {}
}
[[maybe_unused]] static INLINE void put(U &v, U x) { __atomic_fetch_or(&v, x, __ATOMIC_RELAXED); }
static INLINE U uniform(U x) { return x; }
#else
#define GROUP __attribute__((amdgpu_kernel, amdgpu_flat_work_group_size(THREADS, THREADS)))
#define LDS __attribute__((address_space(3)))
#define INLINE inline __attribute__((always_inline))
static INLINE U workitem() { return __builtin_amdgcn_workitem_id_x(); }
static INLINE U groupid() { return __builtin_amdgcn_workgroup_id_x(); }
static INLINE U shuffle(U x, U lane) { return __builtin_amdgcn_ds_bpermute(lane * 4, x); }
static INLINE void sync_threads() {
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup", "local");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup", "local");
}
static INLINE U bump(LDS U &v, U x = 1) { return __atomic_fetch_add(&v, x, __ATOMIC_RELAXED); }
static INLINE void raise(LDS U &v, U x) { __atomic_fetch_max(&v, x, __ATOMIC_RELAXED); }
[[maybe_unused]] static INLINE void put(LDS U &v, U x) { __atomic_fetch_or(&v, x, __ATOMIC_RELAXED); }
static INLINE U uniform(U x) { return __builtin_amdgcn_readfirstlane(x); }
#endif

// As TIERED of k_dsv41_select1_w2.cpp.
#define TIERED(v, N, limit) _Pragma("unroll") for (U b_ = 0; b_ < (N); b_ += 4) if (b_ < (limit)) \
    _Pragma("unroll") for (U v = b_; v < b_ + 4; v++)

static INLINE U least(U a, U b) { return a < b ? a : b; }
static INLINE U most(U a, U b) { return a > b ? a : b; }
[[maybe_unused]] static INLINE W least64(W a, W b) { return a < b ? a : b; }
[[maybe_unused]] static INLINE W most64(W a, W b) { return a > b ? a : b; }

static INLINE U order(U x) {
    if ((x << 1) == 0) x = 0;
    return (x & 0x80000000u) ? ~x : (x ^ 0x80000000u);
}

static INLINE U before(LDS Local &sm, U value, U tid) {
    U lane = tid & 31u, wave = uniform(tid >> 5), sum = value;
    #pragma unroll
    for (U step = 1u; step < 32u; step *= 2u) {
        U prior = shuffle(sum, (lane - step) & 31u);
        if (lane >= step) sum += prior;
    }
    if (lane == 31u) sm.totals[wave] = sum;
    sync_threads();
    #pragma unroll
    for (U i = 0; i < WAVES - 1; i++) if (i < wave) sum += sm.totals[i];
    return sum - value;
}

static INLINE U all_threads(LDS Local &sm) {
    U s = 0;
    #pragma unroll
    for (U i = 0; i < WAVES; i++) s += sm.totals[i];
    return uniform(s);
}

static INLINE void quad(U *k, const unsigned DSV41_GLOBAL *p) {
    __builtin_memcpy(k, __builtin_assume_aligned(p, 16), 16);
}

[[maybe_unused]] static INLINE void load_pairs2(W *dst, const W DSV41_GLOBAL *src) {
    __builtin_memcpy(dst, __builtin_assume_aligned(src, 16), 16);
}

[[maybe_unused]] static INLINE void store_pairs2(W DSV41_GLOBAL *dst, const W *src) {
    __builtin_memcpy(__builtin_assume_aligned(dst, 16), src, 16);
}

#if SEL_W3_MODE == 1

static INLINE U chunk_elem_base(U tid, U q, U G, U g) {
#if SEL_W3_CHUNK == 128
    U wave = uniform(tid >> 5), lane = tid & 31u;
    U c = (wave + 8u * q) * G + g;
    return (c << 7) + (lane << 2);
#else
    // One 128-B line per 8-lane sub-group).
    U sg = tid >> 3, sl = tid & 7u;
    U c = (sg + 32u * q) * G + g;
    return (c << 5) + (sl << 2);
#endif
}

static INLINE U chunk_quad_idx(U tid, U q, U G, U g) {
#if SEL_W3_CHUNK == 128
    U wave = uniform(tid >> 5), lane = tid & 31u;
    U c = (wave + 8u * q) * G + g;
    return (c << 5) + lane;
#else
    U sg = tid >> 3, sl = tid & 7u;
    U c = (sg + 32u * q) * G + g;
    return (c << 3) + sl;
#endif
}

static INLINE U wave_max(U x, U lane) {
    #pragma unroll
    for (U s = 16u; s >= 1u; s >>= 1) x = most(x, shuffle(x, lane ^ s));
    return x;
}

#if SEL_W3_QUADS <= 16
struct PassMask {
    W lo;
    INLINE void clear() { lo = 0; }
    INLINE void set(U i, bool v) { lo |= W(v) << i; }
    INLINE bool test(U i) const { return ((lo >> i) & 1ull) != 0; }
    INLINE U popcount() const { return U(__builtin_popcountll(lo)); }
};
#else
struct PassMask {
    W lo, hi;
    INLINE void clear() { lo = 0; hi = 0; }
    INLINE void set(U i, bool v) {
        if (i < 64u) lo |= W(v) << i;
        else hi |= W(v) << (i - 64u);
    }
    INLINE bool test(U i) const {
        return (((i < 64u ? (lo >> i) : (hi >> (i - 64u))) & 1ull) != 0);
    }
    INLINE U popcount() const { return U(__builtin_popcountll(lo) + __builtin_popcountll(hi)); }
};
#endif

#else // SEL_W3_MODE == 2

static INLINE U row_id(const Dsv41Select1Task &a, U i) {
    return (a.flags & DSV41_SELECT_LIFT) ? (8u * a.ids[i >> 3] + (i & 7u)) : i;
}

static INLINE U physical(const Dsv41Select1Task &a, U id) {
    U s = (a.flags & DSV41_SELECT_PHYSICAL) ? ((a.flags & DSV41_SELECT_RATIO2) ? 3u : 4u) : 1u;
    return (a.pids[id >> s] << s) + (id & ((1u << s) - 1u));
}

static INLINE W shuffle64(W x, U lane) {
    U lo = shuffle(U(x), lane);
    U hi = shuffle(U(x >> 32), lane);
    return W(lo) | (W(hi) << 32);
}

static INLINE void cas32(U &a, U &b, bool asc) {
    U lo = least(a, b), hi = most(a, b);
    a = asc ? lo : hi;
    b = asc ? hi : lo;
}

static INLINE void cas64(W &a, W &b, bool asc) {
    W lo = least64(a, b), hi = most64(a, b);
    a = asc ? lo : hi;
    b = asc ? hi : lo;
}

static INLINE void bitonic_merge_wave64(U &x0, U &x1, U lane, bool asc) {
    cas32(x0, x1, asc);
    #pragma unroll
    for (U j = 16u; j >= 1u; j >>= 1) {
        U p0 = shuffle(x0, lane ^ j);
        U p1 = shuffle(x1, lane ^ j);
        bool take_min = ((lane & j) == 0u) == asc;
        x0 = take_min ? least(x0, p0) : most(x0, p0);
        x1 = take_min ? least(x1, p1) : most(x1, p1);
    }
}

static INLINE void bitonic_merge_wave128(U &x0, U &x1, U &x2, U &x3, U lane, bool asc) {
    cas32(x0, x2, asc);
    cas32(x1, x3, asc);
    cas32(x0, x1, asc);
    cas32(x2, x3, asc);
    #pragma unroll
    for (U j = 16u; j >= 1u; j >>= 1) {
        U p0 = shuffle(x0, lane ^ j);
        U p1 = shuffle(x1, lane ^ j);
        U p2 = shuffle(x2, lane ^ j);
        U p3 = shuffle(x3, lane ^ j);
        bool take_min = ((lane & j) == 0u) == asc;
        x0 = take_min ? least(x0, p0) : most(x0, p0);
        x1 = take_min ? least(x1, p1) : most(x1, p1);
        x2 = take_min ? least(x2, p2) : most(x2, p2);
        x3 = take_min ? least(x3, p3) : most(x3, p3);
    }
}

static INLINE void bitonic_merge_wave64_u64(W &x0, W &x1, U lane, bool asc) {
    cas64(x0, x1, asc);
    #pragma unroll
    for (U j = 16u; j >= 1u; j >>= 1) {
        W p0 = shuffle64(x0, lane ^ j);
        W p1 = shuffle64(x1, lane ^ j);
        bool take_min = ((lane & j) == 0u) == asc;
        x0 = take_min ? least64(x0, p0) : most64(x0, p0);
        x1 = take_min ? least64(x1, p1) : most64(x1, p1);
    }
}

static INLINE void bitonic_sort_wave64_u64(W &x0, W &x1, U lane, bool asc_final) {
    #pragma unroll
    for (U ks = 2u; ks <= 16u; ks <<= 1) {
        bool asc = (lane & ks) == 0u;
        #pragma unroll
        for (U j = ks >> 1; j >= 1u; j >>= 1) {
            W p0 = shuffle64(x0, lane ^ j);
            W p1 = shuffle64(x1, lane ^ j);
            bool take_min = ((lane & j) == 0u) == asc;
            x0 = take_min ? least64(x0, p0) : most64(x0, p0);
            x1 = take_min ? least64(x1, p1) : most64(x1, p1);
        }
    }
    #pragma unroll
    for (U j = 16u; j >= 1u; j >>= 1) {
        W p0 = shuffle64(x0, lane ^ j);
        W p1 = shuffle64(x1, lane ^ j);
        bool lo_lane = (lane & j) == 0u;
        x0 = lo_lane ? least64(x0, p0) : most64(x0, p0);
        x1 = lo_lane ? most64(x1, p1)  : least64(x1, p1);
    }
    bitonic_merge_wave64_u64(x0, x1, lane, asc_final);
}

// Fast descending 64-bit bitonic sort of sm.cand[0..m-1] (m in {128, 256, 512}).
// Replaces the O(N^2) LDS loop with O(m log^2 m) lockstep wave-accelerated sort.
static INLINE void bitonic_sort_cand_desc(LDS Local &sm, U m, U tid) {
    const U wave = uniform(tid >> 5), lane = tid & 31u;
    const U nblocks = uniform(m >> 6); // 2, 4, or 8
    {
        bool active = wave < nblocks;
        U base = wave << 6;
        W x0 = active ? sm.cand[base + lane] : 0ull;
        W x1 = active ? sm.cand[base + 32u + lane] : 0ull;
        bitonic_sort_wave64_u64(x0, x1, lane, (wave & 1u) != 0u);
        if (active) {
            sm.cand[base + lane] = x0;
            sm.cand[base + 32u + lane] = x1;
        }
    }
    const U pairs = uniform(m >> 1);
    #pragma clang loop unroll(disable)
    for (U ks = 128u; ks <= m; ks <<= 1) {
        #pragma clang loop unroll(disable)
        for (U j = ks >> 1; j >= 64u;) {
            sync_threads();
            if (j >= 128u) {
                // Fused 2-stage (j, j/2) butterfly: 1 barrier instead of 2.
                U j2 = j >> 1;
                U mask = j2 - 1u;
                U quads4 = uniform(m >> 2);
                #pragma clang loop unroll(disable)
                for (U q = tid; q < quads4; q += THREADS) {
                    U i0 = ((q & ~mask) << 2) | (q & mask);
                    U i1 = i0 | j2, i2 = i0 | j, i3 = i2 | j2;
                    W v0 = sm.cand[i0], v1 = sm.cand[i1], v2 = sm.cand[i2], v3 = sm.cand[i3];
                    bool asc = (i0 & ks) != 0u;
                    cas64(v0, v2, asc);
                    cas64(v1, v3, asc);
                    cas64(v0, v1, asc);
                    cas64(v2, v3, asc);
                    sm.cand[i0] = v0; sm.cand[i1] = v1; sm.cand[i2] = v2; sm.cand[i3] = v3;
                }
                j >>= 2;
            } else {
                U mask = j - 1u;
                #pragma clang loop unroll(disable)
                for (U p = tid; p < pairs; p += THREADS) {
                    U lo_i = ((p & ~mask) << 1) | (p & mask);
                    U hi_i = lo_i | j;
                    W a = sm.cand[lo_i], b = sm.cand[hi_i];
                    bool asc = (lo_i & ks) != 0u;
                    cas64(a, b, asc);
                    sm.cand[lo_i] = a; sm.cand[hi_i] = b;
                }
                j >>= 1;
            }
        }
        sync_threads();
        bool active = wave < nblocks;
        U base = wave << 6;
        W x0 = active ? sm.cand[base + lane] : 0ull;
        W x1 = active ? sm.cand[base + 32u + lane] : 0ull;
        bitonic_merge_wave64_u64(x0, x1, lane, (base & ks) != 0u);
        if (active) {
            sm.cand[base + lane] = x0;
            sm.cand[base + 32u + lane] = x1;
        }
    }
    sync_threads();
}

// Half-barrier wave-128 + fused 2-stage ascending bitonic sort of sm.list_id[0..k-1] (k in {512, 2048}).
// k=512: 5 barriers (down from 10); k=2048: 11 barriers (down from 21).
static INLINE void bitonic_sort(LDS Local &sm, U k, U tid) {
    const U wave = uniform(tid >> 5), lane = tid & 31u;
    const U nblocks = uniform(k >> 7); // 4 for k=512, 16 for k=2048
    const U rounds = (nblocks + WAVES - 1u) / WAVES;
    #pragma clang loop unroll(disable)
    for (U r = 0; r < rounds; r++) {
        U blk = wave + r * WAVES;
        bool active = blk < nblocks;
        U base = blk << 7;
        U x0 = active ? sm.list_id[base + lane]       : 0u;
        U x1 = active ? sm.list_id[base + 32u + lane] : 0u;
        U x2 = active ? sm.list_id[base + 64u + lane] : 0u;
        U x3 = active ? sm.list_id[base + 96u + lane] : 0u;
        #pragma unroll
        for (U ks = 2u; ks <= 16u; ks <<= 1) {
            bool asc = (lane & ks) == 0u;
            #pragma unroll
            for (U j = ks >> 1; j >= 1u; j >>= 1) {
                U p0 = shuffle(x0, lane ^ j);
                U p1 = shuffle(x1, lane ^ j);
                U p2 = shuffle(x2, lane ^ j);
                U p3 = shuffle(x3, lane ^ j);
                bool take_min = ((lane & j) == 0u) == asc;
                x0 = take_min ? least(x0, p0) : most(x0, p0);
                x1 = take_min ? least(x1, p1) : most(x1, p1);
                x2 = take_min ? least(x2, p2) : most(x2, p2);
                x3 = take_min ? least(x3, p3) : most(x3, p3);
            }
        }
        #pragma unroll
        for (U j = 16u; j >= 1u; j >>= 1) {
            U p0 = shuffle(x0, lane ^ j);
            U p1 = shuffle(x1, lane ^ j);
            U p2 = shuffle(x2, lane ^ j);
            U p3 = shuffle(x3, lane ^ j);
            bool lo_lane = (lane & j) == 0u;
            x0 = lo_lane ? least(x0, p0) : most(x0, p0);
            x1 = lo_lane ? most(x1, p1)  : least(x1, p1);
            x2 = lo_lane ? least(x2, p2) : most(x2, p2);
            x3 = lo_lane ? most(x3, p3)  : least(x3, p3);
        }
        bitonic_merge_wave64(x0, x1, lane, true);
        bitonic_merge_wave64(x2, x3, lane, false);
        bitonic_merge_wave128(x0, x1, x2, x3, lane, (blk & 1u) == 0u);
        if (active) {
            sm.list_id[base + lane]       = x0;
            sm.list_id[base + 32u + lane] = x1;
            sm.list_id[base + 64u + lane] = x2;
            sm.list_id[base + 96u + lane] = x3;
        }
    }
    const U pairs = uniform(k >> 1);
    const U quads4 = uniform(k >> 2);
    #pragma clang loop unroll(disable)
    for (U ks = 256u; ks <= k; ks <<= 1) {
        #pragma clang loop unroll(disable)
        for (U j = ks >> 1; j >= 128u;) {
            sync_threads();
            if (j >= 256u) {
                U j2 = j >> 1;
                U mask = j2 - 1u;
                #pragma clang loop unroll(disable)
                for (U q = tid; q < quads4; q += THREADS) {
                    U i0 = ((q & ~mask) << 2) | (q & mask);
                    U i1 = i0 | j2, i2 = i0 | j, i3 = i2 | j2;
                    U v0 = sm.list_id[i0], v1 = sm.list_id[i1], v2 = sm.list_id[i2], v3 = sm.list_id[i3];
                    bool asc = (i0 & ks) == 0u;
                    cas32(v0, v2, asc);
                    cas32(v1, v3, asc);
                    cas32(v0, v1, asc);
                    cas32(v2, v3, asc);
                    sm.list_id[i0] = v0; sm.list_id[i1] = v1; sm.list_id[i2] = v2; sm.list_id[i3] = v3;
                }
                j >>= 2;
            } else {
                U mask = j - 1u;
                #pragma clang loop unroll(disable)
                for (U p = tid; p < pairs; p += THREADS) {
                    U lo_i = ((p & ~mask) << 1) | (p & mask);
                    U hi_i = lo_i | j;
                    U a = sm.list_id[lo_i], b = sm.list_id[hi_i];
                    bool asc = (lo_i & ks) == 0u;
                    cas32(a, b, asc);
                    sm.list_id[lo_i] = a; sm.list_id[hi_i] = b;
                }
                j >>= 1;
            }
        }
        sync_threads();
        #pragma clang loop unroll(disable)
        for (U r = 0; r < rounds; r++) {
            U blk = wave + r * WAVES;
            bool active = blk < nblocks;
            U base = blk << 7;
            U x0 = active ? sm.list_id[base + lane]       : 0u;
            U x1 = active ? sm.list_id[base + 32u + lane] : 0u;
            U x2 = active ? sm.list_id[base + 64u + lane] : 0u;
            U x3 = active ? sm.list_id[base + 96u + lane] : 0u;
            bitonic_merge_wave128(x0, x1, x2, x3, lane, (base & ks) == 0u);
            if (active) {
                sm.list_id[base + lane]       = x0;
                sm.list_id[base + 32u + lane] = x1;
                sm.list_id[base + 64u + lane] = x2;
                sm.list_id[base + 96u + lane] = x3;
            }
        }
    }
    sync_threads();
}

// Bitmap-free exact fallback over the whole row with 16-replica bank-conflict-free histogram.
static INLINE void full(LDS Local &sm, const Dsv41Select1Task &a, U tid) {
    const U n = a.n, last = (n - 1u) & ~3u, pinned = (a.flags & DSV41_SELECT_BLOCKS) ? (n - 1u) : ~0u;
    const U rep = tid & 15u;
    U prefix = 0, mask = 0, need = a.k, base = 0, out_base = 0;
    #pragma unroll
    for (U r = 0; r < REPS; r++) sm.h[r][tid] = 0;
    sync_threads();
    #pragma clang loop unroll(disable)
    for (U pass = 0; pass < 5u; pass++) {
        U bit = 24u - 8u * least(pass, 3u);
        #pragma clang loop unroll(disable)
        for (U c = 0; c < n; c += 32u * THREADS) {
            U row = c + 32u * tid, gt = 0, eq = 0;
            alignas(16) U k[32];
            #pragma unroll
            for (U i = 0; i < 32u; i += 4u) quad(&k[i], a.scores + least(row + i, last));
            #pragma unroll
            for (U i = 0; i < 32u; i++) {
                U key = (row + i == pinned) ? order(0x7f800000u) : order(k[i]);
                bool live = (row + i) < n;
                if (pass < 4u) {
                    if (live && (key & mask) == prefix) bump(sm.h[rep][255u - ((key >> bit) & 255u)]);
                } else {
                    gt |= U(live && key > prefix) << i;
                    eq |= U(live && key == prefix) << i;
                }
            }
            if (pass == 4u) {
                U seen = base + before(sm, __builtin_popcount(eq), tid);
                base += all_threads(sm);
                U keep = gt;
                #pragma clang loop unroll(disable)
                for (U m = eq; m && seen < need; m &= m - 1u, seen++) keep |= m & -m;
                sync_threads();
                U pos = out_base + before(sm, __builtin_popcount(keep), tid);
                out_base += all_threads(sm);
                #pragma clang loop unroll(disable)
                for (U m = keep; m; m &= m - 1u, pos++) {
                    sm.list_id[pos & 2047u] = row + __builtin_ctz(m);
                }
                sync_threads();
            }
        }
        if (pass == 4u) break;
        sync_threads();
        U size = 0;
        #pragma unroll
        for (U r = 0; r < REPS; r++) {
            size += sm.h[r][tid];
            sm.h[r][tid] = 0;
        }
        U prior = before(sm, size, tid);
        if (prior < need && need <= prior + size) {
            sm.bin = prefix | ((255u - tid) << bit);
            sm.need = need - prior;
        }
        sync_threads();
        prefix = uniform(sm.bin);
        need = uniform(sm.need);
        mask |= 255u << bit;
        sync_threads();
    }
    #pragma clang loop unroll(disable)
    for (U p = tid; p < a.k; p += THREADS) {
        U i = least(sm.list_id[p], n - 1u), id = row_id(a, i);
        if (a.ids_out) a.ids_out[p] = id;
        a.mapped_out[p] = physical(a, id);
    }
}

static INLINE void emit_sorted_outputs(LDS Local &sm, const Dsv41Select1Task &a, U tid) {
    const U n = a.n;
    const U span = uniform((a.flags & DSV41_SELECT_PHYSICAL) ? ((a.flags & DSV41_SELECT_RATIO2) ? 3u : 4u) : 1u);
    const U mask = (1u << span) - 1u;
    const U tiers = uniform(a.k >> 8);
    #pragma clang loop unroll(disable)
    for (U b = 0; b < tiers; b += 2u) {
        U p0 = tid + THREADS * b;
        U p1 = p0 + THREADS;
        U i0 = least(sm.list_id[p0], n - 1u);
        U i1 = least(sm.list_id[p1], n - 1u);
        U id0 = i0, id1 = i1;
        if (a.flags & DSV41_SELECT_LIFT) {
            id0 = 8u * a.ids[i0 >> 3] + (i0 & 7u);
            id1 = 8u * a.ids[i1 >> 3] + (i1 & 7u);
        }
        U m0 = (a.pids[id0 >> span] << span) + (id0 & mask);
        U m1 = (a.pids[id1 >> span] << span) + (id1 & mask);
        a.mapped_out[p0] = m0;
        a.mapped_out[p1] = m1;
        if (a.ids_out) {
            a.ids_out[p0] = id0;
            a.ids_out[p1] = id1;
        }
    }
}

#endif // SEL_W3_MODE

extern "C" GROUP void SEL_W3_NAME(const Dsv41Select1Task DSV41_GLOBAL *tasks, U count_a, U groups_a, U groups_b, U) {
#ifndef DSV41_TEST_CPU
    static LDS Local local;
#endif
    const U tid = workitem(), lane = tid & 31u;
    [[maybe_unused]] const U wave = uniform(tid >> 5);
    [[maybe_unused]] const U rep = tid & 15u;
    U g = groupid(), task = 0;

#if SEL_W3_MODE == 2
    (void)count_a; (void)groups_a; (void)groups_b;
    task = g;
    g = 0;
#else
    const U split = count_a * groups_a;
    if (g < split) {
        task = g / groups_a;
        g = g % groups_a;
    } else {
        U gb = groups_b ? groups_b : 1u;
        U rem = g - split;
        task = count_a + rem / gb;
        g = rem % gb;
    }
#endif

    const Dsv41Select1Task a = tasks[task];
    const U n = a.n, G = a.groups, pinned = (a.flags & DSV41_SELECT_BLOCKS) ? (n - 1u) : ~0u;
    const U cap = 1u << a.cap_shift;

#if SEL_W3_MODE == 1
    // ==================== PASS 1: LOCK-FREE CACHED FILTER ====================
    if (n <= a.k) return;
    const U lastq = (n - 1u) >> 2;
    alignas(16) U keys[4 * QUADS];
    #pragma unroll
    for (U i = 0; i < 4 * QUADS; i++) keys[i] = 0;
    #pragma unroll
    for (U b = 0; b < QUADS; b += 2u) if (b < a.quads) {
        #pragma unroll
        for (U q = b; q < b + 2u; q++) {
            quad(&keys[4 * q], a.scores + 4u * least(chunk_quad_idx(tid, q, G, g), lastq));
        }
    }

    // Zero LDS histogram while global loads are in flight.
    if (tid == 0u) local.top = 0;
#if SEL_W3_FILTER == 0
    #pragma unroll
    for (U w = 0; w < WAVES; w++) local.h[w][tid] = 0;
#else
    #pragma unroll
    for (U r = 0; r < REPS; r++) local.h[r][tid] = 0;
#endif
    sync_threads();

    // Decode scores + track per-thread peak (and top-2 / top-3 for fast path).
#if SEL_W3_FILTER >= 2
    U m1 = 0, m2 = 0;
#if SEL_W3_FILTER == 3
    U m3 = 0;
#endif
#else
    U peak = 0;
#endif
    #pragma unroll
    for (U b = 0; b < QUADS; b += 2u) if (b < a.quads) {
        #pragma unroll
        for (U q = b; q < b + 2u; q++) {
            U from = chunk_elem_base(tid, q, G, g);
            #pragma unroll
            for (U e = 0; e < 4u; e++) {
                U i = from + e, key = order(keys[4 * q + e]);
                if (i == pinned) key = order(0x7f800000u);
                keys[4 * q + e] = key = (i < n) ? key : 0u;
                U val = (i == pinned) ? 0u : key;
#if SEL_W3_FILTER == 2
                U l1 = least(m1, val);
                m1 = most(m1, val);
                m2 = most(m2, l1);
#elif SEL_W3_FILTER == 3
                U t1 = most(m1, val), l1 = least(m1, val);
                U t2 = most(m2, l1),  l2 = least(m2, l1);
                m3 = most(m3, l2);
                m1 = t1; m2 = t2;
#else
                peak = most(peak, val);
#endif
            }
        }
    }

#if SEL_W3_FILTER >= 2
    U peak = wave_max(m1, lane);
#else
    peak = wave_max(peak, lane);
#endif
    if (lane == 0u) raise(local.top, peak);
    sync_threads();
    const U top = uniform(local.top);

    U bound = 0;

#if SEL_W3_FILTER == 0 || SEL_W3_FILTER == 1
    // Direct full-histogram filter (8-wave cached or 16-replica bank-conflict-free).
    U hi = top, have = 0;
    #pragma clang loop unroll(disable)
    for (U shift = 17u;;) {
        TIERED(i, 4 * QUADS, 4 * a.quads) {
            U d = (hi - keys[i]) >> shift;
#if SEL_W3_FILTER == 0
            if (d < 256u && keys[i] && keys[i] <= hi) bump(local.h[wave][d]);
#else
            if (d < 256u && keys[i] && keys[i] <= hi) bump(local.h[rep][d]);
#endif
        }
        sync_threads();
        U size = 0;
#if SEL_W3_FILTER == 0
        #pragma unroll
        for (U w = 0; w < WAVES; w++) { size += local.h[w][tid]; local.h[w][tid] = 0; }
#else
        #pragma unroll
        for (U r = 0; r < REPS; r++) { size += local.h[r][tid]; local.h[r][tid] = 0; }
#endif
        U prior = have + before(local, size, tid);
        if (prior < a.want && a.want <= prior + size) {
            local.bin = tid;
            local.need = prior;
            local.cut = (prior + size < cap) ? (tid + 1u) : tid;
        }
        if (tid == 255u && prior + size < a.want) local.cut = FAIL;
        sync_threads();
        U cut = uniform(local.cut), bin = uniform(local.bin);
        have = uniform(local.need);
        if (cut == FAIL) {
            if (shift == 24u) break;
            shift = 24u;
            have = 0;
            continue;
        }
        if (cut == bin && shift >= 8u) { hi -= bin << shift; shift -= 8u; continue; }
        U width = (cut << shift) - 1u;
        bound = (cut == 0u) ? (hi + 1u) : (width >= hi ? 0u : hi - width);
        break;
    }

    PassMask pass;
    pass.clear();
    const U pick = most(bound, 1u);
    TIERED(i, 4 * QUADS, 4 * a.quads) pass.set(i, keys[i] >= pick);
    U at = before(local, pass.popcount(), tid);
    const U sent = all_threads(local);

#else // SEL_W3_FILTER == 2 (top2) or 3 (top3)
    // ---- Fast path: radix selection on only per-thread top-2 / top-3 (2 or 3 ds_add/thread.).
    U hi = top, have = 0;
    const U fast_cap = (a.want + cap) >> 1;
    #pragma clang loop unroll(disable)
    for (U shift = 17u;;) {
        auto add_m = [&](U v) {
            U d = (hi - v) >> shift;
            if (d < 256u && v && v <= hi) bump(local.h[rep][d]);
        };
        add_m(m1);
        add_m(m2);
#if SEL_W3_FILTER == 3
        add_m(m3);
#endif
        sync_threads();
        U size = 0;
        #pragma unroll
        for (U r = 0; r < REPS; r++) {
            size += local.h[r][tid];
            local.h[r][tid] = 0;
        }
        U prior = have + before(local, size, tid);
        U lim = (shift >= 8u) ? fast_cap : cap;
        if (prior < a.want && a.want <= prior + size) {
            local.bin = tid;
            local.need = prior;
            local.cut = (prior + size < lim) ? (tid + 1u) : tid;
        }
        if (tid == 255u && prior + size < a.want) local.cut = FAIL;
        sync_threads();
        U cut = uniform(local.cut), bin = uniform(local.bin);
        have = uniform(local.need);
        if (cut == FAIL) {
            if (shift == 24u) { bound = 0u; break; }
            shift = 24u;
            have = 0;
            continue;
        }
        if (cut == bin && shift >= 8u) { hi -= bin << shift; shift -= 8u; continue; }
        U width = (cut << shift) - 1u;
        bound = (cut == 0u) ? (hi + 1u) : (width >= hi ? 0u : hi - width);
        break;
    }

    PassMask pass;
    pass.clear();
    U pick = most(bound, 1u);
    TIERED(i, 4 * QUADS, 4 * a.quads) pass.set(i, keys[i] >= pick);
    U at = before(local, pass.popcount(), tid);
    U sent = all_threads(local);

    if (sent > cap) {
        // Rare exact fallback (clustered/tied/single-thread-spike): refine [bound, top] via hist16.
        // local.h is already zeroed from the preceding pass; sync_threads() inside before() drained it.
        U fhi = top, flo = most(bound, 1u), fhave = 0;
        #pragma clang loop unroll(disable)
        for (;;) {
            U range = fhi - flo;
            U shift = (range < 256u) ? 0u : (24u - U(__builtin_clz(range)));
            TIERED(i, 4 * QUADS, 4 * a.quads) {
                if (keys[i] >= flo && keys[i] <= fhi) bump(local.h[rep][(fhi - keys[i]) >> shift]);
            }
            sync_threads();
            U size = 0;
            #pragma unroll
            for (U r = 0; r < REPS; r++) {
                size += local.h[r][tid];
                local.h[r][tid] = 0;
            }
            U prior = fhave + before(local, size, tid);
            if (prior < a.want && a.want <= prior + size) {
                local.bin = tid;
                local.need = prior;
                local.cut = (prior + size < cap) ? (tid + 1u) : tid;
            }
            if (tid == 255u && prior + size < a.want) local.cut = FAIL;
            sync_threads();
            U cut = uniform(local.cut), bin = uniform(local.bin);
            fhave = uniform(local.need);
            if (cut == FAIL) { bound = 0u; break; }
            if (cut == bin && shift > 0u) {
                fhi -= bin << shift;
                U w = (1u << shift) - 1u;
                flo = (fhi - flo > w) ? (fhi - w) : flo;
                continue;
            }
            U width = (cut << shift) - 1u;
            bound = (cut == 0u) ? (fhi + 1u) : (width >= fhi ? 0u : fhi - width);
            break;
        }
        pass.clear();
        pick = most(bound, 1u);
        TIERED(i, 4 * QUADS, 4 * a.quads) pass.set(i, keys[i] >= pick);
        at = before(local, pass.popcount(), tid);
        sent = all_threads(local);
    }
#endif

    auto mine = a.pairs + (W(g) << a.cap_shift);
    const bool room = sent <= cap;
    if (!room) pass.clear();
    TIERED(i, 4 * QUADS, 4 * a.quads) if (pass.test(i)) {
        U elem = chunk_elem_base(tid, i >> 2, G, g) + (i & 3u);
        local.cand[at++] = W(keys[i]) | (W(elem) << 32);
    }
    sync_threads();
    if (room && (2u * tid) < sent) {
        alignas(16) W p2[2] = {local.cand[2u * tid], local.cand[2u * tid + 1u]};
        store_pairs2(mine + 2u * tid, p2);
    }
    if (tid == 0u) {
        a.sync[1u + g] = room ? (W(0x80000000u | sent) | (W(bound) << 32))
                              : (W(0x80000000u) | (W(~0u) << 32));
    }
    return;

#else // SEL_W3_MODE == 2
    // ==================== PASS 2: LOCK-FREE CACHED FAST ROOT ====================
    if (n <= a.k) {
        // Exact identity pass-through matching k_dsv41_select.cpp:68-94,110-117.
        // Touches zero scores/sync/pairs; when PHYSICAL, never writes mapped_out[pos] for pos >= n.
        const U shift = (a.flags & DSV41_SELECT_RATIO2) ? 3u : 4u;
        const U mask = (1u << shift) - 1u;
        #pragma clang loop unroll(disable)
        for (U pos = tid; pos < a.k; pos += THREADS) {
            const bool live = pos < n;
            const U id = live ? row_id(a, pos) : ~0u;
            if (a.ids_out) a.ids_out[pos] = id;
            if (a.flags & DSV41_SELECT_PHYSICAL) {
                if (live) {
                    a.mapped_out[pos] = (a.pids[id >> shift] << shift) + (id & mask);
                }
            } else if (a.mapped_out) {
                U group = 0u;
                if (n) {
                    const U block = live ? id : 0u;
                    group = (a.pids[block >> 1] << 1) + (block & 1u);
                }
                a.mapped_out[pos] = group;
            }
        }
        return;
    }
    if (tid < DSV41_SELECT1_GROUPS) local.count[tid] = 0;
    if (tid == 0u) { local.top = 0; local.floor = 0; local.bad = 0; }
    #pragma unroll
    for (U r = 0; r < REPS; r++) local.h[r][tid] = 0;
    sync_threads();

    if (tid < G) {
        W v = a.sync[1u + tid];
        if (v) {
            a.sync[1u + tid] = 0;
            local.count[tid] = U(v) & 0x7fffffffu;
            raise(local.floor, U(v >> 32));
        } else {
            put(local.bad, 1u);
        }
    }
    sync_threads();

    const U least_key = most(uniform(local.floor), 1u);
    const U slots2 = uniform(((G << a.cap_shift) + 511u) >> 9); // <= SLOTS / 2 (= 12)
    bool lost = uniform(local.bad) != 0u, failed = lost;
    if (!failed) {
        U key[SLOTS], idx[SLOTS];
        #pragma unroll
        for (U j = 0; j < SLOTS; j++) key[j] = idx[j] = 0;
        // Cached 128-bit (2-pair) vectorized loads from L2-hot a.pairs.
        #pragma unroll
        for (U b2 = 0; b2 < (SLOTS / 2u); b2 += 2u) if (b2 < slots2) {
            #pragma unroll
            for (U j2 = b2; j2 < b2 + 2u; j2++) {
                if (j2 < slots2) {
                    U s0 = 512u * j2 + 2u * tid;
                    alignas(16) W v[2];
                    load_pairs2(v, a.pairs + s0);
                    key[2u * j2]      = U(v[0]);
                    idx[2u * j2]      = U(v[0] >> 32);
                    key[2u * j2 + 1u] = U(v[1]);
                    idx[2u * j2 + 1u] = U(v[1] >> 32);
                }
            }
        }
        const U cap_mask = cap - 1u;
        const U cap_sh = a.cap_shift;
        #pragma unroll
        for (U b2 = 0; b2 < (SLOTS / 2u); b2 += 2u) if (b2 < slots2) {
            #pragma unroll
            for (U j2 = b2; j2 < b2 + 2u; j2++) {
                if (j2 < slots2) {
                    U s0 = 512u * j2 + 2u * tid;
                    U grp = s0 >> cap_sh;
                    U off0 = s0 & cap_mask;
                    U cnt = local.count[grp];
                    if (off0 >= cnt)      { key[2u * j2]      = 0; idx[2u * j2]      = 0; }
                    if (off0 + 1u >= cnt) { key[2u * j2 + 1u] = 0; idx[2u * j2 + 1u] = 0; }
                }
            }
        }
        U high = 0;
        const U active_slots = uniform(slots2 << 1);
        TIERED(j, SLOTS, active_slots) {
            if (key[j] < least_key) key[j] = 0;
            high = most(high, (idx[j] == pinned) ? 0u : key[j]);
        }
        #pragma unroll
        for (U s = 16u; s >= 1u; s >>= 1) high = most(high, shuffle(high, lane ^ s));
        if (lane == 0u) raise(local.top, high);
        sync_threads();
        U hi = uniform(local.top), lo = least_key, need = a.k - (pinned != ~0u), size = 0;
        failed = hi < lo;
        #pragma clang loop unroll(disable)
        while (!failed) {
            U range = hi - lo, shift = (range < 256u) ? 0u : (24u - U(__builtin_clz(range)));
            TIERED(j, SLOTS, active_slots) {
                if (key[j] >= lo && key[j] <= hi) bump(local.h[rep][(hi - key[j]) >> shift]);
            }
            sync_threads();
            U s = 0;
            #pragma unroll
            for (U r = 0; r < REPS; r++) {
                s += local.h[r][tid];
                local.h[r][tid] = 0;
            }
            U prior = before(local, s, tid);
            if (prior < need && need <= prior + s) {
                local.bin = tid;
                local.size = s;
                local.need = need - prior;
            }
            if (tid == 255u && prior + s < need) local.size = FAIL;
            sync_threads();
            size = uniform(local.size);
            if (size == FAIL) { failed = true; break; }
            hi -= uniform(local.bin) << shift;
            need = uniform(local.need);
            U width = (1u << shift) - 1u;
            lo = (hi - lo > width) ? (hi - width) : lo;
            if (size <= CAND) break;
            if (!shift) { failed = true; break; }
        }
        if (!failed) {
            // Collect strictly > hi (including pinned) directly into list_id, and [lo, hi] into cand.
            // Pack both counts into one 32-bit word (gt <= 2048 < 65536, eq <= 512 < 65536) so one
            // before() computes both exact offsets with zero atomic contention.
            U gt_mask = 0, eq_mask = 0;
            TIERED(j, SLOTS, active_slots) {
                gt_mask |= U(key[j] > hi) << j;
                eq_mask |= U(key[j] >= lo && key[j] <= hi) << j;
            }
            U packed = U(__builtin_popcount(gt_mask)) | (U(__builtin_popcount(eq_mask)) << 16);
            U off = before(local, packed, tid);
            U out_pos = off & 0xffffu;
            U cand_pos = off >> 16;
            const U base_out = all_threads(local) & 0xffffu;
            TIERED(j, SLOTS, active_slots) {
                if ((gt_mask >> j) & 1u) {
                    local.list_id[out_pos++] = idx[j];
                } else if ((eq_mask >> j) & 1u) {
                    local.cand[cand_pos++] = (W(key[j]) << 32) | (~idx[j]);
                }
            }
            sync_threads();
            if (size == need) {
                // Trivial exact boundary: all candidates in cand win, zero sort needed.
                #pragma clang loop unroll(disable)
                for (U c = tid; c < size; c += THREADS) {
                    local.list_id[base_out + c] = ~U(local.cand[c]);
                }
            } else if (size <= 64u) {
                // Zero-barrier 1-wave register bitonic sort for size <= 64 (99% of normal cases.).
                W c0 = (wave == 0u && lane < size) ? local.cand[lane] : 0ull;
                W c1 = (wave == 0u && (lane + 32u) < size) ? local.cand[lane + 32u] : 0ull;
                bitonic_sort_wave64_u64(c0, c1, lane, false);
                if (wave == 0u) {
                    if (lane < need) local.list_id[base_out + lane] = ~U(c0);
                    if (lane + 32u < need) local.list_id[base_out + lane + 32u] = ~U(c1);
                }
            } else {
                // Multi-wave 64-bit descending bitonic sort (m in {128, 256, 512}) — zero O(N^2).
                const U m = (size <= 128u) ? 128u : ((size <= 256u) ? 256u : 512u);
                #pragma clang loop unroll(disable)
                for (U c = tid; c < m; c += THREADS) {
                    if (c >= size) local.cand[c] = 0ull;
                }
                sync_threads();
                bitonic_sort_cand_desc(local, m, tid);
                #pragma clang loop unroll(disable)
                for (U c = tid; c < need; c += THREADS) {
                    local.list_id[base_out + c] = ~U(local.cand[c]);
                }
            }
            sync_threads();
            bitonic_sort(local, a.k, tid);
            emit_sorted_outputs(local, a, tid);
            return;
        }
    }
    if (tid == 0u) a.sync[0] = (a.sync[0] + (1ull << 32)) | W(lost);
    full(local, a, tid);
#endif
}
