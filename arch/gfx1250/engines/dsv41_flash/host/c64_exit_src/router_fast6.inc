// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// r6 = r5b: RT_LOCALK, E = 384, top_k = 6, 97 to 384 rows, co-operative finish, 16 x 48 tiles.
//  1. Every group ranks its own 48 experts for each of its 16 rows, packs the best 6 a row in LDS and stores them as 12 whole
//     128 B lines (small pieces of shared lines were acknowledged late in r4).
//  2. The last group of a tile ranks the 8 x 6 candidates of a row in one parallel pass.
//  3. Wave 0 loads, sums and prefixes the expert counts of all tiles in registers. Tasks are written as in r2.
// Order: key = score + bias, descending; equal keys: lower expert id first. Finite keys are assumed.
struct RtFast { float raw[3], key[3]; uint32_t id[3]; uint32_t e, lr; float w; };
static_assert(RT_SEP_GEMM && RT_TILE_M == 16 && RT_TILE_E == 48 && RT_NOWAIT && RT_MAX_E == 384 && RT_MAX_TOPK == 6);

// 97 to 384 rows: from 97 the scratch below ends inside the 8*M*E buffer; more than 24 tiles take the r2 code.
DEV bool rt_fast384(const Dsv41RouterArgs& a, bool coop) { return a.E == 384 && a.top_k == 6 && coop && a.M >= 97 && a.M <= 384; }
// scratch after the M*E scores: counts [32 tiles][96 quads] (3 lines a tile), then candidates [tile][group][row][6] of 16 B (12 lines a group)
DEV uint32_t* rf_cnt(const Dsv41RouterArgs& a) { return reinterpret_cast<uint32_t*>(a.part + (uint32_t)(a.M * 384)); }
DEV uint32_t* rf_cand(const Dsv41RouterArgs& a, int tile) { return rf_cnt(a) + 96 * 32 + (uint32_t)(tile * 16 * 48 * 4); }

// sqrt_softplus of three values with selects: the same operations and results as sqrt_softplus, the three chains interleave
DEV void rf_softplus3(const float x[3], float o[3]) {
    float y[3], big[3], sml[3], l[3], v[3];
#pragma unroll
    for (int i = 0; i < 3; ++i) y[i] = expf(-fabsf(x[i]));
#pragma unroll
    for (int i = 0; i < 3; ++i) big[i] = logf(1.f + y[i]);
#pragma unroll
    for (int i = 0; i < 3; ++i) sml[i] = y[i] * (1.f - y[i] * (0.5f - y[i] * (1.f / 3.f)));
#pragma unroll
    for (int i = 0; i < 3; ++i) l[i] = y[i] < 1e-2f ? sml[i] : big[i];
#pragma unroll
    for (int i = 0; i < 3; ++i) { const float t = fmaxf(x[i], 0.f) + l[i]; v[i] = x[i] > 20.f ? x[i] : t; }
#pragma unroll
    for (int i = 0; i < 3; ++i) o[i] = sqrtf(v[i]);
}

// device scope, as every store that another group reads
DEV void rf_store3(float* p, const float v[3]) {
#ifdef RT_CPU
    __builtin_memcpy(p, v, 12);
#else
    typedef float f3 __attribute__((ext_vector_type(3)));
    const f3 r = {v[0], v[1], v[2]};
    __asm__ volatile("s_wait_alu depctr_va_vdst(0)\n\tglobal_store_b96 %0, %1, off scope:SCOPE_DEV\n\ts_wait_xcnt 0\n\t"
                     "s_wait_alu depctr_vm_vsrc(0)" :: "v"(p), "v"(r) : "memory");
#endif
}
DEV void rf_store4(void* p, const float v[4]) {
#ifdef RT_CPU
    __builtin_memcpy(p, v, 16);
#else
    typedef float f4 __attribute__((ext_vector_type(4)));
    const f4 r = {v[0], v[1], v[2], v[3]};
    __asm__ volatile("s_wait_alu depctr_va_vdst(0)\n\tglobal_store_b128 %0, %1, off scope:SCOPE_DEV\n\ts_wait_xcnt 0\n\t"
                     "s_wait_alu depctr_vm_vsrc(0)" :: "v"(p), "v"(r) : "memory");
#endif
}

DEV void rf_ld3(const uint32_t* p, uint32_t o[3]) {
#ifdef RT_CPU
    __builtin_memcpy(o, p, 12);
#else
    struct P3 { uint32_t a, b, c; };
    const P3 v = *reinterpret_cast<const P3*>(p);
    o[0] = v.a; o[1] = v.b; o[2] = v.c;
#endif
}

