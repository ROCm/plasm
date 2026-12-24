// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// One launch for the MoE half of a layer at small M: bf16 router, routed fp4 + shared fp8 gate/up, down projection.
// 256 workgroups x 256 threads. Every workgroup waits only on producers with a lower or nearby number:
//   0..15    shared gate/up, 32 intermediate columns each (two take a second block); needs no routing result
//   16..39   router tile of 16 experts, then index j = 36..39 of token t = (wg - 16) % 6
//   40..255  token t = (wg - 40) / 36, index j = (wg - 40) % 36
//   j <  6K : gate/up of (token t, pick j / 6, 96 intermediate columns j % 6), K split over the 8 waves
//   every j : down projection of output columns [128 j, 128 j + 128), all picks + the shared expert, 16 columns a wave
// M > 6 repeats with t += 6. Launch progress needs 76 resident workgroups (shared, router, one token), not all 256.
// Each workgroup selects the top-k of its own token, so there is no task list and no global step between the stages.
// Down weights stream behind the gate/up weights and stay in registers. Each output element has one writer: no float atomics.
// Code size matters: the launch prefetches 32,640 B of code at most, and a miss later costs about 0.5 us per 256 B in every
// wave. So each blob holds one routing shape (MM_SHAPE = E) and stays below that limit.
#include "dsv41_moe_mono_abi.h"
#ifdef MM_CPU
#include "mm_cpu.h"
#else
#include <hip/hip_runtime.h>
#define DEV static __device__ inline __attribute__((always_inline))
#endif
#pragma clang fp contract(off)

#ifndef MM_NAME
#define MM_NAME dsv41_moe_mono_m16
#endif
#ifndef MM_WIN
#define MM_WIN 8
#endif
typedef int i32x4 __attribute__((ext_vector_type(4)));
typedef int i32x16 __attribute__((ext_vector_type(16)));
typedef float f32x4 __attribute__((ext_vector_type(4)));
typedef float f32x8 __attribute__((ext_vector_type(8)));
typedef unsigned short u16x16 __attribute__((ext_vector_type(16)));
using u8 = uint8_t;
using u32 = uint32_t;
using u64 = uint64_t;

