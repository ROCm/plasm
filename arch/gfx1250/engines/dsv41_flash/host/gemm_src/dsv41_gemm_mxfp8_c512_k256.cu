// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// DSv4.1 large-M (c512, M = 384..1024) 2x2-wave cluster TDM MXFP8 GEMM for gfx1250 (v4)
// with configurable MT in {32, 64, 128}, NT in {64, 128, 256}, KT in {128, 256},
// arbitrary CM in 1..4, CN in 1..4 (CM*CN <= 16), and ZERO-EXTRA-LDS coalesced epilogues:
//   - Reuses dead K-loop LDS (union C512Smem) after cluster barrier + WG sync to transpose
//     WMMA 16-row strided outputs into 100% contiguous 128-bit coalesced global stores.
//   - Uniform `if (rows >= MT)` fast path across ALL epilogues: ZERO exec_lo changes during
//     store loops -> ZERO serialized s_wait_xcnt stalls -> back-to-back 128-bit streaming stores.
//   - Tail path (`rows < MT`): explicit `s_wait_xcnt 0` after inline-asm EPI_PUSH stores before
//     any exec_lo restore (eliminates gfx1250 store-before-exec-restore hazard).
//   - EPI_NONE (f32 / bf16): coalesced global_store_b128 + packed v_cvt_pk_bf16_f32.
//   - EPI_MXFP8 / EPI_QROPE: coalesced global_store_b128 for q + coalesced row-packed qs.
//   - EPI_PUSH: coalesced global_store_b128 scope:SCOPE_SYS (eliminates 64x scalar 4B scatter).
//
// Exact 216-byte dsv41_gemm_kargs ABI & native weight layouts:
//   - wp : [G][N/16][Kp/128][plane 0..3][lane 0..31][16 B] (native planar FP8)
//   - ws : [G][N/32][Kp/32] (native compact E8M0, stride Kp/32)
//   - x  : [M][G][Kp] (token-major with ldx, group offset x_g)
//   - xs : [M][G][Kp/32] (row-major E8M0 with ldx/32, group offset xs_g)
//   - NEVER touches a.y on fused epilogues (EPI_MXFP8, EPI_QROPE, EPI_PUSH).

#include <hip/hip_runtime.h>
#include <stdint.h>
#include "dsv41_gemm_epi.h"

#ifndef C512_MT
#define C512_MT 64
#endif
#ifndef C512_NT
#define C512_NT 128
#endif
#ifndef C512_KT
#define C512_KT 256
#endif
#ifndef C512_NBUF
#define C512_NBUF 4
#endif
#ifndef C512_CM
#define C512_CM 4
#endif
#ifndef C512_CN
#define C512_CN 2
#endif
#ifndef C512_SYNC_COL
#define C512_SYNC_COL 1
#endif
#ifndef C512_KMAX
#define C512_KMAX 5120
#endif
#ifndef C512_WPE
#define C512_WPE 1
#endif
#ifndef C512_SYM
#define C512_SYM dsv41_gemm_mxfp8_c512_k256_v4
#endif

typedef int      i32x16 __attribute__((ext_vector_type(16)));
typedef int      i32x8  __attribute__((ext_vector_type(8)));
typedef int      i32x4  __attribute__((ext_vector_type(4)));
typedef uint32_t u32x4  __attribute__((ext_vector_type(4)));
typedef uint32_t u32x2  __attribute__((ext_vector_type(2)));
typedef float    f32x8  __attribute__((ext_vector_type(8)));
typedef float    f32x4  __attribute__((ext_vector_type(4)));

struct dsv41_gemm_kargs {
    const uint8_t* x;     // [M][ldx] (group g offset x_g)
    const uint8_t* xs;    // [M][ldx/32] (group g offset xs_g)
    const uint8_t* wp;    // [G][N/16][Kp/128][4][32][16]
    const uint8_t* ws;    // [G][N/32][Kp/32] (native compact)
    void*          y;     // [M][ldy] f32 or bf16 (unused when epi.mode != EPI_NONE)
    int M, N, Kp, ldy;
    int groups, out_bf16;
    long long x_g, xs_g, wp_g, ws_g, y_g;
    int kslices, ldx;
    Dsv41GemmEpi epi;
};
static_assert(sizeof(dsv41_gemm_kargs) == 216, "kernarg layout");

static constexpr int MT = C512_MT, NT = C512_NT, KT = C512_KT, NBUF = C512_NBUF;
static constexpr int KSTEP = KT / 128;                   // 1 (KT=128) or 2 (KT=256)
static constexpr int CM = C512_CM, CN = C512_CN, CL_SZ = CM * CN;
static constexpr int KSC = C512_KMAX / 32;
static constexpr int AT = MT / 32, BT = NT / 32;         // 16x16 tiles per wave (2x2 waves)
static constexpr int XROW = KT + 16;                     // +16 B hardware TDM pad -> 0 LDS bank conflicts
static constexpr int WBYTES = KSTEP * 2048;              // 2048 B (KT=128) or 4096 B (KT=256) contiguous per N16