// Always loaded (other shapes: experts 0 to 2, not used): a load under a branch was waited for before the matrix product.
DEV void rf_bias(const Dsv41RouterArgs& a, bool fast, int eb, int tid, float b[3]) {
    const uint32_t* p = reinterpret_cast<const uint32_t*>(a.bias) + (fast ? eb * 48 + (tid & 15) * 3 : 0);
    uint32_t u[3];
    rf_ld3(p, u);
#pragma unroll
    for (int i = 0; i < 3; ++i) b[i] = __builtin_bit_cast(float, u[i]);
}

// Reduction in the c47 order (kw 0..7 from 0.f). Thread: row tid >> 4, experts 3 * (tid & 15) + {0, 1, 2}.
DEV void rf_reduce(const Dsv41RouterArgs& a, int eb, RtRows R, int tid, RtShared& sh, const float bias[3], RtFast& f) {
    const int row = tid >> 4, c0 = (tid & 15) * 3;
    float s[3] = {0.f, 0.f, 0.f};
#pragma unroll
    for (int kw = 0; kw < 8; ++kw)
#pragma unroll
        for (int i = 0; i < 3; ++i) s[i] += RT_RED16E[kw][row][c0 + i];
    if (RT_COLD(a.gate_temp != 1.0f)) {
#ifndef RT_CPU
        __asm__ volatile("" ::: "memory");           // keep the divisions out of the common path
#endif
#pragma unroll
        for (int i = 0; i < 3; ++i) s[i] = s[i] / a.gate_temp;
    }
    rf_softplus3(s, f.raw);
#if !defined(OMIT_SCORES)
    if (row < R.n) rf_store3(a.part + (uint32_t)((R.m0 + row) * 384 + eb * 48 + c0), f.raw);
#endif
#pragma unroll
    for (int i = 0; i < 3; ++i) {
        f.key[i] = f.raw[i] + bias[i];
        f.id[i] = (uint32_t)(eb * 48 + c0 + i);
    }
}

// Largest float below x (x finite). k >= x is the same as k > rf_below(x), also for -0 / +0.
DEV float rf_below(float x) {
    const uint32_t u = __builtin_bit_cast(uint32_t, x);
    const uint32_t v = x == 0.f ? 0x80000001u : ((int32_t)u < 0 ? u + 1u : u - 1u);
    return __builtin_bit_cast(float, v);
}

// The 16 lanes of a row hold its 48 keys, three each, in tie order (lane first, then position).
// rk[i] = how many of the 48 come before this lane's key i: larger, or equal and earlier. All pairs, no LDS, no barrier.
template<int X>
DEV void rf_rank_x(int lane, const RtFast& f, const float (&t)[4][3], uint32_t rk[3]) {
    // partner lane = lane ^ X; it is earlier exactly when this lane has the top bit of X set
    constexpr int B = X >= 8 ? 3 : X >= 4 ? 2 : X >= 2 ? 1 : 0;
#pragma unroll
    for (int j = 0; j < 3; ++j) {
        const float k = across<X>(f.key[j], lane);
#pragma unroll
        for (int i = 0; i < 3; ++i) rk[i] += k > t[B][i] ? 1u : 0u;
    }
#ifndef RT_CPU
    if constexpr ((X & 3) == 3) __builtin_amdgcn_sched_barrier(0);   // bounds the compare masks held in scalar registers
#endif
    if constexpr (X < 15) rf_rank_x<X + 1>(lane, f, t, rk);
}
DEV void rf_rank(int tid, const RtFast& f, uint32_t rk[3]) {
    const int lane = tid & 31;
    float t[4][3];
#pragma unroll
    for (int i = 0; i < 3; ++i) {
        const float lo = rf_below(f.key[i]);
#pragma unroll
        for (int b = 0; b < 4; ++b) t[b][i] = (lane >> b) & 1 ? lo : f.key[i];
    }
    rk[0] = (f.key[1] > f.key[0] ? 1u : 0u) + (f.key[2] > f.key[0] ? 1u : 0u);
    rk[1] = (f.key[0] >= f.key[1] ? 1u : 0u) + (f.key[2] > f.key[1] ? 1u : 0u);
    rk[2] = (f.key[0] >= f.key[2] ? 1u : 0u) + (f.key[1] >= f.key[2] ? 1u : 0u);
    rf_rank_x<1>(lane, f, t, rk);
}

