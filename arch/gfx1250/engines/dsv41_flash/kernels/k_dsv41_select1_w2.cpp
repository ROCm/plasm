// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Coalesced, bitmap-free, low-LDS top-k selection for gfx1250.
// ABI-compatible with Dsv41Select1Task (128 B) and Dsv41Select1Args (24 B).
//
// Compile-time configuration:
//   SEL1_W2_CHUNK : 128 (512-B Wave32), 32 (128-B CL), 16 (64-B), or 8 (32-B)
//   SEL1_W2_QUADS : 6 (default, matches DSV41_SELECT1_QUADS) or 12 (smaller-G mode)
//   SEL1_W2_SLOTS : 24 (default, matches DSV41_SELECT1_SLOTS)
//   SEL1_W2_MODE  : 0 = 1-launch fused (filter + root + full fallback)
//                   1 = 2-launch Pass 1 (filter only, lock-free)
//                   2 = 2-launch Pass 2 (root + full fallback, lock-free)
//   SEL1_W2_NAME  : exported kernel symbol name (default: k_dsv41_select1)
#include "dsv41_select1.h"

#ifndef SEL1_W2_CHUNK
#define SEL1_W2_CHUNK 128
#endif
#ifndef SEL1_W2_QUADS
#define SEL1_W2_QUADS DSV41_SELECT1_QUADS
#endif
#ifndef SEL1_W2_SLOTS
#define SEL1_W2_SLOTS DSV41_SELECT1_SLOTS
#endif
#ifndef SEL1_W2_MODE
#define SEL1_W2_MODE 0
#endif
#ifndef SEL1_W2_NAME
#define SEL1_W2_NAME k_dsv41_select1
#endif

static_assert(SEL1_W2_CHUNK == 128 || SEL1_W2_CHUNK == 32 || SEL1_W2_CHUNK == 16 || SEL1_W2_CHUNK == 8,
              "chunk must be 128, 32, 16, or 8");
static_assert(SEL1_W2_QUADS >= 2 && SEL1_W2_QUADS <= 16 && (SEL1_W2_QUADS % 2) == 0, "quads must be even in [2,16]");

using U = unsigned;
using W = unsigned long long;
constexpr U THREADS = 256, WAVES = 8, CAND = 2 * THREADS;
[[maybe_unused]] constexpr U SLOTS = SEL1_W2_SLOTS, QUADS = SEL1_W2_QUADS, FAIL = ~0u;

#if SEL1_W2_MODE == 1
struct Local {
    U totals[WAVES];
    U top, cut, bin, need;
    W cand[CAND];
    U h[WAVES][256];
};
#else
struct Local {
    U totals[WAVES];
    U top, cut, floor, bad, bin, size, need, used, out_cnt;
    U count[DSV41_SELECT1_GROUPS];
    W cand[CAND];
    union {
        U h[WAVES][256];
        U list_id[2048];
    };
};
#endif

#ifndef DSV41_SELECT1_POLL
#define DSV41_SELECT1_POLL (1u << 20)
#endif

#ifdef DSV41_TEST_CPU
#define GROUP
#define LDS
#define INLINE inline
static Local local;
static U workitem(), groupid(), shuffle(U, U);
static void sync_threads();
static INLINE U bump(U &v, U x = 1) { U o = v; v += x; return o; }
static INLINE void raise(U &v, U x) { if (x > v) v = x; }
[[maybe_unused]] static INLINE void put(U &v, U x) { v |= x; }
[[maybe_unused]] static INLINE W load_dev(const W *p) { return *p; }
[[maybe_unused]] static INLINE void store_dev(W *p, W v) { *p = v; }
[[maybe_unused]] static INLINE void drain() {}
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
[[maybe_unused]] static INLINE W load_dev(const W DSV41_GLOBAL *p) { return __scoped_atomic_load_n(p, __ATOMIC_RELAXED, __MEMORY_SCOPE_DEVICE); }
[[maybe_unused]] static INLINE void store_dev(W DSV41_GLOBAL *p, W v) { __scoped_atomic_store_n(p, v, __ATOMIC_RELAXED, __MEMORY_SCOPE_DEVICE); }
[[maybe_unused]] static INLINE void drain() { __asm__ volatile("s_wait_storecnt 0x0" ::: "memory"); }
static INLINE U uniform(U x) { return __builtin_amdgcn_readfirstlane(x); }
#endif