static_assert(MT % 32 == 0 && NT % 64 == 0 && (KT == 128 || KT == 256) && NBUF >= 2 && NBUF <= 6, "tile/buf shape");
static_assert(CM >= 1 && CM <= 4 && CN >= 1 && CN <= 4 && CL_SZ <= 16, "cluster shape");
static_assert(C512_SYNC_COL >= 0 && C512_SYNC_COL < BT, "SYNC_COL range");
static_assert(C512_SYNC_COL == 0 || KSTEP > 1 || C512_SYNC_COL < BT - 1, "SYNC_COL must precede last col when KT=128");

struct C512Lds {
    uint8_t w[NBUF][NT / 16][WBYTES];
    uint8_t x[NBUF][MT][XROW];
    uint8_t xs[MT][KSC];
    uint8_t ws[NT / 32][KSC];
};

static constexpr int EPI_F32_STRIDE  = NT + 4;           // floats per row (+16 B pad -> 0 bank conflicts)
static constexpr int EPI_BF16_STRIDE = NT / 2 + 4;       // u32 (2x bf16) per row (+16 B pad)
static constexpr int EPI_Q_STRIDE    = NT + 16;          // bytes per row (+16 B pad)
static constexpr int EPI_QS_STRIDE   = NT / 32;          // scale bytes per row (2, 4, or 8)

union C512EpiLds {
    alignas(16) float    f32[MT][EPI_F32_STRIDE];
    alignas(16) uint32_t bf2[MT][EPI_BF16_STRIDE];
    struct {
        alignas(16) uint8_t q[MT][EPI_Q_STRIDE];
        alignas(16) uint8_t qs[MT][EPI_QS_STRIDE];
    } mx;
};

union C512Smem {
    C512Lds    k;
    C512EpiLds e;
};
static_assert(sizeof(C512EpiLds) <= sizeof(C512Lds), "epilogue LDS must fit inside K-loop LDS");
static_assert(sizeof(C512Smem) == sizeof(C512Lds), "zero extra LDS");
static_assert(sizeof(C512Smem) <= 327680, "LDS limit");

#define DEV static __device__ inline __attribute__((always_inline))
#define PIN() asm volatile("" ::: "memory")

DEV uint32_t sat_sub(uint32_t have, uint32_t skip) { return have > skip ? have - skip : 0u; }

template<uint32_t PadInterval>
DEV void tile_load(uint32_t lds, uint64_t src, uint32_t have_b, uint32_t bytes,
                   uint32_t have, uint32_t rows, uint32_t stride, uint32_t mask) {
    const i32x4 z4 = {0, 0, 0, 0};
    const i32x8 z8 = {0, 0, 0, 0, 0, 0, 0, 0};
    const uint32_t cfg = (1u << 21) | (PadInterval ? ((1u << 20) | (PadInterval << 22) | (3u << 25)) : 0u);
    const i32x4 d0 = {1, (int)lds, (int)(uint32_t)src, (int)(0x80000000u | ((uint32_t)(src >> 32) & 0x01ffffffu))};
    const i32x8 d1 = {(int)(cfg | mask), (int)(have_b << 16), (int)(have << 16), (int)(bytes << 16),
                      (int)rows, (int)stride, 1 << 16, 0};
    __builtin_amdgcn_tensor_load_to_lds(d0, d1, z4, z4, z8, 0);
}

DEV i32x16 op128(const uint8_t* p, int step) {
    const i32x4 a = *reinterpret_cast<const i32x4*>(p),            b = *reinterpret_cast<const i32x4*>(p + step);
    const i32x4 c = *reinterpret_cast<const i32x4*>(p + 2 * step), d = *reinterpret_cast<const i32x4*>(p + 3 * step);
    return i32x16{a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3], c[0], c[1], c[2], c[3], d[0], d[1], d[2], d[3]};
}

// Single-instruction packed f32x2 -> bf16x2 RNE (lo=a, hi=b)
DEV uint32_t bf2_rne(float a, float b) {
    uint32_t out;
    asm("v_cvt_pk_bf16_f32 %0, %1, %2" : "=v"(out) : "v"(a), "v"(b));
    return out;
}