#ifndef MM_CPU
typedef __bf16 bf16x16 __attribute__((ext_vector_type(16)));
DEV u32 ld32(const void* p) { return __hip_atomic_load((const u32*)p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV u64 ld64(const void* p) { return __hip_atomic_load((const u64*)p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV void st32(void* p, u32 v) { __hip_atomic_store((u32*)p, v, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV void st8(void* p, u8 v) { __hip_atomic_store((u8*)p, v, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV void st32_sys(void* p, u32 v) { __hip_atomic_store((__attribute__((address_space(1))) u32*)p, v, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
DEV void add32(u32* p, u32 v) { (void)__hip_atomic_fetch_add(p, v, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV u32 add32_rtn(u32* p, u32 v) { return __hip_atomic_fetch_add(p, v, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); }
DEV void drain_stores() { asm volatile("s_wait_storecnt 0x0" ::: "memory"); }
DEV void wg_barrier() { asm volatile("s_wait_dscnt 0x0\n\ts_barrier_signal -1\n\ts_barrier_wait -1" ::: "memory"); }
DEV void fence_sched() { asm volatile("" ::: "memory"); __builtin_amdgcn_sched_barrier(0); }
DEV u32 first(u32 v) { return __builtin_amdgcn_readfirstlane(v); }
DEV u32 lane_read(u32 v, u32 l) { return __builtin_amdgcn_readlane(v, l); }
DEV u32 ballot(bool b) { return __builtin_amdgcn_ballot_w32(b); }
template <int X> DEV u32 lane_xor(u32 v) {
    if constexpr (X < 16) return (u32)__builtin_amdgcn_mov_dpp((int)v, 0x160 + X, 15, 15, false);
    else return (u32)__builtin_amdgcn_permlane_xor((int)v, 16, 32);
}
DEV u32 ticks() { return (u32)__builtin_amdgcn_s_sendmsg_rtnl(0x83); }
DEV i32x4 ld128(const u8* p) { return *(const i32x4*)p; }
DEV i32x4 ld128_nt(const u8* p) { return __builtin_nontemporal_load((const i32x4*)p); }
DEV u32 ld32_nt(const u8* p) { return __builtin_nontemporal_load((const u32*)p); }
DEV int scale_reg(u32 s) {
    int v = (int)__builtin_amdgcn_perm(s, s, 0x03010200u);
    asm volatile("" : "+v"(v));
    return v;
}
DEV f32x8 mm_f4f8(i32x16 a, i32x16 b, f32x8 c, int sa, int sb) {   // A fp4, B fp8
    return __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(4, a, 0, b, (short)0, c, 0, 0, sa, 0, 0, sb, false, false);
}
DEV f32x8 mm_f8f4(i32x16 a, i32x16 b, f32x8 c, int sa, int sb) {   // A fp8, B fp4
    return __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(0, a, 4, b, (short)0, c, 0, 0, sa, 0, 0, sb, false, false);
}
DEV f32x8 mm_f8f8(i32x16 a, i32x16 b, f32x8 c, int sa, int sb) {
    return __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(0, a, 0, b, (short)0, c, 0, 0, sa, 0, 0, sb, false, false);
}
DEV f32x8 mm_bf16(u16x16 a, u16x16 b, f32x8 c) {
    return __builtin_amdgcn_wmma_f32_16x16x32_bf16(false, __builtin_bit_cast(bf16x16, a), false, __builtin_bit_cast(bf16x16, b), (short)0, c, false, false);
}
DEV u32 fp8_pair(float a, float b) { return (u32)__builtin_amdgcn_cvt_pk_fp8_f32(a, b, 0u, false) & 0xFFFFu; }
DEV float exp2_hw(float x) { return __builtin_amdgcn_exp2f(x); }
DEV float rcp_hw(float x) { return __builtin_amdgcn_rcpf(x); }
DEV i32x16 undef16() { i32x16 v; asm volatile("" : "=v"(v)); return v; }
#endif

DEV u32 f2u(float f) { return __builtin_bit_cast(u32, f); }
DEV float u2f(u32 u) { return __builtin_bit_cast(float, u); }
template <int X> DEV float fmax_xor(float v) { return fmaxf(v, u2f(lane_xor<X>(f2u(v)))); }
DEV float wave_max(float v) { return fmax_xor<16>(fmax_xor<8>(fmax_xor<4>(fmax_xor<2>(fmax_xor<1>(v))))); }

// ---- sync words, one 128 B line each ----
static constexpr u32 LINE = 32;
DEV u32* rt_ctr(const Dsv41MoeMonoArgs& a, u32 t) { return a.sync + LINE * t; }            // router rows ready
DEV u32* gu_ctr(const Dsv41MoeMonoArgs& a, u32 t) { return a.sync + LINE * (16 + t); }     // token's mid rows ready
DEV u32* gu_seen(const Dsv41MoeMonoArgs& a, u32 t) { return a.sync + LINE * (32 + t); }
DEV u32* sh_ctr(const Dsv41MoeMonoArgs& a) { return a.sync + LINE * 48; }
DEV u32* sh_seen(const Dsv41MoeMonoArgs& a) { return a.sync + LINE * 49; }
DEV u32* err_word(const Dsv41MoeMonoArgs& a) { return a.sync + MM_ERR_WORD; }
static_assert(LINE * 50 == MM_ERR_WORD && (MM_ERR_WORD + 1) * 4 <= MM_SYNC_BYTES, "sync layout");

DEV u32 dst_ld(const Dsv41MoeMonoArgs& a) { return a.dst_ld ? a.dst_ld : MM_H; }

// Bounded wait. Returns false on timeout or when any workgroup has raised the error word.
DEV bool wait_for(const Dsv41MoeMonoArgs& a, const u32* p, u32 want) {
    const u32 limit = a.timeout_ticks ? a.timeout_ticks : 200000u, t0 = ticks();
    for (u32 n = 1;; n++) {
        const u32 v = first(ld32(p)), e = first(ld32(err_word(a)));
        if (e != 0u) return false;                     // first: counters are stale after an error
        if (v == want) return true;
        if ((n & 15u) == 0u && ticks() - t0 > limit) return false;
    }
}
DEV void raise(const Dsv41MoeMonoArgs& a, u32 bits) {
#ifdef MM_CPU
    __atomic_fetch_or(err_word(a), bits, __ATOMIC_RELAXED);
#else
    (void)__hip_atomic_fetch_or(err_word(a), bits, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
#endif
}

union Lds {
    float rt[8][256];                    // router partials
    float sh[2][8][16][32];              // shared gate/up partials
    struct {
        float red[3][2][8][32];          // routed gate/up partials, one token row
        u32 mid[7][160];                 // the token's intermediate rows: picks, then shared
        u32 mids[7][5];
        u32 id[6];
        float w[6];
        u32 bad_route, bad_rows;         // two words: a slow wave may still read the first while the second is written
    } e;
};

DEV i32x16 cat4(i32x4 a, i32x4 b, i32x4 c, i32x4 d) {
    return i32x16{a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3], c[0], c[1], c[2], c[3], d[0], d[1], d[2], d[3]};
}
// fp8 row fragments go in the order 0, 2, 1, 3
DEV i32x16 fp8_tile(const u8* p) { const i32x4 a = ld128(p), c = ld128(p + 64), b = ld128(p + 32), d = ld128(p + 96); return cat4(a, c, b, d); }
DEV i32x16 fp8_tile_nt(const u8* p) { const i32x4 a = ld128_nt(p), c = ld128_nt(p + 64), b = ld128_nt(p + 32), d = ld128_nt(p + 96); return cat4(a, c, b, d); }
DEV i32x16 fp4_tile_nt(const u8* p) { const i32x4 a = ld128_nt(p), b = ld128_nt(p + 512), z = {0, 0, 0, 0}; return cat4(a, b, z, z); }

// ---- router tile: 16 experts, 8 waves x 640 columns, partials added in wave order ----
DEV float sqrt_softplus(float x) {
    if (x > 20.f) return sqrtf(x);
    const float y = expf(-fabsf(x));
    const float l = y < 1e-2f ? y * (1.f - y * (0.5f - y * (1.f / 3.f))) : logf(1.f + y);
    return sqrtf(fmaxf(x, 0.f) + l);
}
DEV void router_tile(const Dsv41MoeMonoArgs& a, u32 e0, u32 tid, Lds& L) {
    const u32 wave = first(tid >> 5), l = tid & 31, lr = l & 15, lh = l >> 4;
    const u64 col = (u64)wave * 640 + lh * 16;
    const uint16_t* xp = a.xn + (u64)(lr < a.M ? lr : 0) * MM_H + col;
    const uint16_t* wp = a.rw + (u64)(e0 + lr) * MM_H + col;
    f32x8 c = {0, 0, 0, 0, 0, 0, 0, 0};
    u16x16 x[20], w[20];
#pragma unroll
    for (int k = 0; k < 10; k++) { w[k] = *(const u16x16*)(wp + 32 * k); x[k] = *(const u16x16*)(xp + 32 * k); }
    fence_sched();
#pragma unroll
    for (int b = 0; b < 4; b++) {
#pragma unroll
        for (int k = 5 * b; k < 5 * b + 5; k++) c = mm_bf16(x[k], w[k], c);
        if (b < 2) {
#pragma unroll
            for (int k = 5 * b + 10; k < 5 * b + 15; k++) { w[k] = *(const u16x16*)(wp + 32 * k); x[k] = *(const u16x16*)(xp + 32 * k); }
        }
        fence_sched();
    }
    // the swizzle gives each of the 32 lanes its own bank
#pragma unroll
    for (u32 v = 0; v < 8; v++) L.rt[wave][64 * (v >> 1) + 32 * lh + 16 * (lh ^ (v & 1)) + lr] = c[v];
    wg_barrier();
    const u32 row = tid >> 4, de = tid & 15;
    if (row < a.M) {
        const u32 rh = row >> 3, rv = row & 7, idx = 64 * (rv >> 1) + 32 * rh + 16 * (rh ^ (rv & 1)) + de;
        float s = 0.f;
#pragma unroll
        for (int k = 0; k < 8; k++) s += L.rt[k][idx];
        st32(a.part + (u64)row * a.E + e0 + de, f2u(sqrt_softplus(a.gate_temp == 1.0f ? s : s / a.gate_temp)));
    }
    drain_stores();
    if (row < a.M && de == 0) add32(rt_ctr(a, row), 1);
}

// ---- top-k of one token by one wave; lane l scores experts [l E/32, (l+1) E/32) ----
// Ties go to the lowest expert id. A winner's weight is its router value over the sum of the winners.
template <int N, int K>
DEV u32 choose(const Dsv41MoeMonoArgs& a, u32 t, u32 lane, Lds& L) {
    float raw[N], sc[N];
    const float* row = a.part + (u64)t * a.E + lane * N;
#pragma unroll
    for (int i = 0; i < N; i += 2) { const u64 v = ld64(row + i); raw[i] = u2f((u32)v); raw[i + 1] = u2f((u32)(v >> 32)); }
#pragma unroll
    for (int i = 0; i < N; i++) sc[i] = raw[i] + a.bias[lane * N + i];
    u32 id[K];
    float w[K], sum = 0.f;
#pragma unroll
    for (int k = 0; k < K; k++) {
        float v = sc[0], r = raw[0];
        u32 at = 0;
#pragma unroll
        for (int i = 1; i < N; i++) if (sc[i] > v) { v = sc[i]; r = raw[i]; at = (u32)i; }
        const float best = wave_max(v);
        const u32 m = ballot(v == best), src = m ? (u32)__builtin_ctz(m) : 0u;
        id[k] = lane_read(lane * N + at, src);
        w[k] = u2f(lane_read(f2u(r), src));
        const u32 rel = id[k] - lane * N;
#pragma unroll
        for (int i = 0; i < N; i++) if (rel == (u32)i) sc[i] = -__builtin_inff();
        sum += w[k];
    }
    u32 bad = 0;
#pragma unroll
    for (int k = 0; k < K; k++) {
        if (id[k] >= a.E) { bad = 1; id[k] = 0; }
        if (lane == (u32)k) { L.e.id[k] = id[k]; L.e.w[k] = (w[k] / (sum + 1.e-20f)) * a.route_scale; }
    }
    return bad;
}

// ---- SwiGLU, route weight, bf16 rounding, fp8 blocks of 32; lane = column inside the block ----
DEV void store_block(const Dsv41MoeMonoArgs& a, float g, float u, float rw, u32 row, u32 ng, u32 lane) {
    const float gc = fminf(g, 10.f), uc = fmaxf(fminf(u, 10.f), -10.f);
    const float y = (gc * rcp_hw(1.f + exp2_hw(gc * u2f(0xBFB8AA3Bu)))) * uc * rw;
    u32 b = f2u(y);
    b = (b + 0x7FFFu + ((b >> 16) & 1u)) & 0xFFFF0000u;
    const float v = u2f(b);
    const u32 s = f2u(fmaxf(wave_max(fabsf(v)), u2f(0x38D1B717u)) * u2f(0x3B124925u));
    u32 code = ((s >> 23) & 0xFFu) + ((s & 0x7FFFFFu) != 0u);
    code = code < 1u ? 1u : code > 254u ? 254u : code;
    const float f = fminf(fmaxf(v * u2f((254u - code) << 23), -448.f), 448.f);
    const u32 q = fp8_pair(f, u2f(lane_xor<1>(f2u(f))));
    const u32 q4 = q | (lane_xor<2>(q) << 16);
    if ((lane & 3) == 0) st32(a.mid + (u64)row * MM_K + ng * 32 + lane, q4);
    if (lane == 0) st8(a.mids + (u64)row * 20 + ng, (u8)code);
}
DEV float tree8(const float* p, u32 stride) {
    return ((p[0] + p[stride]) + (p[2 * stride] + p[3 * stride])) + ((p[4 * stride] + p[5 * stride]) + (p[6 * stride] + p[7 * stride]));
}

// ---- shared gate/up, 32 intermediate columns, all tokens ----
DEV void shared_block(const Dsv41MoeMonoArgs& a, u32 ng, u32 tid, Lds& L) {
    const u32 wave = first(tid >> 5), l = tid & 31, lr = l & 15, lh = l >> 4;
    const u32 tok = lr < a.M ? lr : 0;
    const u8 *xp = a.x + (u64)tok * MM_H + lh * 16 + wave * 128, *sp = a.xs + (u64)tok * (MM_H / 32) + wave * 4;
    const u64 wo = (u64)(ng * 32 + lr) * MM_H + lh * 16 + wave * 128, so = (u64)ng * (MM_H / 32) + wave * 4;
    f32x8 acc[4];
    i32x16 x[5], w[5][4];
    u32 sx[5], s1[5], s3[5];
#pragma unroll
    for (int j = 0; j < 4; j++) acc[j] = f32x8{0, 0, 0, 0, 0, 0, 0, 0};
#pragma unroll
    for (int s = 0; s < 5; s++) {
        x[s] = fp8_tile(xp + 1024 * s);
        sx[s] = *(const u32*)(sp + 32 * s);
        s1[s] = *(const u32*)(a.sw1s + so + 32 * s);
        s3[s] = *(const u32*)(a.sw3s + so + 32 * s);
#pragma unroll
        for (int h = 0; h < 2; h++) {
            w[s][2 * h] = fp8_tile_nt(a.sw1 + wo + 1024 * s + (u64)h * 16 * MM_H);
            w[s][2 * h + 1] = fp8_tile_nt(a.sw3 + wo + 1024 * s + (u64)h * 16 * MM_H);
        }
        fence_sched();
    }
#pragma unroll
    for (int s = 0; s < 5; s++) {
        const int vx = scale_reg(sx[s]), v1 = scale_reg(s1[s]), v3 = scale_reg(s3[s]);
#pragma unroll
        for (int j = 0; j < 4; j++) acc[j] = mm_f8f8(w[s][j], x[s], acc[j], (j & 1) ? v3 : v1, vx);
    }
    const u32 swz = (lr & 7) << 2;
#pragma unroll
    for (int j = 0; j < 4; j++) {
        const f32x8 c = acc[j];
        float* d = L.sh[j & 1][wave][lr];
        const u32 h = 16 * (j >> 1) + 8 * lh;
        *(f32x4*)(d + ((h + 0) ^ swz)) = f32x4{c[0], c[1], c[2], c[3]};
        *(f32x4*)(d + ((h + 4) ^ swz)) = f32x4{c[4], c[5], c[6], c[7]};
    }
    wg_barrier();
    u32 n = 0;
#pragma unroll
    for (u32 r = wave; r < 16; r += 8) {
        if (r >= a.M) continue;
        const u32 c = l ^ ((r & 7) << 2);
        store_block(a, tree8(&L.sh[0][0][r][c], 512), tree8(&L.sh[1][0][r][c], 512), 1.f, 96 + r, ng, l);
        n++;
    }
    drain_stores();
    if (l == 0 && n) add32(sh_ctr(a), n);
    wg_barrier();                                      // the LDS is free for the next block
}

// ---- one token: top-k, gate/up slice, down slice ----
template <int E, int K>
DEV bool token_pass(const Dsv41MoeMonoArgs& a, u32 t, u32 j, u32 tid, Lds& L) {
    constexpr int GU = 6 * K, WIN = MM_WIN;                 // gate/up workgroups of a token; gate/up tiles in flight
    const u32 wave = first(tid >> 5), l = tid & 31, lr = l & 15, lh = l >> 4;
    const u32 cb = j * 128 + wave * 16;                // this wave's 16 output columns
    const bool gate_up = j < (u32)GU;

    // The expert input does not depend on routing and goes first.
    i32x16 x[5], sw[5];
    u32 sx[5], ssw[5];
    if (gate_up) {
        const u8 *xp = a.x + (u64)t * MM_H + wave * 128 + lh * 16, *sp = a.xs + (u64)t * (MM_H / 32) + wave * 4;
#pragma unroll
        for (int s = 0; s < 5; s++) { x[s] = fp8_tile(xp + 1024 * s); sx[s] = *(const u32*)(sp + 32 * s); }
    } else {
#pragma unroll
        for (int s = 0; s < 5; s++) { x[s] = undef16(); sx[s] = 0; }
    }
    // Step s of the shared down weights takes over the registers of expert-input step s.
    auto load_sh = [&](int s) {
        sw[s] = fp8_tile_nt(a.sw2 + (u64)(cb + lr) * MM_K + lh * 16 + 128 * s);
        ssw[s] = *(const u32*)(a.sw2s + (cb >> 5) * 20 + 4 * s);
    };
    fence_sched();

    if (wave == 0) {
        u32 bad = 1;
        if (wait_for(a, rt_ctr(a, t), E / 16)) {
            bad = choose<E / 32, K>(a, t, l, L) ? 2 : 0;
        }
        if (l == 0) L.e.bad_route = bad;
    }
    wg_barrier();
    const u32 bad = first(L.e.bad_route);
    if (bad) { if (tid == 0) raise(a, bad == 1 ? 1 : 4); return false; }
    u32 id[K];
#pragma unroll
    for (int k = 0; k < K; k++) id[k] = first(L.e.id[k]);
    if (j == 36 && wave == 0 && l < (u32)K && a.topk_ids && a.topk_w) {
        a.topk_ids[t * K + l] = (int)L.e.id[l];
        a.topk_w[t * K + l] = L.e.w[l];
    }

    // Down weights: tile (pick k, step s) of 16 output columns. They stay in registers until the down stage.
    i32x16 dw[K][5];
    u32 dsc[K][5];
    const u64 dwo = (u64)(cb >> 4) * 5120 + l * 16, dso = (u64)(cb >> 4) * 320 + lr * 4;
    auto load_dn = [&](int i) {
        const int k = i / 5, s = i % 5;
        dw[k][s] = fp4_tile_nt(a.w2 + (u64)id[k] * (MM_H * MM_K / 2) + dwo + 1024 * s);
        dsc[k][s] = ld32_nt(a.w2s + (u64)id[k] * (MM_H * MM_K / 32) + dso + 64 * s);
    };
    if (gate_up) {
        const u32 pick = j / 6, blk = j - pick * 6, eid = first(L.e.id[pick]);
        const u64 wo = (u64)eid * (MM_I * MM_H / 2) + (u64)blk * 96 * (MM_H / 2) + wave * 1024 + l * 16;
        const u64 so = (u64)eid * (MM_I * MM_H / 32) + (u64)blk * 96 * (MM_H / 32) + wave * 64 + lr * 4;
        i32x16 w[WIN];
        u32 sc[WIN];
        f32x8 acc[12];
#pragma unroll
        for (int i = 0; i < 12; i++) acc[i] = f32x8{0, 0, 0, 0, 0, 0, 0, 0};
        // tile g: step g / 12, 16-column group (g % 12) / 2, gate or up g % 2
        auto load_gu = [&](int g) {
            const int s = g / 12, c = (g % 12) / 2;
            const u8 *wp = (g & 1) ? a.w3 : a.w1, *sp = (g & 1) ? a.w3s : a.w1s;
            w[g % WIN] = fp4_tile_nt(wp + wo + 8192 * s + (u64)c * 16 * (MM_H / 2));
            sc[g % WIN] = ld32_nt(sp + so + 512 * s + c * 16 * (MM_H / 32));
        };
        constexpr int DN = 5 * K - K;          // the last tiles wait until the accumulators are free
#pragma unroll
        for (int g = 0; g < WIN; g++) load_gu(g);
        fence_sched();
        int vx = 0;
#pragma unroll
        for (int g = 0; g < 60; g++) {
            if (g % 12 == 0) vx = scale_reg(sx[g / 12]);
            acc[g % 12] = mm_f4f8(w[g % WIN], x[g / 12], acc[g % 12], scale_reg(sc[g % WIN]), vx);
            if (g + WIN < 60) load_gu(g + WIN);
            // the down tiles follow at an even rate
#pragma unroll
            for (int d = g * DN / 60; d < (g + 1) * DN / 60; d++) load_dn(d);
            if (g % 12 == 11 && g < 36) load_sh(g / 12);
            fence_sched();
        }
        if (lr == 0) {
#pragma unroll
            for (int i = 0; i < 12; i++) {
                float* d = L.e.red[i / 4][i & 1][wave] + 16 * ((i / 2) & 1) + 8 * lh;
                const f32x8 c = acc[i];
                *(f32x4*)d = f32x4{c[0], c[1], c[2], c[3]};
                *(f32x4*)(d + 4) = f32x4{c[4], c[5], c[6], c[7]};
            }
        }
        fence_sched();
#pragma unroll
        for (int d = DN; d < 5 * K; d++) load_dn(d);
        load_sh(3);
        load_sh(4);
        fence_sched();
        const float rw = u2f(first(f2u(L.e.w[pick])));
        wg_barrier();
        if (wave < 3) {
            store_block(a, tree8(&L.e.red[wave][0][0][l], 32), tree8(&L.e.red[wave][1][0][l], 32), rw, t * 6 + pick, blk * 3 + wave, l);
            drain_stores();
            if (l == 0) add32(gu_ctr(a, t), 1);
        }
    } else {
#pragma unroll
        for (int d = 0; d < 5 * K; d++) { load_dn(d); fence_sched(); }
#pragma unroll
        for (int s = 0; s < 5; s++) load_sh(s);
        if (tid == 0) add32(gu_ctr(a, t), 1);          // also says: this workgroup has read the router row
    }

    // Down stage: wait for this token's rows and the shared rows only.
    constexpr u32 GU_DONE = 3 * GU + (40 - GU);
    u32 seen = 0, sseen = 0;
    if (wave == 7) {
        const bool ok = wait_for(a, gu_ctr(a, t), GU_DONE) && wait_for(a, sh_ctr(a), 18 * a.M);
        if (l == 0) {
            L.e.bad_rows = !ok;
            if (ok) {
                seen = add32_rtn(gu_seen(a, t), 1);
                sseen = add32_rtn(sh_seen(a), 1);
            }
        }
    }
    wg_barrier();
    if (first(L.e.bad_rows)) { if (tid == 0) raise(a, 1); return false; }
    if (wave <= (u32)K) {                              // wave k brings pick k, wave K the shared row
        const u32 row = wave == (u32)K ? 96 + t : t * 6 + wave;
        const u8* p = a.mid + (u64)row * MM_K + l * 4;
        // 576 live bytes = 144 words
        // all requests go out before the first wait
        u32 v[5];
#pragma unroll
        for (u32 b = 0; b < 5; b++) v[b] = ld32(p + 128 * b);
        const u32 sv = ld32(a.mids + (u64)row * 20 + (l < 4 ? l : 4) * 4);
        fence_sched();
#pragma unroll
        for (u32 b = 0; b < 4; b++) L.e.mid[wave][32 * b + l] = v[b];
        if (l < 16) L.e.mid[wave][128 + l] = v[4];
        if (l < 5) L.e.mids[wave][l] = l < 4 ? sv : ((sv & 0xFFFFu) | 0x7F7F0000u);
    }
    wg_barrier();
    float sum = 0.f;
    auto down = [&](int e, auto mm) {
        i32x16 m[5];
        u32 ms[5];
#pragma unroll
        for (int s = 0; s < 5; s++) ms[s] = L.e.mids[e][s];
#pragma unroll
        for (int s = 0; s < 5; s++) m[s] = undef16();
        if (lr == 0) {                                 // one live row
#pragma unroll
            for (int s = 0; s < 5; s++) {
                const u32* p = L.e.mid[e] + 32 * s + 4 * lh;
                const i32x4 z = {0, 0, 0, 0};
                m[s] = cat4(*(const i32x4*)p, s < 4 ? *(const i32x4*)(p + 16) : z, *(const i32x4*)(p + 8), s < 4 ? *(const i32x4*)(p + 24) : z);
            }
        }
        fence_sched();
        f32x8 c = {0, 0, 0, 0, 0, 0, 0, 0};
#pragma unroll
        for (int s = 0; s < 5; s++) c = mm(s, m[s], c, scale_reg(ms[s]));
        return c[0];                                   // lanes 0..15: row 0, column lr
    };
#pragma unroll
    for (int k = 0; k < K; k++) {
        const float p = down(k, [&](int s, i32x16 m, f32x8 c, int sm) { return mm_f8f4(m, dw[k][s], c, sm, scale_reg(dsc[k][s])); });
        sum = k ? sum + p : p;
    }
    sum += down(K, [&](int s, i32x16 m, f32x8 c, int sm) { return mm_f8f8(m, sw[s], c, sm, scale_reg(ssw[s])); });

    if (a.out_mode == MM_OUT_F32) {
        if (l < 16) st32(a.out + (u64)t * MM_H + cb + l, f2u(sum));
    } else {
        if (a.add2 && l < 16) {
            float* q = a.add2 + (u64)t * MM_H + cb + l;
            sum += u2f(ld32(q));
            if (a.flags & MM_FLAG_ZERO_ADD2) st32(q, 0);
        }
        u32 h = f2u(sum);
        h = (h + 0x7FFFu + ((h >> 16) & 1u)) >> 16;
        if (h == 0x8000u) h = 0;
        const u32 word = h | (lane_xor<1>(h) << 16);
#pragma unroll
        for (u32 d = 0; d < 4; d++)
            if (d < a.n_dst && l < 16 && (l & 1) == 0) st32_sys((u8*)a.dst[d] + ((u64)t * dst_ld(a) + cb + l) * 2, word);
    }
    // Re-arm. A line is cleared once its last reader has seen it.
    if (tid == 0 && j == 0) st32(rt_ctr(a, t), 0);
    if (wave == 7 && l == 0) {
        if (seen == 39) { st32(gu_ctr(a, t), 0); st32(gu_seen(a, t), 0); }
        if (sseen == 40 * a.M - 1) { st32(sh_ctr(a), 0); st32(sh_seen(a), 0); }
    }
    return true;
}

// Zero words for rows t, t + step, ... of output columns [128 j, 128 j + 128).
DEV void push_zeros(const Dsv41MoeMonoArgs& a, u32 t, u32 step, u32 j, u32 tid) {
    if (a.out_mode != MM_OUT_PUSH) return;
#pragma nounroll
    for (; t < a.M; t += step)
#pragma nounroll
        for (u32 d = 0; d < a.n_dst && d < 4; d++)
            if (tid < 64) st32_sys((u8*)a.dst[d] + ((u64)t * dst_ld(a) + j * 128 + tid * 2) * 2, 0);
}

template <int E, int K>
DEV void run(const Dsv41MoeMonoArgs& a, u32 wg, u32 tid, Lds& L) {
    if (wg < 16) {
        for (u32 ng = wg; ng < 18; ng += 16) shared_block(a, ng, tid, L);
        return;
    }
    u32 t, j;
    if (wg < 40) {
        const u32 r = wg - 16;
        if (r < (u32)E / 16) {
            router_tile(a, r * 16, tid, L);
            wg_barrier();
        }
        t = r % 6;
        j = 36 + r / 6;
    } else {
        t = (wg - 40) / 36;
        j = (wg - 40) % 36;
    }
#pragma nounroll
    for (; t < a.M; t += 6) if (!token_pass<E, K>(a, t, j, tid, L)) break;
    // After an error the receivers still get a word for every column, so nobody downstream waits forever.
    push_zeros(a, t, 6, j, tid);
}

#ifdef MM_CPU
static void mm_entry(const Dsv41MoeMonoArgs& a, u32 wg, u32 tid, Lds& L)
#else
extern "C" __global__ __launch_bounds__(256, 1) void MM_NAME(Dsv41MoeMonoArgs a)
#endif
{
#ifndef MM_CPU
    __shared__ Lds L;
    const u32 wg = blockIdx.x, tid = threadIdx.x;
#endif
    if (wg >= MM_WGS) return;
    const bool m_ok = a.M >= 1 && a.M <= 16;
#if !defined(MM_SHAPE) || MM_SHAPE == 384
    if (m_ok && a.E == 384 && a.top_k == 6) { run<384, 6>(a, wg, tid, L); return; }
#endif
#if !defined(MM_SHAPE) || MM_SHAPE == 128
    if (m_ok && a.E == 128 && a.top_k == 3) { run<128, 3>(a, wg, tid, L); return; }
#endif
    // Unsupported shape: the receivers still get a word for each column of the M rows they were promised.
    if (tid == 0) raise(a, 2);
    if (wg < 40) push_zeros(a, 0, 1, wg, tid);
}