// Unrolled loop over [0,N) in blocks of 4 that a uniform branch can skip.
#define TIERED(v, N, limit) _Pragma("unroll") for (U b_ = 0; b_ < (N); b_ += 4) if (b_ < (limit)) \
    _Pragma("unroll") for (U v = b_; v < b_ + 4; v++)

static INLINE U least(U a, U b) { return a < b ? a : b; }
static INLINE U most(U a, U b) { return a > b ? a : b; }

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

[[maybe_unused]] static INLINE U chunk_elem_base(U tid, U q, U G, U g) {
#if SEL1_W2_CHUNK == 128
    // Wave32 coalesced 512-B chunks (128 floats = 4 full 128-B cache lines per wave).
    U wave = uniform(tid >> 5), lane = tid & 31u;
    U c = (wave + 8u * q) * G + g;
    return (c << 7) + (lane << 2);
#elif SEL1_W2_CHUNK == 32
    // 128-B cache-line chunks (32 floats = 1 full 128-B cache line per 8-lane sub-group).
    U sg = tid >> 3, sl = tid & 7u;
    U c = (sg + 32u * q) * G + g;
    return (c << 5) + (sl << 2);
#elif SEL1_W2_CHUNK == 16
    // 64-B half-cache-line chunks (16 floats = 1 page per 4-lane sub-group).
    U sg = tid >> 2, sl = tid & 3u;
    U c = (sg + 64u * q) * G + g;
    return (c << 4) + (sl << 2);
#else
    // 32-B chunks (8 floats per 2-lane pair; identical interleaving to baseline select1).
    U sg = tid >> 1, sl = tid & 1u;
    U c = (sg + 128u * q) * G + g;
    return (c << 3) + (sl << 2);
#endif
}

[[maybe_unused]] static INLINE U chunk_quad_idx(U tid, U q, U G, U g) {
#if SEL1_W2_CHUNK == 128
    U wave = uniform(tid >> 5), lane = tid & 31u;
    U c = (wave + 8u * q) * G + g;
    return (c << 5) + lane;
#elif SEL1_W2_CHUNK == 32
    U sg = tid >> 3, sl = tid & 7u;
    U c = (sg + 32u * q) * G + g;
    return (c << 3) + sl;
#elif SEL1_W2_CHUNK == 16
    U sg = tid >> 2, sl = tid & 3u;
    U c = (sg + 64u * q) * G + g;
    return (c << 2) + sl;
#else
    U sg = tid >> 1, sl = tid & 1u;
    U c = (sg + 128u * q) * G + g;
    return (c << 1) + sl;
#endif
}

#if SEL1_W2_MODE != 1

static INLINE U row_id(const Dsv41Select1Task &a, U i) {
    return (a.flags & DSV41_SELECT_LIFT) ? (8u * a.ids[i >> 3] + (i & 7u)) : i;
}

static INLINE U physical(const Dsv41Select1Task &a, U id) {
    U s = (a.flags & DSV41_SELECT_PHYSICAL) ? ((a.flags & DSV41_SELECT_RATIO2) ? 3u : 4u) : 1u;
    return (a.pids[id >> s] << s) + (id & ((1u << s) - 1u));
}

static INLINE void bitonic_merge_wave64(U &x0, U &x1, U lane, bool asc) {
    U lo = least(x0, x1), hi = most(x0, x1);
    x0 = asc ? lo : hi;
    x1 = asc ? hi : lo;
    #pragma unroll
    for (U j = 16u; j >= 1u; j >>= 1) {
        U p0 = shuffle(x0, lane ^ j);
        U p1 = shuffle(x1, lane ^ j);
        bool take_min = ((lane & j) == 0u) == asc;
        x0 = take_min ? least(x0, p0) : most(x0, p0);
        x1 = take_min ? least(x1, p1) : most(x1, p1);
    }
}

