// SPDX-License-Identifier: MIT
// DSv4.1 hyper-connection seam kernel (see dsv41_hc_seam.h). Written as
// phases between workgroup barriers so the same code runs on the GPU and in
// the CPU workgroup simulator (HC_CPU: each phase runs for tid 0..255 in turn,
// workgroups run one after another, so the last-workgroup path is exercised).
#include "dsv41_hc_seam.h"
#ifndef HC_SW_FP8
#define HC_SW_FP8 0
#endif

// No FMA contraction: S and xb then match the reference rounding bit for bit
// on the GPU too (the kernel is memory bound, the cost is nil).
#ifdef __clang__
#pragma clang fp contract(off)
#endif

#ifdef HC_CPU
#include <math.h>
#include <string.h>
#define DEV static inline
#define LDS_DECL
extern "C" int lamport_unfilled;
int lamport_unfilled;
#else
#include <hip/hip_runtime.h>
#define DEV static __device__ inline __attribute__((always_inline))
#endif

DEV float bf2f(uint16_t h) { uint32_t u = (uint32_t)h << 16; float f; __builtin_memcpy(&f, &u, 4); return f; }
DEV uint16_t f2bf(float f) {
    uint32_t u; __builtin_memcpy(&u, &f, 4);
    u += 0x7fffu + ((u >> 16) & 1u);
    return (uint16_t)(u >> 16);
}
DEV float bfr(float f) { return bf2f(f2bf(f)); }
// Positive denominators only (Sinkhorn sums + eps, 1 + exp): hardware reciprocal
//.
DEV float inv_pos(float x) {
#ifdef HC_CPU
    return 1.f / x;
#else
    return __builtin_amdgcn_rcpf(x);
#endif
}
DEV float sigm(float x) { return inv_pos(1.f + expf(-x)); }

// float -> e4m3fn, round to nearest even, saturating at 448 (input is already clamped)
DEV uint8_t f2e4m3(float x) {
    uint32_t u; __builtin_memcpy(&u, &x, 4);
    uint8_t sign = (uint8_t)((u >> 24) & 0x80);
    float a = fabsf(x);
    if (!(a < 464.f)) return sign | 0x7e;                 // >= 448 after rounding (NaN never reaches here)
    if (a < 0.015625f) {                                  // subnormal: step 2^-9
        float q = a * 512.f;
        float r = rintf(q);                               // RNE
        return sign | (uint8_t)r;                         // r <= 8 -> 0x08 = min normal
    }
    int e; float m = frexpf(a, &e);                       // a = m * 2^e, m in [0.5, 1)
    float q = m * 16.f;                                   // 4 bits incl. implicit -> [8, 16)
    float r = rintf(q);
    if (r >= 16.f) { r = 8.f; e += 1; }
    int be = e - 1 + 7;                                   // biased exponent
    uint8_t code = (uint8_t)((be << 3) | ((int)r - 8));
    if (code > 0x7e) code = 0x7e;
    return sign | code;
}

// ue8m0 scale: 2^ceil(log2(amax / 448)), amax floored at 1e-4 (act_quant round_scale)
DEV int ue8m0_exp(float amax) {
    float s = fmaxf(amax, 1e-4f) * (1.f / 448.f);
    uint32_t u; __builtin_memcpy(&u, &s, 4);
    int e = (int)((u >> 23) & 0xff) - 127;
    if (u & 0x7fffff) e += 1;
    return e;
}