DEV void rf_pack(int tid, RtShared& sh, const RtFast& f) {
    uint32_t rk[3];
    rf_rank(tid, f, rk);
    const int row = tid >> 4;
#pragma unroll
    for (int i = 0; i < 3; ++i) {
        const float v[4] = {f.key[i], f.raw[i], __builtin_bit_cast(float, f.id[i]), 0.f};
#if defined(ONLY_WINNERS)
        if (rk[i] < 6u) rt_st4(&sh.u.k.cand[row * 6 + (int)rk[i]][0], v);
#else
        rt_st4(&sh.u.k.cand[rk[i] < 6u ? row * 6 + (int)rk[i] : 96 + i * 256 + tid][0], v);  // 96 ..: private slot of this thread and value, not read
#endif
    }
}
DEV void rf_publish(const Dsv41RouterArgs& a, int eb, int tile, int tid, const RtShared& sh) {
    if (tid >= 96) return;
    float v[4];
    rt_ld4(&sh.u.k.cand[tid][0], v);
    rf_store4(rf_cand(a, tile) + (eb * 96 + tid) * 4, v);
}

// ---- last group of a tile
DEV void rf_cand_load(const Dsv41RouterArgs& a, int tile, RtRows R, int tid, RtFast& f) {
    const int row = tid >> 4, c0 = (tid & 15) * 3;
    const float* s = reinterpret_cast<const float*>(rf_cand(a, tile)) + (row < R.n ? row : 0) * 6 * 4;
    float v[3][4];
#pragma unroll
    for (int i = 0; i < 3; ++i) {
        const int c = c0 + i, g = (c * 43) >> 8;             // group c / 6, rank c % 6
        rt_ld4(s + 4 * (g * 96 + c - 6 * g), v[i]);
    }
#pragma unroll
    for (int i = 0; i < 3; ++i) {
        f.key[i] = v[i][0]; f.raw[i] = v[i][1]; f.id[i] = __builtin_bit_cast(uint32_t, v[i][2]);
    }
}

DEV void rf_pick(RtRows R, int tid, RtShared& sh, const RtFast& f) {
    uint32_t rk[3];
    rf_rank(tid, f, rk);                            // candidates of a row are in tie order: group, then rank in the group
    const int row = tid >> 4;
    if (row >= R.n) return;
#pragma unroll
    for (int i = 0; i < 3; ++i)
        if (rk[i] < 6u) {
            sh.u.k.raw[row][rk[i]] = f.raw[i];
            sh.u.k.id[row][rk[i]] = f.id[i];
            lds_or(&(&RT_MASK[0][0])[f.id[i]], 1u << row);  // one word an expert: an expert is picked at most once a row
        }
}

DEV void rf_counts(const Dsv41RouterArgs& a, int tile, int tid, const RtShared& sh) {
    if (tid >= 96) return;
    float m[4];
    rt_ld4(reinterpret_cast<const float*>(&(&RT_MASK[0][0])[4 * tid]), m);
    uint32_t v = 0;
#pragma unroll
    for (int i = 0; i < 4; ++i) v |= popc(__builtin_bit_cast(uint32_t, m[i])) << (8 * i);
    RT_PUT(rf_cnt(a)[tile * 96 + tid], v);
}

DEV void rf_weights(const Dsv41RouterArgs& a, RtRows R, int tid, const RtShared& sh, RtFast& f) {
    if (tid >= R.n * 6) return;
    const int row = (tid * 43) >> 8, k = tid - 6 * row;     // tid < 96
    float r[8];
    rt_ld4(&sh.u.k.raw[row][0], r); rt_ld4(&sh.u.k.raw[row][4], r + 4);
    const uint32_t e = sh.u.k.id[row][k];
    const float mine = sh.u.k.raw[row][k];
    float sum = 0.f;
#pragma unroll
    for (int i = 0; i < 6; ++i) sum += r[i];
    f.e = e;
    f.w = (mine / (sum + 1.e-20f)) * a.route_scale;
    f.lr = popc((&RT_MASK[0][0])[e] & ((1u << row) - 1u));
}

DEV void rf_outputs(const Dsv41RouterArgs& a, RtRows R, int tid, const RtFast& f) {
    if (tid >= R.n * 6) return;
    a.topk_ids[(uint32_t)(R.m0 * 6 + tid)] = (int32_t)f.e;
    a.topk_w[(uint32_t)(R.m0 * 6 + tid)] = f.w;
}