// In-place ascending sort of sm.list_id[0..k-1] (k in {512, 2048}) using wave-accelerated bitonic sort.
static INLINE void bitonic_sort(LDS Local &sm, U k, U tid) {
    const U wave = uniform(tid >> 5), lane = tid & 31u;
    const U nblocks = uniform(k >> 6);
    #pragma clang loop unroll(disable)
    for (U blk = wave; blk < nblocks; blk += WAVES) {
        U base = blk << 6;
        U x0 = sm.list_id[base + lane];
        U x1 = sm.list_id[base + 32u + lane];
        #pragma unroll
        for (U ks = 2u; ks <= 16u; ks <<= 1) {
            bool asc = (lane & ks) == 0u;
            #pragma unroll
            for (U j = ks >> 1; j >= 1u; j >>= 1) {
                U p0 = shuffle(x0, lane ^ j);
                U p1 = shuffle(x1, lane ^ j);
                bool take_min = ((lane & j) == 0u) == asc;
                x0 = take_min ? least(x0, p0) : most(x0, p0);
                x1 = take_min ? least(x1, p1) : most(x1, p1);
            }
        }
        #pragma unroll
        for (U j = 16u; j >= 1u; j >>= 1) {
            U p0 = shuffle(x0, lane ^ j);
            U p1 = shuffle(x1, lane ^ j);
            bool lo_lane = (lane & j) == 0u;
            x0 = lo_lane ? least(x0, p0) : most(x0, p0);
            x1 = lo_lane ? most(x1, p1)  : least(x1, p1);
        }
        bitonic_merge_wave64(x0, x1, lane, (blk & 1u) == 0u);
        sm.list_id[base + lane] = x0;
        sm.list_id[base + 32u + lane] = x1;
    }
    const U pairs = uniform(k >> 1);
    #pragma clang loop unroll(disable)
    for (U ks = 128u; ks <= k; ks <<= 1) {
        #pragma clang loop unroll(disable)
        for (U j = ks >> 1; j >= 64u; j >>= 1) {
            sync_threads();
            U mask = j - 1u;
            #pragma clang loop unroll(disable)
            for (U p = tid; p < pairs; p += THREADS) {
                U lo_i = ((p & ~mask) << 1) | (p & mask);
                U hi_i = lo_i | j;
                U a = sm.list_id[lo_i];
                U b = sm.list_id[hi_i];
                bool asc = (lo_i & ks) == 0u;
                U mn = least(a, b), mx = most(a, b);
                sm.list_id[lo_i] = asc ? mn : mx;
                sm.list_id[hi_i] = asc ? mx : mn;
            }
        }
        sync_threads();
        #pragma clang loop unroll(disable)
        for (U blk = wave; blk < nblocks; blk += WAVES) {
            U base = blk << 6;
            U x0 = sm.list_id[base + lane];
            U x1 = sm.list_id[base + 32u + lane];
            bitonic_merge_wave64(x0, x1, lane, (base & ks) == 0u);
            sm.list_id[base + lane] = x0;
            sm.list_id[base + 32u + lane] = x1;
        }
    }
    sync_threads();
}

