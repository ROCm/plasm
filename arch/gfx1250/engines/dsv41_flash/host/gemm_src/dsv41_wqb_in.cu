// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 WQ_B with its input preparation, one launch for gfx1250 (Plasm, own source). M <= 16.
//
// Replaces dual_qkv_prep -> WQ_B (EPI_QROPE). Input: the f32 WQKV_A output [M, 1792].
//   Q = B (rms(x)^-1 x * w) = rms(x)^-1 B (x * w). The row factor is a scalar, so it is applied after the multiply. The
//   multiply then needs no row sum first: each wave prepares its own operand and one barrier serves the K reduction and
//   the row sum. Q differs from the pair in rounding only. KV rows and qr_x are bit-exact with dual_qkv_prep.
// Grid: N / 32 workgroups of 352 threads. Workgroup b owns output columns 32 b .. + 31.
//   waves 0..9 : one K = 128 step each.
//   wave 10    : in workgroups b < M the kv row of token b, in workgroups M <= b < 2 M the stored q input of token b - M
//                (qr_x != NULL), else idle. It signals the barrier first, so no wave waits for it.
// One barrier on every path. No workgroup waits for another one. Rejected arguments: *status = WI_BAD_ARGS, no barrier.
#include <hip/hip_runtime.h>
#include "dsv41_wqb_in_math.h"

typedef int      i32x16 __attribute__((ext_vector_type(16)));
typedef int      i32x4  __attribute__((ext_vector_type(4)));
typedef float    f32x8  __attribute__((ext_vector_type(8)));
typedef float    f32x4  __attribute__((ext_vector_type(4)));
typedef float    f32x2  __attribute__((ext_vector_type(2)));
#define GLOBAL __attribute__((address_space(1)))

template <int Mask> WI_DEV uint32_t xor_u32(uint32_t u) {
    if constexpr (Mask < 16) return (uint32_t)__builtin_amdgcn_mov_dpp((int)u, 0x160 + Mask, 15, 15, false);
    else                     return (uint32_t)__builtin_amdgcn_permlane_xor((int)u, 16, 32);
}
template <int Mask> WI_DEV float xor_f32(float v) { return epi_float(xor_u32<Mask>(epi_bits(v))); }
template <int Mask> WI_DEV float xadd(float v) { return v + xor_f32<Mask>(v); }
template <int Mask> WI_DEV float xmax(float v) { return fmaxf(v, xor_f32<Mask>(v)); }