// exclusive prefix over the 32 lanes; *all = the sum
DEV uint32_t rf_scan(uint32_t v, int lane, uint32_t* all) {
    uint32_t s = v;
#ifdef RT_CPU
    for (int d = 1; d <= 16; d *= 2) { const uint32_t p = gather32(s, (lane - d) & 31); if (lane >= d) s += p; }
    *all = gather32(s, 31);
#else
    s += __builtin_amdgcn_update_dpp(0u, s, 0x111, 15, 15, false);   // row_shr 1, 2, 4, 8: lanes 0-15 and 16-31
    s += __builtin_amdgcn_update_dpp(0u, s, 0x112, 15, 15, false);
    s += __builtin_amdgcn_update_dpp(0u, s, 0x114, 15, 15, false);
    s += __builtin_amdgcn_update_dpp(0u, s, 0x118, 15, 15, false);
    const uint32_t low = __builtin_amdgcn_readlane(s, 15);
    if (lane >= 16) s += low;
    *all = __builtin_amdgcn_readlane(s, 31);
#endif
    return s - v;
}

template<int N>
DEV void rf_tail_n(const Dsv41RouterArgs& a, int tile, int nt, int tid, RtShared& sh) {
    const uint32_t* c = rf_cnt(a);
    uint32_t x[N][3];                                // [tile][quad 3 * tid + i]
#pragma unroll
    for (int t = 0; t < N; ++t) rf_ld3(c + t * 96 + tid * 3, x[t]);
    // One byte an expert, at most 16 a tile: eight tiles add up without a carry into the next byte. Widen after each eight.
    const uint32_t in_all = (1u << nt) - 1u, in_pre = (1u << tile) - 1u;     // tile < nt <= 24
    uint32_t pre[3][2] = {}, tot[3][2] = {};
#pragma unroll
    for (int i = 0; i < 3; ++i)
#pragma unroll
        for (int g = 0; g < N; g += 8) {
            uint32_t all8 = 0, pre8 = 0;
#pragma unroll
            for (int t = g; t < g + 8 && t < N; ++t) {
                const uint32_t v = x[t][i];
                all8 += v & (uint32_t)((int32_t)(in_all << (31 - t)) >> 31);
                pre8 += v & (uint32_t)((int32_t)(in_pre << (31 - t)) >> 31);
            }
            tot[i][0] += all8 & 0x00ff00ffu; tot[i][1] += (all8 >> 8) & 0x00ff00ffu;
            pre[i][0] += pre8 & 0x00ff00ffu; pre[i][1] += (pre8 >> 8) & 0x00ff00ffu;
        }
    uint32_t off[12], run = 0;
#pragma unroll
    for (int q = 0; q < 12; ++q) {
        off[q] = run;
        run += (((tot[q >> 2][q & 1] >> (q & 2 ? 16 : 0)) & 0xffffu) + 15u) >> 4;
    }
    uint32_t all;
    const uint32_t base = rf_scan(run, tid, &all);
#pragma unroll
    for (int q = 0; q < 12; ++q) {
        const uint32_t p = (pre[q >> 2][q & 1] >> (q & 2 ? 16 : 0)) & 0xffffu;
        const uint32_t n = (tot[q >> 2][q & 1] >> (q & 2 ? 16 : 0)) & 0xffffu;
        sh.u.k.ent[q * 32 + tid][0] = p | (n << 16);
        sh.u.k.ent[q * 32 + tid][1] = base + off[q];
    }
    if (tid == 0) {
        sh.u.k.total = all;
        if (tile == 0) *a.n_tasks = all <= (uint32_t)a.max_tasks ? all : ~0u;
    }
}

DEV void rf_tail(const Dsv41RouterArgs& a, int tile, int nt, int tid, RtShared& sh) {   // wave 0 only
    if (nt <= 12) rf_tail_n<12>(a, tile, nt, tid, sh);
    else rf_tail_n<24>(a, tile, nt, tid, sh);
}

DEV void rf_emit(const Dsv41RouterArgs& a, RtRows R, int tid, const RtShared& sh, const RtFast& f) {
    if (tid >= R.n * 6) return;
    const uint32_t l = (f.e * 171u) >> 11, at = (f.e - 12u * l) * 32u + l;
    const uint32_t p0 = sh.u.k.ent[at][0], toff = sh.u.k.ent[at][1];
    if (sh.u.k.total > (uint32_t)a.max_tasks) return;
    const uint32_t pu = (uint32_t)(R.m0 * 6 + tid), rank = (p0 & 0xffffu) + f.lr;
    rt_emit_single_pick(a, (int)f.e, pu, (pu * 21846u) >> 17, rank, p0 >> 16, toff + (rank >> 4), f.w);
}