// Bitmap-free exact fallback over the whole row (rare: >CAND ties, cap overflow, or lost WG).
static INLINE void full(LDS Local &sm, const Dsv41Select1Task &a, U tid) {
    const U n = a.n, last = (n - 1u) & ~3u, pinned = (a.flags & DSV41_SELECT_BLOCKS) ? (n - 1u) : ~0u;
    const U wave = uniform(tid >> 5);
    U prefix = 0, mask = 0, need = a.k, base = 0, out_base = 0;
    #pragma unroll
    for (U w = 0; w < WAVES; w++) sm.h[w][tid] = 0;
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
                    if (live && (key & mask) == prefix) bump(sm.h[wave][255u - ((key >> bit) & 255u)]);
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
        for (U w = 0; w < WAVES; w++) {
            size += sm.h[w][tid];
            sm.h[w][tid] = 0;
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

#endif // SEL1_W2_MODE != 1

extern "C" GROUP void SEL1_W2_NAME(const Dsv41Select1Task DSV41_GLOBAL *tasks, U count_a, U groups_a, U groups_b, U) {
#ifndef DSV41_TEST_CPU
    static LDS Local local;
#endif
    const U tid = workitem(), wave = uniform(tid >> 5);
    U g = groupid(), task = 0;

#if SEL1_W2_MODE == 2
    // Pass 2 (lock-free root): 1 WG per task.
    (void)count_a; (void)groups_a; (void)groups_b;
    task = g;
    g = 0;
#else
    // O(1) task lookup.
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

#if SEL1_W2_MODE != 2
    // ---- Coalesced filter (all workgroups of a task)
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
#if SEL1_W2_MODE == 0
    const U state = (g == 0) ? U(load_dev(a.sync)) : 0u;
    if (tid < DSV41_SELECT1_GROUPS) local.count[tid] = 0;
    if (tid == 0) { local.top = 0; local.floor = 0; local.bad = 0; local.used = 0; local.out_cnt = 0; }
#else
    if (tid == 0) local.top = 0;
#endif
    #pragma unroll
    for (U w = 0; w < WAVES; w++) local.h[w][tid] = 0;
    sync_threads();

    U peak = 0;
    #pragma unroll
    for (U q = 0; q < QUADS; q++) {
        U from = chunk_elem_base(tid, q, G, g);
        #pragma unroll
        for (U e = 0; e < 4u; e++) {
            U i = from + e, key = order(keys[4 * q + e]);
            if (i == pinned) key = order(0x7f800000u);
            keys[4 * q + e] = key = (q < a.quads && i < n) ? key : 0u;
            peak = most(peak, (i == pinned) ? 0u : key);
        }
    }
    raise(local.top, peak);
    sync_threads();
    const U top = uniform(local.top);

    U bound = 0, hi = top, have = 0;
    #pragma clang loop unroll(disable)
    for (U shift = 17u;;) {
        TIERED(i, 4 * QUADS, 4 * a.quads) {
            U d = (hi - keys[i]) >> shift;
            if (d < 256u && keys[i] && keys[i] <= hi) bump(local.h[wave][d]);
        }
        sync_threads();
        U size = 0;
        #pragma unroll
        for (U w = 0; w < WAVES; w++) {
            size += local.h[w][tid];
            local.h[w][tid] = 0;
        }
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
        sync_threads();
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

    W pass = 0;
    const U pick = most(bound, 1u);
    #pragma unroll
    for (U i = 0; i < 4 * QUADS; i++) pass |= W(keys[i] >= pick) << i;
    U at = before(local, U(__builtin_popcountll(pass)), tid);
    const U sent = all_threads(local);
    auto mine = a.pairs + (W(g) << a.cap_shift);
    const bool room = sent <= cap;
    if (!room) pass = 0;
    TIERED(i, 4 * QUADS, 4 * a.quads) if ((pass >> i) & 1ull) {
        U elem = chunk_elem_base(tid, i >> 2, G, g) + (i & 3u);
        local.cand[at++] = W(keys[i]) | (W(elem) << 32);
    }
    sync_threads();
    W pair0 = local.cand[tid], pair1 = local.cand[tid + THREADS];
    if (tid < sent && room) store_dev(mine + tid, pair0);
    if (tid + THREADS < sent && room) store_dev(mine + tid + THREADS, pair1);
    drain();
    sync_threads();
    if (tid == 0) {
        store_dev(a.sync + 1 + g, room ? (W(0x80000000u | sent) | (W(bound) << 32))
                                       : (W(0x80000000u) | (W(~0u) << 32)));
    }
#if SEL1_W2_MODE == 1
    return;
#else
    if (g) return;
#endif
#endif // SEL1_W2_MODE != 2

#if SEL1_W2_MODE != 1
    // ---- Root merge (workgroup 0 in Mode 0, or Pass 2 in Mode 2)
#if SEL1_W2_MODE == 2
    if (tid < DSV41_SELECT1_GROUPS) local.count[tid] = 0;
    if (tid == 0) { local.top = 0; local.floor = 0; local.bad = 0; local.used = 0; local.out_cnt = 0; }
    #pragma unroll
    for (U w = 0; w < WAVES; w++) local.h[w][tid] = 0;
    sync_threads();
    if (tid < G) {
        W v = load_dev(a.sync + 1 + tid);
        if (v) {
            store_dev(a.sync + 1 + tid, 0);
            local.count[tid] = U(v) & 0x7fffffffu;
            raise(local.floor, U(v >> 32));
        } else {
            put(local.bad, 1u);
        }
    }
    sync_threads();
#else
    if (tid < G) {
        W v = 0;
        if (!(state & 1u)) {
            #pragma clang loop unroll(disable)
            for (U t = 0; t < DSV41_SELECT1_POLL; t++) {
                v = load_dev(a.sync + 1 + tid);
                if (v) break;
            }
        }
        if (v) {
            store_dev(a.sync + 1 + tid, 0);
            local.count[tid] = U(v) & 0x7fffffffu;
            raise(local.floor, U(v >> 32));
        } else {
            put(local.bad, 1u);
        }
    }
    sync_threads();
#endif

    const U least_key = most(uniform(local.floor), 1u);
    const U slots = uniform(((G << a.cap_shift) + THREADS - 1u) / THREADS);
    bool lost = uniform(local.bad) != 0u, failed = lost;
    if (!failed) {
        U key[SLOTS], idx[SLOTS];
        #pragma unroll
        for (U j = 0; j < SLOTS; j++) key[j] = idx[j] = 0;
        TIERED(j, SLOTS, slots) {
            W v = load_dev(a.pairs + tid + THREADS * j);
            key[j] = U(v);
            idx[j] = U(v >> 32);
        }
        TIERED(j, SLOTS, slots) {
            U s = tid + THREADS * j;
            if ((s & (cap - 1u)) >= local.count[s >> a.cap_shift]) key[j] = idx[j] = 0;
        }
        U high = 0;
        #pragma unroll
        for (U j = 0; j < SLOTS; j++) {
            if (key[j] < least_key) key[j] = 0;
            high = most(high, (idx[j] == pinned) ? 0u : key[j]);
        }
        raise(local.top, high);
        sync_threads();
        U hi = uniform(local.top), lo = least_key, need = a.k - (pinned != ~0u), size = 0;
        failed = hi < lo;
        #pragma clang loop unroll(disable)
        while (!failed) {
            U range = hi - lo, shift = (range < 256u) ? 0u : (24u - U(__builtin_clz(range)));
            TIERED(j, SLOTS, slots) {
                if (key[j] >= lo && key[j] <= hi) bump(local.h[wave][(hi - key[j]) >> shift]);
            }
            sync_threads();
            U s = 0;
            #pragma unroll
            for (U w = 0; w < WAVES; w++) {
                s += local.h[w][tid];
                local.h[w][tid] = 0;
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
            sync_threads();
        }
        if (!failed) {
            // Collect strictly > hi (including pinned) directly into list_id, and [lo, hi] into cand.
            // local.h is dead after the preceding sync_threads(), so local.list_id (unioned) is free.
            TIERED(j, SLOTS, slots) {
                if (key[j] > hi) {
                    local.list_id[bump(local.out_cnt)] = idx[j];
                } else if (key[j] >= lo) {
                    local.cand[bump(local.used)] = (W(key[j]) << 32) | (~idx[j]);
                }
            }
            sync_threads();
            #pragma clang loop unroll(disable)
            for (U c = tid; c < size; c += THREADS) {
                W own = local.cand[c];
                U better = 0, j = 0;
                #pragma clang loop unroll(disable)
                for (; j + 8u <= size; j += 8u) {
                    #pragma unroll
                    for (U e = 0; e < 8u; e++) better += local.cand[j + e] > own;
                }
                #pragma clang loop unroll(disable)
                for (; j < size; j++) better += local.cand[j] > own;
                if (better < need) {
                    local.list_id[bump(local.out_cnt)] = ~U(own);
                }
            }
            sync_threads();
            bitonic_sort(local, a.k, tid);
            emit_sorted_outputs(local, a, tid);
            return;
        }
    }
    if (tid == 0) store_dev(a.sync, (load_dev(a.sync) + (1ull << 32)) | W(lost));
    full(local, a, tid);
#endif // SEL1_W2_MODE != 1
}