DEV u32x2 pack8_e4m3(const f32x8& v, float inv) {
    EPI_NO_CONTRACT
    float s0 = fminf(fmaxf(v[0] * inv, -448.0f), 448.0f);
    float s1 = fminf(fmaxf(v[1] * inv, -448.0f), 448.0f);
    float s2 = fminf(fmaxf(v[2] * inv, -448.0f), 448.0f);
    float s3 = fminf(fmaxf(v[3] * inv, -448.0f), 448.0f);
    float s4 = fminf(fmaxf(v[4] * inv, -448.0f), 448.0f);
    float s5 = fminf(fmaxf(v[5] * inv, -448.0f), 448.0f);
    float s6 = fminf(fmaxf(v[6] * inv, -448.0f), 448.0f);
    float s7 = fminf(fmaxf(v[7] * inv, -448.0f), 448.0f);
    uint32_t p0 = __builtin_amdgcn_cvt_pk_fp8_f32(s0, s1, 0u, false);
    uint32_t p1 = __builtin_amdgcn_cvt_pk_fp8_f32(s2, s3, p0, true);
    uint32_t p2 = __builtin_amdgcn_cvt_pk_fp8_f32(s4, s5, 0u, false);
    uint32_t p3 = __builtin_amdgcn_cvt_pk_fp8_f32(s6, s7, p2, true);
    return u32x2{p1, p3};
}

DEV void store_b128_sys(uint64_t addr, u32x4 val) {
    asm volatile("global_store_b128 %0, %1, off scope:SCOPE_SYS"
                 :
                 : "v"(addr), "v"(val)
                 : "memory");
}

DEV void wait_xcnt0() {
    asm volatile("s_wait_xcnt 0" ::: "memory");
}

DEV void wait_open(uint32_t n) {
    if (n >= NBUF - 2)   __builtin_amdgcn_s_wait_tensorcnt(NBUF - 2);
#if C512_NBUF > 5
    else if (n == 3)     __builtin_amdgcn_s_wait_tensorcnt(3);
#endif
#if C512_NBUF > 4
    else if (n == 2)     __builtin_amdgcn_s_wait_tensorcnt(2);
#endif
#if C512_NBUF > 3
    else if (n == 1)     __builtin_amdgcn_s_wait_tensorcnt(1);
#endif
    else                 __builtin_amdgcn_s_wait_tensorcnt(0);
}

typedef __attribute__((address_space(4))) const i32x16 karg64;
typedef __attribute__((address_space(4))) const i32x4  karg16;
typedef __attribute__((address_space(4))) const u32x2  karg8;
typedef __attribute__((address_space(1))) u32x4        gu32x4;
typedef __attribute__((address_space(1))) f32x4        gf32x4;
typedef __attribute__((address_space(1))) uint8_t      gu8;
typedef __attribute__((address_space(1))) uint16_t     gu16;
typedef __attribute__((address_space(1))) uint32_t     gu32;
typedef __attribute__((address_space(1))) uint64_t     gu64;
typedef __attribute__((address_space(1))) const float  gcf32;
typedef __attribute__((address_space(1))) const uint32_t gcu32;