// Lamport receive: wait until both bf16 halves are written, then re-arm.
#ifdef HC_CPU
DEV uint32_t lamport_take(uint32_t* p, uint32_t* err) {
    const uint32_t w = *p;
    if (((w & 0xffffu) == 0x8000u || (w >> 16) == 0x8000u) && err) *err = 1;
    if ((w & 0xffffu) == 0x8000u || (w >> 16) == 0x8000u) lamport_unfilled = 1;   // would spin on the GPU
    *p = HC_LAMPORT_EMPTY;
    return w;
}
#else
DEV uint32_t lamport_take(uint32_t* p, uint32_t* err) {
    uint32_t w;
    for (uint32_t n = 0;; ++n) {
        w = __hip_atomic_load(p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
        if ((w & 0xffffu) != 0x8000u && (w >> 16) != 0x8000u) break;
        if (n == (1u << 20)) {
            if (err) __hip_atomic_store(err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
    }
    __hip_atomic_store(p, HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
    return w;
}
#endif

// Lamport receive of all sources of all the workgroup's tokens for this thread's dword:
// batch the first four-source reads per thread, then poll only the words that are still empty.
// Re-arm after the poll loop. Values and sum order unchanged.
#if !defined(HC_CPU) || defined(HC_TEST_POLL)
// Template keeps load counts constant for each tail. No padded reads.
// SYS-scope inbox load through a global (address space 1) pointer: the HC_TG 2 build lost the
// address space of the pointer array and emitted flat_load; the TG 1 / 4 code is unchanged by this.
#ifdef HC_CPU
DEV uint32_t lam_ld(uint32_t* p) { return __hip_atomic_load(p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM); }
#else
DEV uint32_t lam_ld(uint32_t* p) {
    return __hip_atomic_load((__attribute__((address_space(1))) uint32_t*)p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
}
#endif
template<int Rows> DEV void first_four(uint32_t* p[HC_TG][HC_MAX_SRC], uint32_t w[HC_TG][HC_MAX_SRC]) {
    static_assert(Rows > 0 && Rows <= HC_TG, "peer load must fit this workgroup");
#pragma unroll
    for (int tt = 0; tt < Rows; ++tt)
#pragma unroll
        for (int s = 0; s < 4; ++s)
            w[tt][s] = lam_ld(p[tt][s]);
}
DEV void lamport_take_all(const Dsv41HcSeamArgs& a, int g, int d, uint32_t w[HC_TG][HC_MAX_SRC]) {
    uint32_t* p[HC_TG][HC_MAX_SRC];
    for (int tt = 0; tt < HC_TG; ++tt)
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = g * HC_TG + tt;
            p[tt][s] = s < a.n_src && t < a.M ? (uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1) : nullptr;
            w[tt][s] = HC_LAMPORT_EMPTY;
        }
    // Four-peer receive. Issue the first round without testing the empty
    // marker. Test each result before retrying only the missing words.
    if (a.n_src == 4) {
#if HC_TG == 1
        if (g < a.M) first_four<1>(p, w);
#elif HC_TG == 2
        const int live = a.M - g * HC_TG;
        if (live >= 2) first_four<2>(p, w);
        else if (live == 1) first_four<1>(p, w);
#else
        const int live = a.M - g * HC_TG;
        if (live >= 4) first_four<4>(p, w);
        else if (live == 3) first_four<3>(p, w);
        else if (live == 2) first_four<2>(p, w);
        else if (live == 1) first_four<1>(p, w);
#endif
    } else {
#pragma unroll
        for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                if (p[tt][s])
                    w[tt][s] = lam_ld(p[tt][s]);
    }
    for (uint32_t n = 0;; ++n) {
        bool pending = false;
#pragma unroll
        for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                pending |= p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u);
        if (!pending) break;
        if (n == (1u << 20)) {
            if (a.lamport_err) __hip_atomic_store(a.lamport_err, 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
            break;
        }
#pragma unroll
        for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
            for (int s = 0; s < HC_MAX_SRC; ++s)
                if (p[tt][s] && ((w[tt][s] & 0xffffu) == 0x8000u || (w[tt][s] >> 16) == 0x8000u))
                    w[tt][s] = lam_ld(p[tt][s]);
    }
#pragma unroll
    for (int tt = 0; tt < HC_TG; ++tt)
#pragma unroll
        for (int s = 0; s < HC_MAX_SRC; ++s)
            if (p[tt][s]) __hip_atomic_store(p[tt][s], HC_LAMPORT_EMPTY, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);
}
#else
DEV void lamport_take_all(const Dsv41HcSeamArgs& a, int g, int d, uint32_t w[HC_TG][HC_MAX_SRC]) {
    for (int tt = 0; tt < HC_TG; ++tt)
        for (int s = 0; s < HC_MAX_SRC; ++s) {
            const int t = g * HC_TG + tt;
            w[tt][s] = HC_LAMPORT_EMPTY;
            if (s < a.n_src && t < a.M)
                w[tt][s] = lamport_take((uint32_t*)a.src[s] + (((long long)t * a.src_ld + d) >> 1), a.lamport_err);
        }
}
#endif

struct ThreadState {
    float s[HC_TG][HC_MULT][2];   // bf16-rounded S of the thread's 2 columns
};   // the partials go straight to sh.red

struct Shared {
    float red[HC_THREADS][HC_RED + 1];
    float rms[HC_TG];
    uint32_t last;
};

// Phase 1: S, xB, partial mixes and sums of squares for the thread's columns.
// One batch of 4 fn rows (mixes m0..m0+3) for the thread's 2 columns of each stream: 32 loads.
DEV void fn_load(const Dsv41HcSeamArgs& a, int m0, int d, float (&f)[4][HC_MULT][2]) {
#pragma unroll
    for (int mm = 0; mm < 4; ++mm)
#pragma unroll
        for (int k = 0; k < HC_MULT; ++k) {
            const float* q = a.fn + (long long)(m0 + mm) * HC_FLAT + k * HC_DIM + d;
            f[mm][k][0] = q[0];
            f[mm][k][1] = q[1];
        }
}

DEV void phase1(const Dsv41HcSeamArgs& a, int g, int ch, int tid, ThreadState& T, Shared& sh) {
    const int d = ch * HC_CHUNK + 2 * tid;
    // fn batch 0 first: fn depends on nothing, and the compiler cannot move these loads
    // above the S / xb stores below (no alias information), so they are issued here in program order
    float fb[2][4][HC_MULT][2];
    if (a.fn) fn_load(a, 0, d, fb[0]);
    uint32_t lw[HC_TG][HC_MAX_SRC];
    if ((a.src_kind & HC_SRC_LAMPORT) && !(a.src_kind & HC_SRC_IDENTITY)) lamport_take_all(a, g, d, lw);
    for (int tt = 0; tt < HC_TG; ++tt) {
        const int t = g * HC_TG + tt;
        if (t >= a.M) {
            for (int k = 0; k < HC_MULT; ++k) T.s[tt][k][0] = T.s[tt][k][1] = 0.f;
            sh.red[tid][tt * 26 + 24] = 0.f;
            sh.red[tid][tt * 26 + 25] = 0.f;
            continue;
        }
        const float* c = a.coef_in + (long long)t * HC_MIX;
        const bool ident = (a.src_kind & HC_SRC_IDENTITY) != 0;
        float o[2] = {0.f, 0.f};
        if (ident) {
            // S = R: no sources, no hc_post (Engram HC_MIX)
        } else if (a.src_kind & HC_SRC_LAMPORT) {
            float v0 = 0.f, v1 = 0.f;
            for (int s = 0; s < a.n_src; ++s) {
                const uint32_t w = lw[tt][s];
                v0 += bf2f((uint16_t)(w & 0xffffu));
                v1 += bf2f((uint16_t)(w >> 16));
            }
            o[0] = bfr(v0);
            o[1] = bfr(v1);
        } else {
            for (int dd = 0; dd < 2; ++dd) {
                float v = 0.f;
                for (int s = 0; s < a.n_src; ++s) v += a.src[s][(long long)t * a.src_ld + d + dd];
                o[dd] = bfr(v);
            }
        }
        float r[HC_MULT][2];
        for (int j = 0; j < HC_MULT; ++j)
            for (int dd = 0; dd < 2; ++dd) r[j][dd] = bf2f(a.R[((long long)t * HC_MULT + j) * HC_DIM + d + dd]);
        float ssq = 0.f;
        for (int k = 0; k < HC_MULT; ++k)
            for (int dd = 0; dd < 2; ++dd) {
                float sv;
                if (ident) {
                    sv = r[k][dd];
                } else {
                    float mix = c[8 + 0 * 4 + k] * r[0][dd];
                    mix += c[8 + 1 * 4 + k] * r[1][dd];
                    mix += c[8 + 2 * 4 + k] * r[2][dd];
                    mix += c[8 + 3 * 4 + k] * r[3][dd];
                    sv = bfr(c[4 + k] * o[dd] + mix);
                }
                T.s[tt][k][dd] = sv;
                if (a.S) a.S[((long long)t * HC_MULT + k) * HC_DIM + d + dd] = f2bf(sv);
                ssq += sv * sv;
            }
        float xsq = 0.f;
        if (a.norm_w) for (int dd = 0; dd < 2; ++dd) {
            float x = c[0] * T.s[tt][0][dd];
            x += c[1] * T.s[tt][1][dd];
            x += c[2] * T.s[tt][2][dd];
            x += c[3] * T.s[tt][3][dd];
            const uint16_t xb = f2bf(x);
            a.xb[(long long)t * HC_DIM + d + dd] = xb;
            xsq += bf2f(xb) * bf2f(xb);
        }
        sh.red[tid][tt * 26 + 24] = ssq;
        sh.red[tid][tt * 26 + 25] = xsq;
    }
    if (a.fn) {
        // 4 mixes per batch, software pipelined: batch b + 1 is in flight while batch b is
        // used (v4: 6 batches, each one memory round trip after the previous one's use)
#pragma unroll
        for (int m0 = 0; m0 < HC_MIX; m0 += 4) {
            float (&f)[4][HC_MULT][2] = fb[(m0 / 4) & 1];
            if (m0 + 4 < HC_MIX) fn_load(a, m0 + 4, d, fb[((m0 / 4) + 1) & 1]);
#pragma unroll
            for (int mm = 0; mm < 4; ++mm)
                for (int tt = 0; tt < HC_TG; ++tt) {
                    float p = 0.f;
                    for (int k = 0; k < HC_MULT; ++k)
                        for (int dd = 0; dd < 2; ++dd) p += T.s[tt][k][dd] * f[mm][k][dd];
                    sh.red[tid][tt * 26 + m0 + mm] = p;
                }
        }
    }
    if (!a.fn)
        for (int tt = 0; tt < HC_TG; ++tt)
            for (int m = 0; m < HC_MIX; ++m) sh.red[tid][tt * 26 + m] = 0.f;
}

// Phase 2: column sums over the 256 threads (fixed order) -> part[t][ch][26].
DEV void phase2(const Dsv41HcSeamArgs& a, int g, int ch, int tid, Shared& sh) {
    if (tid >= HC_RED) return;
    const int tt = tid / 26, i = tid % 26, t = g * HC_TG + tt;
    float s0 = 0.f, s1 = 0.f, s2 = 0.f, s3 = 0.f;
    for (int r = 0; r < HC_THREADS; r += 4) {
        s0 += sh.red[r + 0][tid]; s1 += sh.red[r + 1][tid];
        s2 += sh.red[r + 2][tid]; s3 += sh.red[r + 3][tid];
    }
    if (t < a.M) a.part[((long long)t * HC_NCH + ch) * 26 + i] = (s0 + s1) + (s2 + s3);
}

// Phase 3 (last workgroup of the group): mixes, Sinkhorn, coef_out; rms of xB.
DEV void phase3(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    if (tid >= HC_TG) return;
    const int t = g * HC_TG + tid;
    if (t >= a.M) { sh.rms[tid] = 0.f; return; }
    const float* p = a.part + (long long)t * HC_NCH * 26;
    float mixes[HC_MIX], ssq = 0.f, xsq = 0.f;
    for (int m = 0; m < HC_MIX; ++m) mixes[m] = 0.f;
    for (int c = 0; c < HC_NCH; ++c) {
        for (int m = 0; m < HC_MIX; ++m) mixes[m] += p[c * 26 + m];
        ssq += p[c * 26 + 24];
        xsq += p[c * 26 + 25];
    }
    sh.rms[tid] = 1.f / sqrtf(xsq * (1.f / HC_DIM) + a.norm_eps);
    if (!a.fn) return;
    const float rs = 1.f / sqrtf(ssq * (1.f / HC_FLAT) + a.norm_eps);
    for (int m = 0; m < HC_MIX; ++m) mixes[m] *= rs;
    float* out = a.coef_out + (long long)t * HC_MIX;
    const float eps = a.hc_eps;
    for (int j = 0; j < 4; ++j) out[j] = sigm(mixes[j] * a.scale[0] + a.base[j]) + eps;
    for (int j = 0; j < 4; ++j) out[4 + j] = 2.f * sigm(mixes[4 + j] * a.scale[1] + a.base[4 + j]);
    float cm[4][4];
    for (int j = 0; j < 4; ++j)
        for (int k = 0; k < 4; ++k) cm[j][k] = mixes[8 + 4 * j + k] * a.scale[2] + a.base[8 + 4 * j + k];
    for (int j = 0; j < 4; ++j) {                         // row softmax + eps
        float mx = fmaxf(fmaxf(cm[j][0], cm[j][1]), fmaxf(cm[j][2], cm[j][3])), sum = 0.f;
        for (int k = 0; k < 4; ++k) { cm[j][k] = expf(cm[j][k] - mx); sum += cm[j][k]; }
        for (int k = 0; k < 4; ++k) cm[j][k] = cm[j][k] * inv_pos(sum) + eps;
    }
    for (int it = 0; it < a.sinkhorn_iters; ++it) {
        if (it > 0)
            for (int j = 0; j < 4; ++j) {                 // row normalize
                const float rsum = cm[j][0] + cm[j][1] + cm[j][2] + cm[j][3];
                for (int k = 0; k < 4; ++k) cm[j][k] = cm[j][k] * inv_pos(rsum + eps);
            }
        for (int k = 0; k < 4; ++k) {                     // column normalize
            const float csum = cm[0][k] + cm[1][k] + cm[2][k] + cm[3][k];
            for (int j = 0; j < 4; ++j) cm[j][k] = cm[j][k] * inv_pos(csum + eps);
        }
    }
    for (int j = 0; j < 4; ++j)
        for (int k = 0; k < 4; ++k) out[8 + 4 * j + k] = cm[j][k];
}

// Max over the 16 lanes of a half wave (DPP row_xmask 1, 2, 4, 8; the CPU runs 32 lanes cooperatively).
#ifdef HC_CPU
#include "dsv41_router_wave_cpu.h"
DEV float max16(float v, int lane) {
    for (int m = 1; m < 16; m <<= 1) {
        uint32_t u; __builtin_memcpy(&u, &v, 4);
        u = wave::exchange(1, u, (uint32_t)(lane ^ m));
        float o; __builtin_memcpy(&o, &u, 4);
        v = fmaxf(v, o);
    }
    return v;
}
#else
template <int M> DEV float xmask(float v) {
    return __builtin_bit_cast(float, __builtin_amdgcn_mov_dpp(__builtin_bit_cast(int, v), 0x160 + M, 15, 15, false));
}
DEV float max16(float v, int) {
    v = fmaxf(v, xmask<1>(v)); v = fmaxf(v, xmask<2>(v));
    v = fmaxf(v, xmask<4>(v)); v = fmaxf(v, xmask<8>(v));
    return v;
}
#endif

// Phase 4 (last workgroup): RMSNorm + MXFP8 quant. A 32-column group is one half wave: lane j of
// the half owns columns 2j, 2j+1 (4-byte loads and stores, coalesced), the group amax is a 16-lane
// max. Each thread first issues all its 40 xb / norm_w loads (one memory round trip; GPU 10:44: the
// pass-by-pass version spent 26 us waiting on 40 dependent L2 loads), then computes. The GPU encodes
// e4m3 with v_cvt_pk_fp8_f32 (RNE; the input is clamped to +-448, so no saturation case), the CPU
// model with f2e4m3 (HC_SW_FP8=1 selects it on the GPU too).
#define HC_P4_PASSES (HC_TG * (HC_DIM / 32) / (HC_THREADS / 16))   // 40 groups per half wave
static_assert(HC_TG * (HC_DIM / 32) % (HC_THREADS / 16) == 0, "phase 4 passes");
#define HC_P4_NW ((HC_DIM / 32) / (HC_THREADS / 16))                // 10 passes per token
static_assert((HC_DIM / 32) % (HC_THREADS / 16) == 0, "a token's groups split evenly over the half waves");
DEV void phase4(const Dsv41HcSeamArgs& a, int g, int tid, Shared& sh) {
    if (!a.norm_w) return;                                // post only (Engram HC_POST)
    const int lane = tid & 31, j = lane & 15, h = tid >> 4;
    // pass p and p + HC_P4_NW cover the same columns of the next token: HC_P4_NW norm_w words per thread
    //
    uint32_t xw[HC_P4_PASSES], nw[HC_P4_NW];
#pragma unroll
    for (int p = 0; p < HC_P4_PASSES; ++p) {
        const int it0 = h + p * (HC_THREADS / 16);
        const int tt = it0 / (HC_DIM / 32), grp = it0 % (HC_DIM / 32), t = g * HC_TG + tt;
        const int d = grp * 32 + 2 * j;
        xw[p] = t < a.M ? *(const uint32_t*)(a.xb + (long long)t * HC_DIM + d) : 0u;
        if (p < HC_P4_NW) nw[p] = *(const uint32_t*)(a.norm_w + d);
    }
#pragma unroll
    for (int p = 0; p < HC_P4_PASSES; ++p) {
        const int it0 = h + p * (HC_THREADS / 16);
        const int tt = it0 / (HC_DIM / 32), grp = it0 % (HC_DIM / 32), t = g * HC_TG + tt;
        const bool live = t < a.M;                        // the half wave's max still runs (all lanes active)
        const int d = grp * 32 + 2 * j;
        const float rms = sh.rms[tt];
        float y[2], amax = 0.f;
        for (int i = 0; i < 2; ++i) {
            const float x = bf2f((uint16_t)(xw[p] >> (16 * i)));
            y[i] = bfr(bf2f((uint16_t)(nw[p % HC_P4_NW] >> (16 * i))) * (x * rms));
            amax = fmaxf(amax, fabsf(y[i]));
        }
        if (live && a.xn) *(uint32_t*)(a.xn + (long long)t * HC_DIM + d) = (uint32_t)f2bf(y[0]) | ((uint32_t)f2bf(y[1]) << 16);
        amax = max16(live ? amax : 0.f, lane);
        if (!live) continue;
        const int e = ue8m0_exp(amax);          // amax >= 1e-4 floor: e in [-22, 128]
        // 2^-e from its exponent bits, equal to ldexpf(1, -e) for -e in [-126, 127]
        const float inv = __builtin_bit_cast(float, (uint32_t)(127 - e) << 23);
        const float q0 = fminf(fmaxf(y[0] * inv, -448.f), 448.f), q1 = fminf(fmaxf(y[1] * inv, -448.f), 448.f);
#if defined(HC_CPU) || HC_SW_FP8
        const uint16_t qq = (uint16_t)(f2e4m3(q0) | ((uint16_t)f2e4m3(q1) << 8));
#else
        const uint16_t qq = (uint16_t)__builtin_amdgcn_cvt_pk_fp8_f32(q0, q1, 0, false);
#endif
        *(uint16_t*)(a.xq + (long long)t * HC_DIM + d) = qq;
        if (j == 0) a.xs[(long long)t * (HC_DIM / 32) + grp] = (uint8_t)(e + 127);
    }
}

#ifdef HC_CPU
// CPU workgroup simulator: workgroups in grid order, phases for tid 0..255.
static Shared g_sh;
static ThreadState g_ts[HC_THREADS];
static const Dsv41HcSeamArgs* g_wa;
static int g_wg, g_wbase;
static void run_phase4(int lane) { phase4(*g_wa, g_wg, g_wbase + lane, g_sh); }
// reductions run by the last call (exactly one per token group is correct)
extern "C" int dsv41_hc_seam_cpu_reductions;
int dsv41_hc_seam_cpu_reductions;
extern "C" void dsv41_hc_seam_cpu(const Dsv41HcSeamArgs* ap, int wg_order_seed) {
    dsv41_hc_seam_cpu_reductions = 0;
    const Dsv41HcSeamArgs& a = *ap;
    const int groups = (a.M + HC_TG - 1) / HC_TG, n = groups * HC_NCH;
    for (int i = 0; i < n; ++i) {
        // a fixed permutation of workgroup order: the last arriver differs per seed
        // stride n-1 is coprime with n: a true permutation for every grid
        const int b = (int)(((long long)i * (n - 1) + wg_order_seed) % n);
        const int g = b / HC_NCH, ch = b % HC_NCH;
        for (int tid = 0; tid < HC_THREADS; ++tid) phase1(a, g, ch, tid, g_ts[tid], g_sh);
        for (int tid = 0; tid < HC_THREADS; ++tid) phase2(a, g, ch, tid, g_sh);
        const uint32_t old = a.counters[g]++;
        if (old != HC_NCH - 1) continue;
        ++dsv41_hc_seam_cpu_reductions;
        for (int tid = 0; tid < HC_THREADS; ++tid) phase3(a, g, tid, g_sh);
        g_wa = &a; g_wg = g;
        for (g_wbase = 0; g_wbase < HC_THREADS; g_wbase += 32) wave::execute(run_phase4);
        a.counters[g] = 0;
    }
}
#else
extern "C" __global__ __launch_bounds__(HC_THREADS) void dsv41_hc_seam(Dsv41HcSeamArgs a) {
    __shared__ Shared sh;
    ThreadState T;
    const int tid = threadIdx.x;
    const int g = blockIdx.x / HC_NCH, ch = blockIdx.x % HC_NCH;
    // HC_TIME_VARIANT (timing-only builds for the GPU breakdown, wrong results): 1 return at entry,
    // 2 after phase 1, 3 after phase 2, 4 workgroup-scope instead of agent-scope fences, 5 after phase 3
#ifndef HC_TIME_VARIANT
#define HC_TIME_VARIANT 0
#endif
#if HC_TIME_VARIANT == 4
#define HC_DEV_SCOPE "workgroup"
#else
#define HC_DEV_SCOPE "agent"
#endif
    if (HC_TIME_VARIANT == 1) return;
    phase1(a, g, ch, tid, T, sh);
    if (HC_TIME_VARIANT == 2) return;
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    phase2(a, g, ch, tid, sh);
    if (HC_TIME_VARIANT == 3) return;
    // publish S, xb, part device-wide, then count this workgroup in
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, HC_DEV_SCOPE);
    __builtin_amdgcn_s_barrier();
    if (tid == 0)
        sh.last = __hip_atomic_fetch_add(a.counters + g, 1u, HC_TIME_VARIANT == 4 ? __ATOMIC_RELAXED : __ATOMIC_ACQ_REL,
                                         __HIP_MEMORY_SCOPE_AGENT) == HC_NCH - 1;
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    if (!sh.last) return;
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, HC_DEV_SCOPE);    // see the other workgroups' xb and part
    phase3(a, g, tid, sh);
    __builtin_amdgcn_fence(__ATOMIC_RELEASE, "workgroup");
    __builtin_amdgcn_s_barrier();
    __builtin_amdgcn_fence(__ATOMIC_ACQUIRE, "workgroup");
    if (HC_TIME_VARIANT == 5) { if (tid == 0) __hip_atomic_store(a.counters + g, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT); return; }
    phase4(a, g, tid, sh);
    if (tid == 0) __hip_atomic_store(a.counters + g, 0u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
}
#endif