// LDS only: a full fence would wait for global loads that are meant to stay in flight.
WI_DEV void lds_release() { __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup", "local"); }
WI_DEV void lds_acquire() { __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup", "local"); }

// No clamp to +-448: the scale is the ceiling of max / 448, so finite values never exceed it.
WI_DEV uint32_t pack4(const f32x4& v, float inv) {
    const uint32_t lo = __builtin_amdgcn_cvt_pk_fp8_f32(v[0] * inv, v[1] * inv, 0u, false);
    return __builtin_amdgcn_cvt_pk_fp8_f32(v[2] * inv, v[3] * inv, lo, true);
}
WI_DEV i32x16 join4(i32x4 a, i32x4 b, i32x4 c, i32x4 d) {
    return i32x16{a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3], c[0], c[1], c[2], c[3], d[0], d[1], d[2], d[3]};
}
WI_DEV i32x16 load_w(const GLOBAL uint8_t* p) {
    const GLOBAL i32x4* q = (const GLOBAL i32x4*)p;
    const i32x4 a = __builtin_nontemporal_load(q), b = __builtin_nontemporal_load(q + 32);
    const i32x4 c = __builtin_nontemporal_load(q + 64), d = __builtin_nontemporal_load(q + 96);
    return join4(a, b, c, d);
}
WI_DEV f32x8 wmma(i32x16 w, i32x16 x, int sw, int sx) {
    const f32x8 z = {0, 0, 0, 0, 0, 0, 0, 0};
    return __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(0, w, 0, x, (short)0, z, 0, 0, sw, 0, 0, sx, false, false);
}

struct alignas(16) Lds {
    float red[WI_STEPS][16][32];            // K partials of the output tile
    float sm[16][WI_STEPS];                 // per row: square sum of each step
};

// One finished output row: bf16, RoPE on blocks 14 and 15 of each head, MXFP8
WI_DEV void store_q_row(const dsv41_wqb_in_kargs& a, float val, f32x2 cs, int n0, int m, int lane) {
    EPI_NO_CONTRACT
    float v = wi_bfr(val);
    if (((n0 & 511) >> 5) >= 14) {
        const float peer = xor_f32<1>(v);
        v = wi_bfr((lane & 1) ? peer * cs[1] + v * cs[0] : v * cs[0] - peer * cs[1]);
    }
    const uint32_t code = wi_code(xmax<16>(xmax<8>(xmax<4>(xmax<2>(xmax<1>(fabsf(v)))))), WI_FLOOR_OUT);
    const float    f0   = v * wi_inv_scale(code), f1 = xor_f32<1>(f0);
    const uint32_t q16  = (uint32_t)__builtin_amdgcn_cvt_pk_fp8_f32(f0, f1, 0u, false) & 0xffffu;
    const uint32_t q32  = q16 | (xor_u32<2>(q16) << 16);
    if ((lane & 3) == 0) *(GLOBAL uint32_t*)(a.q + (long long)m * a.N + n0 + lane) = q32;
    if (lane == 0) *(GLOBAL uint8_t*)(a.qs + (long long)m * (a.N >> 5) + (n0 >> 5)) = (uint8_t)code;
}

WI_DEV void q_wave(const dsv41_wqb_in_kargs& a, Lds& sm, int step, int lane) {
    EPI_NO_CONTRACT
    const int r = lane & 15, h = lane >> 4, M = (int)a.M, n0 = (int)blockIdx.x << 5;
    const int rc = r < M ? r : M - 1, own = step < M ? step : M - 1;         // own: first output row this wave finishes

    // 1. All addresses, then all requests. The address registers stay live until the multiply: reusing one would wait for the
    // address translation of everything in flight. For the same reason no lane is switched off before the multiply.
    const GLOBAL float*    in = (const GLOBAL float*)a.in + rc * WI_LD + wi_col(step, 0, h);
    const GLOBAL uint16_t* nw = (const GLOBAL uint16_t*)a.q_norm + wi_col(step, 0, h);
    const GLOBAL int*      wsp = (const GLOBAL int*)(a.ws + (n0 >> 5) * (WI_K >> 5)) + step;
    const GLOBAL uint8_t*  w = (const GLOBAL uint8_t*)a.wp + ((long long)(n0 >> 4) * WI_STEPS + step) * 2048 + lane * 16;
    const GLOBAL uint32_t* pp = (const GLOBAL uint32_t*)a.pos + own;
    const GLOBAL f32x2*    rp = (const GLOBAL f32x2*)a.rot + ((n0 >> 5) & 1) * 16 + (lane >> 1);     // of position 0
    asm volatile("" : "+v"(in), "+v"(nw), "+v"(wsp), "+v"(w), "+v"(pp), "+v"(rp));
    uint32_t pos = *pp;
    f32x4 x[4][4];
    i32x4 nq[4][2];
#pragma unroll
    for (int j = 0; j < 4; ++j) {
#pragma unroll
        for (int i = 0; i < 4; ++i) x[j][i] = *(const GLOBAL f32x4*)(in + 32 * j + 4 * i);
        nq[j][0] = *(const GLOBAL i32x4*)(nw + 32 * j);
        nq[j][1] = *(const GLOBAL i32x4*)(nw + 32 * j + 8);
    }
    asm volatile("" ::: "memory");
    const int    sw = *wsp;
    const i32x16 wa = load_w(w), wb = load_w(w + WI_STEPS * 2048);
    asm volatile("" : "+v"(pos) :: "memory");                                // its first use: after all requests
    const GLOBAL f32x2* rr = rp + (long long)pos * 32;
    asm volatile("" : "+v"(rr));
    const f32x2 cs = *rr;                                                    // used by the last two blocks of a head only
    asm volatile("" ::: "memory");

    // 2. Operand of this step, and its part of the row square sum
    i32x4 xb[4];
    uint32_t sx = 0;
    float sq[4];
#pragma unroll
    for (int j = 0; j < 4; ++j) {
        // One block after the other, each after all requests: keeps the work off the registers of the next blocks
        asm volatile("" : "+v"(x[j][0]), "+v"(x[j][1]), "+v"(x[j][2]), "+v"(x[j][3]), "+v"(nq[j][0]), "+v"(nq[j][1]) :: "memory");
        f32x4 y[4];
        float amax = 0.f, s[4];
#pragma unroll
        for (int i = 0; i < 4; ++i) {
            const uint32_t p0 = (uint32_t)nq[j][i >> 1][(i & 1) * 2], p1 = (uint32_t)nq[j][i >> 1][(i & 1) * 2 + 1];
            const f32x4 v = x[j][i];
            y[i] = f32x4{v[0] * epi_float(p0 << 16), v[1] * epi_float(p0 & 0xffff0000u),
                         v[2] * epi_float(p1 << 16), v[3] * epi_float(p1 & 0xffff0000u)};
            amax = fmaxf(amax, fmaxf(fmaxf(fabsf(y[i][0]), fabsf(y[i][1])), fmaxf(fabsf(y[i][2]), fabsf(y[i][3]))));
            s[i] = wi_sq4(v[0], v[1], v[2], v[3]);
        }
        sq[j] = (s[0] + s[1]) + (s[2] + s[3]);
        const uint32_t code = wi_code(xmax<16>(amax), WI_FLOOR_RAW);
        const float inv = wi_inv_scale(code);
        xb[j] = i32x4{(int)pack4(y[0], inv), (int)pack4(y[1], inv), (int)pack4(y[2], inv), (int)pack4(y[3], inv)};
        sx |= code << (8 * j);
        asm volatile("" : "+v"(xb[j]), "+v"(sx), "+v"(sq[j]));
    }
    sm.sm[r][step] = xadd<16>((sq[0] + sq[1]) + (sq[2] + sq[3]));            // both halves store the same value

    // 3. Multiply, one barrier, K reduction
    const i32x16 xo = join4(xb[0], xb[1], xb[2], xb[3]);
    const f32x8 a0 = wmma(wa, xo, sw, (int)sx), a1 = wmma(wb, xo, sw, (int)sx);
    asm volatile("" :: "v"(w), "v"(wsp), "v"(rr));
    const int swz = (r & 7) << 2;
    *reinterpret_cast<f32x4*>(&sm.red[step][r][(h * 8 + 0)  ^ swz]) = f32x4{a0[0], a0[1], a0[2], a0[3]};
    *reinterpret_cast<f32x4*>(&sm.red[step][r][(h * 8 + 4)  ^ swz]) = f32x4{a0[4], a0[5], a0[6], a0[7]};
    *reinterpret_cast<f32x4*>(&sm.red[step][r][(h * 8 + 16) ^ swz]) = f32x4{a1[0], a1[1], a1[2], a1[3]};
    *reinterpret_cast<f32x4*>(&sm.red[step][r][(h * 8 + 20) ^ swz]) = f32x4{a1[4], a1[5], a1[6], a1[7]};
    lds_release();
    __builtin_amdgcn_s_barrier();
    lds_acquire();
#pragma nounroll
    for (int row = step; row < M; row += WI_STEPS) {
        const int c = lane ^ ((row & 7) << 2);
        float v[WI_STEPS], t[WI_STEPS];
#pragma unroll
        for (int s = 0; s < WI_STEPS; ++s) { v[s] = sm.red[s][row][c]; t[s] = sm.sm[row][s]; }
        const float val = (((v[0] + v[1]) + (v[2] + v[3])) + ((v[4] + v[5]) + (v[6] + v[7]))) + (v[8] + v[9]);
        const float tot = (((t[0] + t[1]) + (t[2] + t[3])) + ((t[4] + t[5]) + (t[6] + t[7]))) + (t[8] + t[9]);
        const f32x2 c2 = row == step ? cs : *(const GLOBAL f32x2*)(rp + (long long)((const GLOBAL uint32_t*)a.pos)[row] * 32);
        store_q_row(a, val * wi_inv_rms(tot, 1.0f / 1280.0f), c2, n0, row, lane);
    }
}

// kv columns 1280..1791 of token m, 16 per lane, in the summing order of dual_qkv_prep
WI_DEV void kv_wave(const dsv41_wqb_in_kargs& a, int m, int lane) {
    EPI_NO_CONTRACT
    const GLOBAL f32x4* in = (const GLOBAL f32x4*)((const GLOBAL float*)a.in + (long long)m * WI_LD + WI_K) + lane * 4;
    const GLOBAL i32x4* nw = (const GLOBAL i32x4*)a.kv_norm + lane * 2;
    const uint32_t pos = ((const GLOBAL uint32_t*)a.pos)[m], row = ((const GLOBAL uint32_t*)a.row)[m];
    const f32x4 x[4] = {in[0], in[1], in[2], in[3]};
    const i32x4 nq[2] = {nw[0], nw[1]};
    const GLOBAL f32x4* rp = (const GLOBAL f32x4*)(a.rot + (long long)pos * 64) + (lane & 3) * 4;
    const f32x4 cs[4] = {rp[0], rp[1], rp[2], rp[3]};                        // lanes 28..31 use them: columns 448..511
    float s[4];
#pragma unroll
    for (int i = 0; i < 4; ++i) s[i] = wi_sq4(x[i][0], x[i][1], x[i][2], x[i][3]);
    const float tot = xadd<16>(xadd<8>(xadd<4>(xadd<2>(xadd<1>((s[0] + s[1]) + (s[2] + s[3]))))));
    const float inv_rms = wi_inv_rms(tot, 1.0f / 512.0f);
    f32x4 y[4];
    float amax = 0.f;
#pragma unroll
    for (int i = 0; i < 4; ++i) {
        const uint32_t p0 = (uint32_t)nq[i >> 1][(i & 1) * 2], p1 = (uint32_t)nq[i >> 1][(i & 1) * 2 + 1];
        const f32x4 u = {wi_norm(x[i][0], inv_rms, p0 << 16), wi_norm(x[i][1], inv_rms, p0 & 0xffff0000u),
                         wi_norm(x[i][2], inv_rms, p1 << 16), wi_norm(x[i][3], inv_rms, p1 & 0xffff0000u)};
        const f32x4 c = cs[i];
        const f32x4 t = {wi_bfr(u[0] * c[0] - u[1] * c[1]), wi_bfr(u[0] * c[1] + u[1] * c[0]),
                         wi_bfr(u[2] * c[2] - u[3] * c[3]), wi_bfr(u[2] * c[3] + u[3] * c[2])};
        y[i] = lane >= 28 ? t : u;
        amax = fmaxf(amax, fmaxf(fmaxf(fabsf(y[i][0]), fabsf(y[i][1])), fmaxf(fabsf(y[i][2]), fabsf(y[i][3]))));
    }
    const uint32_t code = wi_code(xmax<1>(amax), WI_FLOOR_OUT);
    const float inv = wi_inv_scale(code);
    ((GLOBAL i32x4*)(a.kv + (long long)row * WI_KV))[lane] =
        i32x4{(int)pack4(y[0], inv), (int)pack4(y[1], inv), (int)pack4(y[2], inv), (int)pack4(y[3], inv)};
    if ((lane & 1) == 0) *(GLOBAL uint8_t*)(a.kvs + (long long)row * 16 + (lane >> 1)) = (uint8_t)code;
}

// q columns 0..1279 of token m, normalized and stored: lane L holds columns 4 L .. + 3 of every step, bit-exact with
// dual_qkv_prep (sums of steps w + (w + 4) + (w + 8), then 32 lanes, then four sums)
WI_DEV void qr_wave(const dsv41_wqb_in_kargs& a, int m, int lane) {
    EPI_NO_CONTRACT
    const GLOBAL f32x4* in = (const GLOBAL f32x4*)((const GLOBAL float*)a.in + (long long)m * WI_LD) + lane;
    const GLOBAL uint32_t* nw = (const GLOBAL uint32_t*)a.q_norm + lane * 2;
    f32x4 x[WI_STEPS];
    uint32_t p[WI_STEPS][2];
#pragma unroll
    for (int g = 0; g < WI_STEPS; ++g) { x[g] = in[g * 32]; p[g][0] = nw[g * 64]; p[g][1] = nw[g * 64 + 1]; }
    float t[4];
#pragma unroll
    for (int w = 0; w < 4; ++w) {
        float s = wi_sq4(x[w][0], x[w][1], x[w][2], x[w][3]) + wi_sq4(x[w + 4][0], x[w + 4][1], x[w + 4][2], x[w + 4][3]);
        if (w < 2) s += wi_sq4(x[w + 8][0], x[w + 8][1], x[w + 8][2], x[w + 8][3]);
        t[w] = xadd<16>(xadd<8>(xadd<4>(xadd<2>(xadd<1>(s)))));
    }
    const float inv_rms = wi_inv_rms((t[0] + t[1]) + (t[2] + t[3]), 1.0f / 1280.0f);
    GLOBAL uint32_t* dx = (GLOBAL uint32_t*)(a.qr_x + (long long)m * WI_K) + lane;
    GLOBAL uint8_t*  ds = (GLOBAL uint8_t*)a.qr_xs + (long long)m * (WI_K >> 5) + (lane >> 3);
    uint32_t code[WI_STEPS];
#pragma unroll
    for (int g = 0; g < WI_STEPS; ++g) {
        const f32x4 y = {wi_norm(x[g][0], inv_rms, p[g][0] << 16), wi_norm(x[g][1], inv_rms, p[g][0] & 0xffff0000u),
                         wi_norm(x[g][2], inv_rms, p[g][1] << 16), wi_norm(x[g][3], inv_rms, p[g][1] & 0xffff0000u)};
        const float am = fmaxf(fmaxf(fabsf(y[0]), fabsf(y[1])), fmaxf(fabsf(y[2]), fabsf(y[3])));
        code[g] = wi_code(xmax<4>(xmax<2>(xmax<1>(am))), WI_FLOOR_OUT);
        dx[g * 32] = pack4(y, wi_inv_scale(code[g]));
    }
    if ((lane & 7) == 0) {
#pragma unroll
        for (int g = 0; g < WI_STEPS; ++g) ds[g * 4] = (uint8_t)code[g];
    }
}

extern "C" __global__ __attribute__((amdgpu_flat_work_group_size(352, 352), amdgpu_waves_per_eu(6, 6)))
void dsv41_wqb_in(dsv41_wqb_in_kargs ka) {
    __shared__ Lds sm;
    // All arguments in one burst
    typedef const __attribute__((address_space(4))) i32x16* Kp;
    const Kp kp = (Kp)__builtin_amdgcn_kernarg_segment_ptr();
    struct Raw { i32x16 lo, hi; } raw = {kp[0], kp[1]};
    asm volatile("" : "+s"(raw.lo), "+s"(raw.hi));
    dsv41_wqb_in_kargs a;
    __builtin_memcpy(&a, &raw, sizeof a);
    const int tid = threadIdx.x, lane = tid & 31, wave = __builtin_amdgcn_readfirstlane(tid >> 5), wg = (int)blockIdx.x;
    if (!wi_args_ok(a.M, a.N, a.qr_x, a.qr_xs)) {                            // dispatch-uniform, before the barrier
        if (wg == 0 && tid == 0) *(GLOBAL uint32_t*)a.status = WI_BAD_ARGS;
        return;
    }
    if (wg >= (int)(a.N >> 5)) return;
    if (wave < WI_STEPS) { q_wave(a, sm, wave, lane); return; }
    __builtin_amdgcn_s_barrier_signal(-1);
    if (wg < (int)a.M) kv_wave(a, wg, lane);
    else if (wg < 2 * (int)a.M && a.qr_x) qr_wave(a, wg - (int)a.M, lane);
    __builtin_amdgcn_s_barrier_wait(-1);
}