extern "C" __global__ __attribute__((amdgpu_flat_work_group_size(128, 128), amdgpu_waves_per_eu(1, C512_WPE)))
void C512_SYM(dsv41_gemm_kargs) {
    __shared__ C512Smem sm;
    dsv41_gemm_kargs a;
    {
        const uint8_t __attribute__((address_space(4)))* kp =
            (const uint8_t __attribute__((address_space(4)))*)__builtin_amdgcn_kernarg_segment_ptr();
        i32x16 v0 = *(karg64*)(kp + 0);
        i32x16 v1 = *(karg64*)(kp + 64);
        i32x16 v2 = *(karg64*)(kp + 128);
        i32x4  v3 = *(karg16*)(kp + 192);
        u32x2  v4 = *(karg8*)(kp + 208);
        asm volatile("" : "+s"(v0), "+s"(v1), "+s"(v2), "+s"(v3), "+s"(v4));
        __builtin_memcpy((uint8_t*)&a + 0,   &v0, 64);
        __builtin_memcpy((uint8_t*)&a + 64,  &v1, 64);
        __builtin_memcpy((uint8_t*)&a + 128, &v2, 64);
        __builtin_memcpy((uint8_t*)&a + 192, &v3, 16);
        __builtin_memcpy((uint8_t*)&a + 208, &v4, 8);
    }

    int bad = (int)(a.M < 1) | (int)(a.groups < 1) | (int)(a.groups > 2) | (int)(a.kslices > 1) |
              (int)(a.Kp > C512_KMAX) | (int)(a.Kp < KT * NBUF) | (int)((a.Kp & (KT - 1)) != 0) |
              (int)((uint32_t)a.N % (uint32_t)(NT * CN) != 0u);
    if constexpr (CL_SZ > 1) {
        bad |= (int)(__builtin_amdgcn_s_getreg(0x199c) == 0) |
               (int)((uint32_t)__builtin_amdgcn_cluster_workgroup_max_id_x() != (uint32_t)(CL_SZ - 1));
    }
    if (bad) return;

    const int tid  = __builtin_amdgcn_workitem_id_x();
    const int lane = tid & 31;
    const int wave = __builtin_amdgcn_readfirstlane(tid >> 5);
    const int wm   = wave & 1;
    const int wn   = wave >> 1;

    const uint32_t n_cl_m = ((uint32_t)a.M + (uint32_t)(MT * CM) - 1u) / (uint32_t)(MT * CM);
    const uint32_t n_cl_n = (uint32_t)a.N / (uint32_t)(NT * CN);
    const uint32_t cl_per_g = n_cl_m * n_cl_n;

    const uint32_t cl  = (CL_SZ > 1) ? __builtin_amdgcn_cluster_id_x() : __builtin_amdgcn_workgroup_id_x();
    const uint32_t g   = (a.groups > 1) ? (cl / cl_per_g) : 0u;
    const uint32_t rem = cl - g * cl_per_g;
    const uint32_t cm_blk = rem / n_cl_n;
    const uint32_t cn_blk = rem - cm_blk * n_cl_n;

    const uint32_t cid = (CL_SZ > 1) ? __builtin_amdgcn_cluster_workgroup_id_x() : 0u;
    const uint32_t cn  = (CN > 1) ? (cid / (uint32_t)CM) : 0u;
    const uint32_t cm  = cid - cn * (uint32_t)CM;

    const uint32_t m0 = (cm_blk * (uint32_t)CM + cm) * (uint32_t)MT;
    const uint32_t n0 = (cn_blk * (uint32_t)CN + cn) * (uint32_t)NT;

    uint32_t xmask = 0u;
    if constexpr (CN > 1) {
#pragma unroll
        for (int c = 0; c < CN; ++c) xmask |= (1u << (c * CM + cm));
    }
    const uint32_t wmask = (CM > 1) ? (((1u << CM) - 1u) << (cn * (uint32_t)CM)) : 0u;

    const uint32_t ldx  = (uint32_t)(a.ldx ? a.ldx : a.Kp);
    const uint32_t ldxs = ldx >> 5;
    const uint32_t KS   = (uint32_t)a.Kp / (uint32_t)KT;
    const uint32_t kb   = (uint32_t)a.Kp >> 5;
    const uint32_t rows = sat_sub((uint32_t)a.M, m0);

    const uint32_t lds_w = (uint32_t)(uintptr_t)sm.k.w;
    const uint32_t lds_x = (uint32_t)(uintptr_t)sm.k.x;

    const uint32_t part = (uint32_t)(wave & 1);
    const uint32_t xoff = part * (uint32_t)(MT / 2);
    const uint32_t woff = part * (uint32_t)(NT / 32);

    const uint64_t xg  = (uint64_t)(uintptr_t)a.x  + (uint64_t)g * (uint64_t)a.x_g  + (uint64_t)(m0 + xoff) * ldx;
    const uint64_t xsg = (uint64_t)(uintptr_t)a.xs + (uint64_t)g * (uint64_t)a.xs_g + (uint64_t)m0 * ldxs;
    const uint64_t wg  = (uint64_t)(uintptr_t)a.wp + (uint64_t)g * (uint64_t)a.wp_g + (uint64_t)((n0 >> 4) + woff) * ((uint32_t)a.Kp * 16u);
    const uint64_t wsg = (uint64_t)(uintptr_t)a.ws + (uint64_t)g * (uint64_t)a.ws_g + (uint64_t)(n0 >> 5) * kb;

    static constexpr uint32_t XPAD = (KT == 256) ? 5u : 4u;
    const auto load_step = [&](uint32_t k, uint32_t buf) __attribute__((always_inline)) {
        if (wave < 2) {
            if (rows > xoff) {
                tile_load<XPAD>(lds_x + buf * (uint32_t)(MT * XROW) + xoff * (uint32_t)XROW,
                                xg + (uint64_t)k * (uint32_t)KT, (uint32_t)KT, (uint32_t)KT,
                                sat_sub(rows, xoff), (uint32_t)(MT / 2), ldx, xmask);
            }
        } else {
            tile_load<0u>(lds_w + buf * (uint32_t)((NT / 16) * WBYTES) + woff * (uint32_t)WBYTES,
                          wg + (uint64_t)k * (uint32_t)WBYTES, (uint32_t)WBYTES, (uint32_t)WBYTES,
                          (uint32_t)(NT / 32), (uint32_t)(NT / 32), (uint32_t)a.Kp * 16u, wmask);
        }
    };

    if constexpr (CL_SZ > 1) __builtin_amdgcn_s_cluster_barrier();
    if (wave == 0 && rows > 0) {
        tile_load<0u>((uint32_t)(uintptr_t)sm.k.xs, xsg, kb, (uint32_t)KSC, rows, (uint32_t)MT, ldxs, xmask);
    } else if (wave == 2) {
        tile_load<0u>((uint32_t)(uintptr_t)sm.k.ws, wsg, kb, (uint32_t)KSC, (uint32_t)(NT / 32), (uint32_t)(NT / 32), kb, wmask);
    }
#pragma unroll
    for (int b = 0; b < NBUF - 1; ++b) load_step((uint32_t)b, (uint32_t)b);

    f32x8 acc[AT][BT];
#pragma unroll
    for (int i = 0; i < AT; ++i)
#pragma unroll
        for (int j = 0; j < BT; ++j)
            acc[i][j] = f32x8{0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f, 0.f};

    const int r16  = lane & 15;
    const int half = lane >> 4;

    wait_open((uint32_t)(NBUF - 2));
    PIN();
    __builtin_amdgcn_s_barrier_signal(-1);

    uint32_t buf = 0, prev = (uint32_t)(NBUF - 1);
#pragma nounroll
    for (uint32_t k = 0; k < KS; ++k) {
        __builtin_amdgcn_s_barrier_wait(-1);
        PIN();
        const uint32_t nk = k + (uint32_t)(NBUF - 1);
        if constexpr (CL_SZ == 1) {
            if (nk < KS) load_step(nk, prev);
        } else if constexpr (C512_SYNC_COL == 0) {
            if (k > 0) __builtin_amdgcn_s_cluster_barrier();
            if (nk < KS) load_step(nk, prev);
        } else {
            if (k == 0) {
                if (nk < KS) load_step(nk, prev);
            } else if (wave == 0) {
                __builtin_amdgcn_s_barrier_signal(-3);
            }
        }

#pragma unroll
        for (int ks = 0; ks < KSTEP; ++ks) {
            const uint32_t k128 = k * (uint32_t)KSTEP + (uint32_t)ks;
            const uint8_t* xb  = &sm.k.x[buf][wm * (MT / 2) + r16][ks * 128 + half * 16];
            const uint8_t* wb  = &sm.k.w[buf][wn * BT][ks * 2048 + lane * 16];
            const uint8_t* xsb = &sm.k.xs[wm * (MT / 2) + r16][k128 * 4];
            const uint8_t* wsb = &sm.k.ws[0][k128 * 4];

            i32x16 ax[AT];
            int sx[AT];
#pragma unroll
            for (int i = 0; i < AT; ++i) {
                ax[i] = op128(xb + i * 16 * XROW, 32);
                sx[i] = *reinterpret_cast<const int*>(xsb + i * 16 * KSC);
            }
#pragma unroll
            for (int j = 0; j < BT; ++j) {
                const i32x16 b = op128(wb + j * WBYTES, 512);
                int sw = *reinterpret_cast<const int*>(wsb + ((wn * BT + j) >> 1) * KSC);
                asm volatile("" : "+v"(sw));

                if constexpr (CL_SZ > 1 && C512_SYNC_COL > 0) {
                    if (ks == 0 && j == C512_SYNC_COL && k > 0) {
                        PIN();
                        __builtin_amdgcn_s_barrier_wait(-3);
                        PIN();
                        if (nk < KS) load_step(nk, prev);
                        PIN();
                    }
                }
                if (ks == KSTEP - 1 && j == BT - 1) {
                    PIN();
                    asm volatile("s_wait_dscnt 0" ::: "memory");
                    const uint32_t issued = nk < KS ? nk : (KS - 1);
                    if (k + 1 < KS) {
                        wait_open(issued - (k + 1));
                        PIN();
                        __builtin_amdgcn_s_barrier_signal(-1);
                    }
                }
#pragma unroll
                for (int i = 0; i < AT; ++i) {
                    acc[i][j] = __builtin_amdgcn_wmma_scale_f32_16x16x128_f8f6f4(
                        0, b, 0, ax[i], (short)0, acc[i][j], 0, 0, sw, 0, 0, sx[i], false, false);
                }
            }
        }
        prev = buf;
        buf = (buf + 1u == (uint32_t)NBUF) ? 0u : (buf + 1u);
    }

    __builtin_amdgcn_s_wait_tensorcnt(0);
    PIN();
    if constexpr (CL_SZ > 1) {
        __builtin_amdgcn_s_cluster_barrier();
    }
    __syncthreads();

    if (rows == 0) return;

    const bool full_m = (rows >= (uint32_t)MT);  // workgroup-uniform scalar predicate
    const uint32_t n_wave = n0 + (uint32_t)(wn * (NT / 2));

    if (a.epi.mode == EPI_NONE) {
        if (a.out_bf16) {
#pragma unroll
            for (int i = 0; i < AT; ++i) {
                const int lr = wm * (MT / 2) + i * 16 + r16;
                uint32_t* dst_lds = &sm.e.bf2[lr][wn * (NT / 4) + half * 4];
#pragma unroll
                for (int j = 0; j < BT; ++j) {
                    const f32x8 v = acc[i][j];
                    *reinterpret_cast<u32x4*>(dst_lds + j * 8) = u32x4{
                        bf2_rne(v[0], v[1]), bf2_rne(v[2], v[3]),
                        bf2_rne(v[4], v[5]), bf2_rne(v[6], v[7])
                    };
                }
            }
            __syncthreads();

            static constexpr int VEC_PER_ROW = NT / 8;
            static constexpr int ROWS_PER_IT = 128 / VEC_PER_ROW;
            const int r_in = tid / VEC_PER_ROW;
            const int v_in = tid & (VEC_PER_ROW - 1);
            uint16_t* yb = (uint16_t*)a.y + (int64_t)g * a.y_g + n0 + (uint32_t)(v_in * 8);
            if (full_m) {
#pragma unroll
                for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                    const uint32_t lr = (uint32_t)(r0 + r_in);
                    const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.e.bf2[lr][v_in * 4]);
                    *(gu32x4*)(yb + (uint64_t)(m0 + lr) * (uint32_t)a.ldy) = pack;
                }
            } else {
#pragma unroll
                for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                    const uint32_t lr = (uint32_t)(r0 + r_in);
                    if (lr < rows) {
                        const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.e.bf2[lr][v_in * 4]);
                        *(gu32x4*)(yb + (uint64_t)(m0 + lr) * (uint32_t)a.ldy) = pack;
                    }
                }
            }
        } else {
#pragma unroll
            for (int i = 0; i < AT; ++i) {
                const int lr = wm * (MT / 2) + i * 16 + r16;
                float* dst_lds = &sm.e.f32[lr][wn * (NT / 2) + half * 8];
#pragma unroll
                for (int j = 0; j < BT; ++j) {
                    const f32x8 v = acc[i][j];
                    *reinterpret_cast<f32x4*>(dst_lds + j * 16)     = f32x4{v[0], v[1], v[2], v[3]};
                    *reinterpret_cast<f32x4*>(dst_lds + j * 16 + 4) = f32x4{v[4], v[5], v[6], v[7]};
                }
            }
            __syncthreads();

            static constexpr int VEC_PER_ROW = NT / 4;
            static constexpr int ROWS_PER_IT = 128 / VEC_PER_ROW;
            const int r_in = tid / VEC_PER_ROW;
            const int v_in = tid & (VEC_PER_ROW - 1);
            float* yb = (float*)a.y + (int64_t)g * a.y_g + n0 + (uint32_t)(v_in * 4);
            if (full_m) {
#pragma unroll
                for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                    const uint32_t lr = (uint32_t)(r0 + r_in);
                    const f32x4 val = *reinterpret_cast<const f32x4*>(&sm.e.f32[lr][v_in * 4]);
                    *(gf32x4*)(yb + (uint64_t)(m0 + lr) * (uint32_t)a.ldy) = val;
                }
            } else {
#pragma unroll
                for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                    const uint32_t lr = (uint32_t)(r0 + r_in);
                    if (lr < rows) {
                        const f32x4 val = *reinterpret_cast<const f32x4*>(&sm.e.f32[lr][v_in * 4]);
                        *(gf32x4*)(yb + (uint64_t)(m0 + lr) * (uint32_t)a.ldy) = val;
                    }
                }
            }
        }
        return;
    }

    if (a.epi.mode == EPI_MXFP8 || a.epi.mode == EPI_QROPE) {
        EPI_NO_CONTRACT
        const uint32_t gc_base = g * (uint32_t)a.N + n_wave;
        gcu32* g_pos = (gcu32*)(uintptr_t)a.epi.pos;
        gcf32* g_rot = (gcf32*)(uintptr_t)a.epi.rot;
#pragma unroll
        for (int i = 0; i < AT; ++i) {
            const uint32_t lr = (uint32_t)(wm * (MT / 2) + i * 16 + r16);
            const uint32_t m = m0 + lr;
            if (!full_m && m >= (uint32_t)a.M) continue;
            gcf32* rr = (a.epi.mode == EPI_QROPE) ? (g_rot + (int64_t)g_pos[m] * 64) : nullptr;
            uint8_t* lds_q  = &sm.e.mx.q[lr][wn * (NT / 2)];
            uint8_t* lds_qs = &sm.e.mx.qs[lr][wn * (NT / 64)];
#pragma unroll
            for (int b = 0; b < BT / 2; ++b) {
                f32x8 v0 = acc[i][2 * b];
                f32x8 v1 = acc[i][2 * b + 1];
#pragma unroll
                for (int k = 0; k < 8; ++k) {
                    v0[k] = epi_bfr(v0[k]);
                    v1[k] = epi_bfr(v1[k]);
                }
                const uint32_t gc32 = gc_base + (uint32_t)(b * 32);
                if (a.epi.mode == EPI_QROPE && (((gc32 & 511u) >> 5) >= 14u)) {
                    const uint32_t blk = ((gc32 & 511u) >> 5) - 14u;
                    const uint32_t p0_base = (blk << 4) + (uint32_t)(half * 4);
                    const uint32_t p1_base = (blk << 4) + 8u + (uint32_t)(half * 4);
#pragma unroll
                    for (int k = 0; k < 4; ++k) {
                        const float c0 = rr[2 * (p0_base + k)], s0 = rr[2 * (p0_base + k) + 1];
                        const float a0 = v0[2 * k], a1 = v0[2 * k + 1];
                        v0[2 * k]     = epi_bfr(a0 * c0 - a1 * s0);
                        v0[2 * k + 1] = epi_bfr(a0 * s0 + a1 * c0);

                        const float c1 = rr[2 * (p1_base + k)], s1 = rr[2 * (p1_base + k) + 1];
                        const float b0 = v1[2 * k], b1 = v1[2 * k + 1];
                        v1[2 * k]     = epi_bfr(b0 * c1 - b1 * s1);
                        v1[2 * k + 1] = epi_bfr(b0 * s1 + b1 * c1);
                    }
                }
                float amax = 0.f;
#pragma unroll
                for (int k = 0; k < 8; ++k) {
                    amax = fmaxf(amax, fabsf(v0[k]));
                    amax = fmaxf(amax, fabsf(v1[k]));
                }
                const uint32_t amax_u = __builtin_bit_cast(uint32_t, amax);
                const float peer = __builtin_bit_cast(float, __builtin_amdgcn_permlane_xor(amax_u, 16u, 32u));
                amax = fmaxf(amax, peer);
                const float sc = fmaxf(amax, 1e-4f) * (1.f / 448.f);
                const uint32_t bits = epi_bits(sc);
                const int e = (int)((bits >> 23) & 0xffu) + ((bits & 0x7fffffu) != 0u ? 1 : 0);
                const float inv = epi_float((uint32_t)(254 - e) << 23);

                *reinterpret_cast<u32x2*>(lds_q + b * 32 + half * 8)      = pack8_e4m3(v0, inv);
                *reinterpret_cast<u32x2*>(lds_q + b * 32 + 16 + half * 8) = pack8_e4m3(v1, inv);
                if (half == 0) lds_qs[b] = (uint8_t)e;
            }
        }
        __syncthreads();

        static constexpr int VEC_PER_ROW = NT / 16;
        static constexpr int ROWS_PER_IT = 128 / VEC_PER_ROW;
        const int r_in = tid / VEC_PER_ROW;
        const int v_in = tid & (VEC_PER_ROW - 1);
        const uint32_t gc0 = g * (uint32_t)a.N + n0;
        gu8* g_q  = (gu8*)(uintptr_t)a.epi.q  + gc0 + (uint32_t)(v_in * 16);
        gu8* g_qs = (gu8*)(uintptr_t)a.epi.qs + (gc0 >> 5);

        if (full_m) {
#pragma unroll
            for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                const uint32_t lr = (uint32_t)(r0 + r_in);
                const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.e.mx.q[lr][v_in * 16]);
                *(gu32x4*)(g_q + (uint64_t)(m0 + lr) * (uint32_t)a.epi.q_ld) = pack;
            }
            if (wave < (MT >> 5)) {
                gu8* dst_qs = g_qs + (uint64_t)(m0 + (uint32_t)tid) * (uint32_t)a.epi.qs_ld;
                if constexpr (EPI_QS_STRIDE == 2) {
                    uint16_t s16 = (uint16_t)sm.e.mx.qs[tid][0] | ((uint16_t)sm.e.mx.qs[tid][1] << 8);
                    *(gu16*)dst_qs = s16;
                } else if constexpr (EPI_QS_STRIDE == 4) {
                    *(gu32*)dst_qs = *reinterpret_cast<const uint32_t*>(&sm.e.mx.qs[tid][0]);
                } else {
                    *(gu64*)dst_qs = *reinterpret_cast<const uint64_t*>(&sm.e.mx.qs[tid][0]);
                }
            }
        } else {
#pragma unroll
            for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                const uint32_t lr = (uint32_t)(r0 + r_in);
                if (lr < rows) {
                    const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.e.mx.q[lr][v_in * 16]);
                    *(gu32x4*)(g_q + (uint64_t)(m0 + lr) * (uint32_t)a.epi.q_ld) = pack;
                }
            }
            if ((uint32_t)tid < rows && tid < MT) {
                gu8* dst_qs = g_qs + (uint64_t)(m0 + (uint32_t)tid) * (uint32_t)a.epi.qs_ld;
                if constexpr (EPI_QS_STRIDE == 2) {
                    uint16_t s16 = (uint16_t)sm.e.mx.qs[tid][0] | ((uint16_t)sm.e.mx.qs[tid][1] << 8);
                    *(gu16*)dst_qs = s16;
                } else if constexpr (EPI_QS_STRIDE == 4) {
                    *(gu32*)dst_qs = *reinterpret_cast<const uint32_t*>(&sm.e.mx.qs[tid][0]);
                } else {
                    *(gu64*)dst_qs = *reinterpret_cast<const uint64_t*>(&sm.e.mx.qs[tid][0]);
                }
            }
        }
        return;
    }

    if (a.epi.mode == EPI_PUSH) {
        gcf32* a2_base = a.epi.add2 ? ((gcf32*)(uintptr_t)a.epi.add2 + (int64_t)g * a.y_g) : nullptr;
#pragma unroll
        for (int i = 0; i < AT; ++i) {
            const uint32_t lr = (uint32_t)(wm * (MT / 2) + i * 16 + r16);
            const uint32_t m = m0 + lr;
            if (!full_m && m >= (uint32_t)a.M) continue;
            uint32_t* dst_lds = &sm.e.bf2[lr][wn * (NT / 4) + half * 4];
#pragma unroll
            for (int j = 0; j < BT; ++j) {
                f32x8 v = acc[i][j];
                if (a2_base) {
                    gcf32* a2r = a2_base + (uint64_t)m * (uint32_t)a.ldy + n_wave + (uint32_t)(j * 16 + half * 8);
#pragma unroll
                    for (int k = 0; k < 8; ++k) v[k] += a2r[k];
                }
                const uint32_t w0 = epi_bf16_canon(v[0]) | (epi_bf16_canon(v[1]) << 16);
                const uint32_t w1 = epi_bf16_canon(v[2]) | (epi_bf16_canon(v[3]) << 16);
                const uint32_t w2 = epi_bf16_canon(v[4]) | (epi_bf16_canon(v[5]) << 16);
                const uint32_t w3 = epi_bf16_canon(v[6]) | (epi_bf16_canon(v[7]) << 16);
                *reinterpret_cast<u32x4*>(dst_lds + j * 8) = u32x4{w0, w1, w2, w3};
            }
        }
        __syncthreads();

        static constexpr int VEC_PER_ROW = NT / 8;
        static constexpr int ROWS_PER_IT = 128 / VEC_PER_ROW;
        const int r_in = tid / VEC_PER_ROW;
        const int v_in = tid & (VEC_PER_ROW - 1);
        const uint64_t col_off_b = ((uint64_t)g * (uint32_t)a.N + n0 + (uint32_t)(v_in * 8)) * 2ull;
        const uint64_t row_stride_b = (uint64_t)(uint32_t)a.epi.dst_ld * 2ull;
        const uint64_t d0 = (uint64_t)(uintptr_t)a.epi.dst[0] + col_off_b;
        const uint64_t d1 = (uint64_t)(uintptr_t)a.epi.dst[1] + col_off_b;
        const uint64_t d2 = (uint64_t)(uintptr_t)a.epi.dst[2] + col_off_b;
        const uint64_t d3 = (uint64_t)(uintptr_t)a.epi.dst[3] + col_off_b;
        const int nd = a.epi.n_dst;

        if (full_m) {
            // Uniform fast path: ZERO exec_lo changes -> ZERO s_wait_xcnt stalls between stores!
#pragma unroll
            for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                const uint32_t lr = (uint32_t)(r0 + r_in);
                const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.e.bf2[lr][v_in * 4]);
                const uint64_t roff = (uint64_t)(m0 + lr) * row_stride_b;
                if (nd > 0) store_b128_sys(d0 + roff, pack);
                if (nd > 1) store_b128_sys(d1 + roff, pack);
                if (nd > 2) store_b128_sys(d2 + roff, pack);
                if (nd > 3) store_b128_sys(d3 + roff, pack);
            }
        } else {
            // Tail path: explicit s_wait_xcnt 0 before restoring exec_lo after inline-asm stores.
#pragma unroll
            for (int r0 = 0; r0 < MT; r0 += ROWS_PER_IT) {
                const uint32_t lr = (uint32_t)(r0 + r_in);
                if (lr < rows) {
                    const u32x4 pack = *reinterpret_cast<const u32x4*>(&sm.e.bf2[lr][v_in * 4]);
                    const uint64_t roff = (uint64_t)(m0 + lr) * row_stride_b;
                    if (nd > 0) store_b128_sys(d0 + roff, pack);
                    if (nd > 1) store_b128_sys(d1 + roff, pack);
                    if (nd > 2) store_b128_sys(d2 + roff, pack);
                    if (nd > 3) store_b128_sys(d3 + roff, pack);
                    wait_xcnt0();
                }
            }
        }
    }
}
