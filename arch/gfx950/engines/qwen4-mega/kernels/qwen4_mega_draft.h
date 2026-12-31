// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// The DFlash2 drafter inside the launch: 5 layers over a block of 8 rows (the last accepted token and 7 mask tokens), a causal
// grouped convolution around every sublayer, then for each of the 7 rows the 16 best tokens and a walk through their pair scores.
// The same workgroups and the same mailbox protocol as the target; par = parity of the draft's number.
//
// Every pass absorbs its rows into the drafter's K / V caches first (five hidden states of the target -> fc -> norm -> k, v).
#pragma once
#include "qwen4_mega_layer.h"

constexpr int ND = 5, TB4 = 17408, DNB = 6656, MASK = 248077;
// mailbox regions of a drafter layer (words)
constexpr int DO_H1 = 0;                   // rows before the attention half [c 128][t][8]
constexpr int DO_Y1 = DO_H1 + 8192;        // its conv's coefficients [tile 32 = side, tap, 16 groups][t][8]
constexpr int DO_Q = DO_Y1 + 2048;         // q / k / v [xcd][tile 32][t][8]
constexpr int DO_OA = DO_Q + 16384;        // attention output [c][t][8]
constexpr int DO_H2 = DO_OA + 8192;        // rows before the MLP half
constexpr int DO_Y2 = DO_H2 + 8192;
constexpr int DO_MD = DO_Y2 + 2048;        // gated activations [xcd][tile 96][t][4]
constexpr int DO_DP = DO_MD + 24576;       // down partials [c][xcd][t][16] fp32
constexpr int DWDS = DO_DP + 131072;

struct DLayerW {
  bf const *ln, *pn, *ab, *mb, *qn, *kn;   // norms [2048], conv base kernels [side 2][tap 2][2048], norms [128]
  u8 const *ap, *mp;                       // conv coefficient projections [32] tiles, bf16
  u8 const *qkv;                           // [xcd][tile 32]: q of heads 2 xcd, + 1 (16), k (8), v (8) of their kv head; bf16
  u8 const *o;                             // [c] bf16
  u8 const *gu;                            // MXFP4 [xcd * 96 + tile]: 8 gate rows, 8 up rows
  u8 const *dn;                            // MXFP4 [c][xcd][DNB]
  bf *K, *V;                               // [2][MAXP][128], [2][128][MAXP]
};
struct DraftW {
  DLayerW l[ND];
  bf const *hn, *fn, *pcb, *scb;           // norms; selector codebooks [V][256]
  u8 const *fc;                            // MXFP4 [c][feature 5]
  u8 const *kv;                            // bf16 [layer][k 16, v 16] tiles
  u8 const *hp;                            // bf16 [16]: hidden projection
  u8 const *lm;                            // MXFP4 [15520]
  float const *rope;                       // [MAXP][64][2]
  u32 *mb, *fp, *th, *rk, *fl, *hid, *tk, *cnd, *nx, *dec;
};
constexpr int L_RS = L_RED + 32, L_DD = L_PR, L_XI = L_SL + 8192, L_DH = L_HL, L_DG = L_GATE, L_CT = L_PH;

FI u4 lbx(K const &k, int s) { return ll4(k.L + L_XI + (s * 32 + (k.lane >> 4) * 8 + (k.lane & 7)) * 4); }
FI f4 sum_slotl(K const &k, int s0, int lane) {
  float const *const p = Lf(k) + L_SL + lane * 4;
  return ((llf4(p + s0 * 256) + llf4(p + (s0 + 1) * 256)) + llf4(p + (s0 + 2) * 256)) + llf4(p + (s0 + 3) * 256);
}
FI void put_h16(u32 *L, int hw, float x) { reinterpret_cast<unsigned short *>(L)[hw] = (unsigned short)(pack2(x, 0.f) & 0xffffu); }
FI void drain() { asm volatile("s_waitcnt vmcnt(0)" ::: "memory"); }

// rows [c][t][8] times a norm's weights -> L_LB (MFMA order); the rows' rms factors -> L_RS
FI void dr_norm(K const &k, u32 const *Hr, bf const *wn, int site) {
  float *const F = Lf(k);
  int const c0 = k.tid >> 4, t = (k.tid >> 1) & 7, hf = k.tid & 1;
  auto const nr = rsrc(wn), hr = rsrc(Hr);
  u4 v[8], nw[8];
  u32 o[8];
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    nw[i] = ldp(nr, (c0 * 2 + hf) * 16, i * 512);
    o[i] = (u32)(((c0 * 8 + t) * 2 + hf) * 16 + i * 4096);
  }
  poll(k, v, hr, o, k.par, site);
  int const un = (c0 >> 1) * 32 + ((c0 & 1) * 2 + hf) * 8 + t;
  float ss = 0.f;
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    u4 q;
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      u32 const x = v[i][e] & ~1u;
      float const x0 = lo(x), x1 = hi(x);
      ss = fmaf(x1, x1, fmaf(x0, x0, ss));
      q[e] = pack2(x0 * lo(nw[i][e]), x1 * hi(nw[i][e]));
    }
    sl4(k.L + L_LB + (un + i * 256) * 4, q);
  }
  ss = sx16(sx32(ss));
  ss += dppf<DX1>(ss);
  if ((k.lane & 0x31) == 0) F[L_RED + k.wave * 8 + t] = ss;
  __syncthreads();
  if (k.tid < 8) F[L_RS + k.tid] = rsq((F[L_RED + k.tid] + F[L_RED + 8 + k.tid] + F[L_RED + 16 + k.tid] + F[L_RED + 24 + k.tid]) * (1.f / H) + EPS);
  __syncthreads();
}
FI void ld16(u4 (&w)[16], K const &k, u8 const *tile) {  // this wave's quarter of a bf16 tile (64 KB)
  auto const r = rsrc(tile + k.wave * 16384);
#pragma unroll
  for (int s = 0; s < 16; ++s) w[s] = ldw(r, k.lane * 16, s << 10);
}
template <bool XI>
FI void tile16(K const &k, u4 const (&w)[16]) {  // wave parts of the tile's 16 outputs -> slots 0 .. 3
  f4 a = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
  for (int s = 0; s < 16; ++s) a = mfma(w[s], XI ? lbx(k, k.wave * 16 + s) : lb(k, k.wave * 16 + s), a);
  put_slot(k, k.wave, a);
  __syncthreads();
}
FI void pub16(K const &k, u32 *Y, int j, bool scale) {  // [j][t][8]
  if (k.wave == 0 && !(k.lane & 8)) {
    int const r = k.lane & 7;
    f4 s = sum_slotl(k, 0, k.lane);
    if (scale) s *= Lf(k)[L_RS + r];
    std2(rsrc(Y), (u32)(((j * 8 + r) * 4 + (k.lane >> 4)) * 8), u2{tbf(s[0], s[1], k.par), tbf(s[2], s[3], k.par)});
  }
  __syncthreads();
}
// the conv before a sublayer: x[t] = (b0 + d0[t]) n[t] + (b1 + d1[t]) n[t - 1], n = normed rows; coefficients per 16 channels -> L_XI
FI void dr_xi(K const &k, u32 const *Y, bf const *base, int site) {
  int const tid = k.tid, t = tid & 7;
  u32 *const L = k.L;
  float *const F = Lf(k);
  auto const br = rsrc(base);
  u4 b0[8], b1[8], x[1];
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    b0[i] = ldp(br, (tid >> 3) * 16, i * 512);
    b1[i] = ldp(br, (tid >> 3) * 16, 4096 + i * 512);
  }
  u32 const o[1] = {(u32)(tid * 16)};
  poll(k, x, rsrc(Y), o, k.par, site);
  sl4(L + L_DD + ((tid >> 7) * 8 + ((tid >> 1) & 7)) * 64 + ((tid >> 4) & 7) * 8 + (tid & 1) * 4, un4(x[0]));  // [tap][t][64 pairs]
  __syncthreads();
  float const r0 = F[L_RS + t], r1 = t ? F[L_RS + t - 1] : 0.f;
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    int const q = tid + 256 * i, g = q >> 4;
    u4 const a = ll4(L + L_LB + q * 4), p = ll4(L + L_LB + (t ? q - 1 : q) * 4);
    u32 const w0 = L[L_DD + t * 64 + (g >> 1)], w1 = L[L_DD + 512 + t * 64 + (g >> 1)];
    float const d0 = g & 1 ? hi(w0) : lo(w0), d1 = g & 1 ? hi(w1) : lo(w1);
    u4 y;
#pragma unroll
    for (int e = 0; e < 4; ++e)
      y[e] = pack2((lo(b0[i][e]) + d0) * r0 * lo(a[e]) + (lo(b1[i][e]) + d1) * r1 * lo(p[e]), (hi(b0[i][e]) + d0) * r0 * hi(a[e]) + (hi(b1[i][e]) + d1) * r1 * hi(p[e]));
    sl4(L + L_XI + q * 4, y);
  }
  __syncthreads();
}
// owner: a sublayer's output y [t][16] (L_YL) through the conv after it, added to the rows (L_DH)
FI void dr_resid(K const &k, u32 const *Y, bf const *base, int site) {
  int const tid = k.tid, c = k.wid;
  float *const F = Lf(k);
  if (k.wave == 0) {
    int const t = tid & 7, tap = (tid >> 3) & 1;
    u32 const o[1] = {(u32)(((((16 + tap * 8 + (c >> 4)) * 8 + t) * 2) + ((c & 15) >> 3)) * 16)};
    u4 x[1];
    poll(k, x, rsrc(Y), o, k.par, site);
    int const q = ((c & 15) >> 1) & 3;
    u32 const w = (q == 0 ? x[0][0] : q == 1 ? x[0][1] : q == 2 ? x[0][2] : x[0][3]) & ~1u;
    if (tid < 16) F[L_DG + tid] = c & 1 ? hi(w) : lo(w);
  }
  __syncthreads();
  if (tid < 128) {
    int const t = tid >> 4, i = tid & 15;
    float const b0 = lo(gld<bf>(base + c * 16 + i)), b1 = lo(gld<bf>(base + H + c * 16 + i));
    float const y = F[L_YL + tid], yp = t ? F[L_YL + tid - 16] : 0.f;
    F[L_DH + tid] += (b0 + F[L_DG + t]) * y + (b1 + F[L_DG + 8 + t]) * yp;
  }
  __syncthreads();
}
FI void dr_pub(K const &k, u32 *Hr) {
  if (k.tid < 64) {
    float const *const h = Lf(k) + L_DH + k.tid * 2;
    std1(rsrc(Hr), (u32)((k.wid * 64 + k.tid) * 4), tbf(h[0], h[1], k.par));
  }
  __syncthreads();
}
FI void dr_emb(K const &k, int anchor) {
  if (k.tid < 64) {
    int const t = k.tid >> 3, i = (k.tid & 7) * 2;
    u32 const w = gld<u32>(sld(k.A->emb) + (long long)(t ? MASK : anchor) * H + k.wid * 16 + i);
    float *const h = Lf(k) + L_DH + k.tid * 2;
    h[0] = lo(w);
    h[1] = hi(w);
  }
  __syncthreads();
}
FI float wave_fmax(float x) {
  u32 a = asu(x), b = a;
  swap32(a, b);
  x = fmaxf(asf(a), asf(b));
  a = b = asu(x);
  swap16(a, b);
  return row_max(fmaxf(asf(a), asf(b)));
}
// 128 dims of a head: rms norm with weights, rotary embedding over all of them; lane i: dims i, i + 64
FI void norm_rope128(K const &k, float const *src, bf const *nw, float const *rope, int pos, float &o0, float &o1) {
  float const x0 = src[k.lane], x1 = src[64 + k.lane];
  float const r = rsq(wave_sum(x0 * x0 + x1 * x1) * (1.f / 128) + EPS);
  float const y0 = x0 * r * lo(gld<bf>(nw + k.lane)), y1 = x1 * r * lo(gld<bf>(nw + 64 + k.lane));
  f2v const cs = gld<f2v>(rope + (pos * 64 + k.lane) * 2);
  o0 = y0 * cs[0] - y1 * cs[1];
  o1 = y0 * cs[1] + y1 * cs[0];
}
// attention: q heads 2 xcd, 2 xcd + 1 on the last 512 keys, 16 of a head's 128 value dims (d); the block's own keys and values are
// at positions P0 .. P0 + 7
FI void dr_attn(K const &k, DLayerW const &w, float const *rope, u32 const *Q, u32 *OA, int P0, int d, int site) {
  constexpr int RST = 132, L_RW = L_LB, L_QB = L_RW + 32 * RST, L_KB = L_QB + 1024, L_VT = L_KB + 1024, L_SM = L_VT + 128, SST = 532, L_PB = L_SM + 16 * SST,
                L_AC = L_PB + 4096;
  static_assert(L_AC + 1024 <= L_TI, "attention LDS");
  int const tid = k.tid, lane = k.lane, v = k.wave, g = k.xcd >> 2;
  u32 *const L = k.L;
  float *const F = Lf(k);
  int const kt1 = (P0 + 7) >> 4, kt0 = kt1 > 31 ? (kt1 | 1) - 31 : 0, nt = kt1 - kt0 + 1;
  // the cached keys and values: on their way before this layer's queries are
  auto const kc = rsrc(sld(w.K) + g * MAXP * 128), vc = rsrc(sld(w.V) + (g * 128 + d * 16) * MAXP);
  u4 a[8][4], vv[4];
#pragma unroll
  for (int n = 0; n < 8; ++n) {
    int const i = v + 4 * n, key = (kt0 + i) * 16 + (lane & 15);
    u32 const o = i < nt && key < P0 ? (u32)(key * 256 + (lane >> 4) * 16) : OOR;
#pragma unroll
    for (int s = 0; s < 4; ++s) a[n][s] = ldd(kc, o, s * 64);
  }
#pragma unroll
  for (int n = 0; n < 4; ++n) {
    int const kb = kt0 * 16 + (v + 4 * n) * 32 + (lane >> 4) * 8;
    vv[n] = ldd(vc, kb < P0 ? (u32)(((lane & 15) * MAXP + kb) * 2) : OOR, 0);
  }
  if (tid < 32) sl4(L + L_VT + tid * 4, u4{0u, 0u, 0u, 0u});
  {
    u32 const o[2] = {(u32)(k.xcd * 8192 + tid * 16), (u32)(k.xcd * 8192 + tid * 16 + 4096)};
    u4 x[2];
    poll(k, x, rsrc(Q), o, k.par, site);
#pragma unroll
    for (int n = 0; n < 2; ++n) {
      int const tl = (tid >> 4) + 16 * n;
      float *const p = F + L_RW + ((tl >> 3) * 8 + ((tid >> 1) & 7)) * RST + (tl & 7) * 16 + (tid & 1) * 8;
#pragma unroll
      for (int e = 0; e < 4; ++e) {
        u32 const y = x[n][e] & ~1u;
        p[2 * e] = lo(y);
        p[2 * e + 1] = hi(y);
      }
    }
  }
  __syncthreads();
#pragma unroll 1
  for (int n = 0; n < 6; ++n) {
    int const row = v * 6 + n;
    float o0, o1;
    norm_rope128(k, F + L_RW + row * RST, row < 16 ? sld(w.qn) : sld(w.kn), rope, P0 + (row & 7), o0, o1);
    u32 *const b = row < 16 ? L + L_QB : L + L_KB;  // [s][kg][row 16][8 dims]
    int const hw = ((lane >> 5) * 64 + ((lane >> 3) & 3) * 16 + (row & 15)) * 8 + (lane & 7);
    put_h16(b, hw, o0);
    put_h16(b, hw + 1024, o1);
  }
  if (tid < 128) put_h16(L + L_VT, (tid >> 3) * 16 + (P0 & 7) + (tid & 7), F[L_RW + (24 + (tid & 7)) * RST + d * 16 + (tid >> 3)]);
  __syncthreads();
  {
    u4 qb[4];
#pragma unroll
    for (int s = 0; s < 4; ++s) qb[s] = ll4(L + L_QB + (s * 64 + lane) * 4);
#pragma unroll
    for (int n = 0; n < 8; ++n) {
      int const i = v + 4 * n;
      if (i < nt) {
        int const nk = (kt0 + i) * 16 + (lane & 15) - P0;
        f4 acc = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
        for (int s = 0; s < 4; ++s) {
          u4 const b = ll4(L + L_KB + (s * 64 + (lane >> 4) * 16 + (nk & 7)) * 4);
          acc = mfma(nk >= 0 && nk < 8 ? b : a[n][s], qb[s], acc);
        }
        slf4(F + L_SM + (lane & 15) * SST + i * 16 + (lane >> 4) * 4, acc);
      }
    }
  }
  __syncthreads();
#pragma unroll 1
  for (int n = 0; n < 4; ++n) {
    int const row = v * 4 + n, last = P0 + (row & 7) - kt0 * 16;  // a row sees keys up to its own position
    float e[8], m = -1e30f, l = 0.f;
#pragma unroll
    for (int j = 0; j < 8; ++j) {
      int const key = j * 64 + lane;
      e[j] = key <= last ? F[L_SM + row * SST + key] * 0.08838834764831845f : -1e30f;
      m = fmaxf(m, e[j]);
    }
    m = wave_fmax(m);
#pragma unroll
    for (int j = 0; j < 8; ++j) {
      e[j] = e[j] > -1e29f ? ex(e[j] - m) : 0.f;
      l += e[j];
    }
    float const il = __builtin_amdgcn_rcpf(wave_sum(l));
#pragma unroll
    for (int j = 0; j < 8; ++j) put_h16(L + L_PB, ((j * 2 + (lane >> 5)) * 64 + ((lane >> 3) & 3) * 16 + row) * 8 + (lane & 7), e[j] * il);
  }
  __syncthreads();
  {
    f4 acc = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
    for (int n = 0; n < 4; ++n) {
      int const G = v + 4 * n, kb = kt0 * 16 + G * 32 + (lane >> 4) * 8, c = P0 - kb, q = kb - (P0 & ~7);
      u4 const x = ll4(L + L_VT + ((lane & 15) * 2 + (q == 8 ? 1 : 0)) * 4);
      u4 y;
#pragma unroll
      for (int e = 0; e < 4; ++e) {
        u32 const keep = c >= 2 * e + 2 ? 0xffffffffu : c == 2 * e + 1 ? 0xffffu : 0u;
        y[e] = (vv[n][e] & keep) | (q == 0 || q == 8 ? x[e] : 0u);
      }
      acc = mfma(y, ll4(L + L_PB + (G * 64 + lane) * 4), acc);
    }
    slf4(F + L_AC + tid * 4, acc);
  }
  __syncthreads();
  if (v == 0) {
    float const *const p = F + L_AC + lane * 4;
    f4 const s = ((llf4(p) + llf4(p + 256)) + llf4(p + 512)) + llf4(p + 768);
    int const c = (k.xcd * 2 + ((lane >> 3) & 1)) * 8 + d;
    std2(rsrc(OA), (u32)(((c * 8 + (lane & 7)) * 4 + (lane >> 4)) * 8), u2{tbf(s[0], s[1], k.par), tbf(s[2], s[3], k.par)});
  }
  __syncthreads();
}
// MXFP4 tiles of 16 outputs x 2048 inputs: a wave has 4 records of 128 inputs
FI void ld4(u4 (&w)[4], u32 &sc, K const &k, u8 const *tile, bool on) {
  auto const r = rsrc(tile);
#pragma unroll
  for (int s = 0; s < 4; ++s) w[s] = ldw(r, on ? (u32)(k.lane * 16) : OOR, on ? (u32)((k.wave * 4 + s) << 10) : 0u);
  sc = __builtin_amdgcn_raw_buffer_load_b32(r, (int)(on ? (u32)(16384 + (k.wave * 64 + k.lane) * 4) : OOR), 0, 2);
}
FI u4 kb4(K const &k, int base, int s) {  // B operand of record s / 4, dword s % 4
  return ll4(k.L + base + ((k.wave * 16 + (s >> 2) * 4 + (k.lane >> 4)) * 32 + (s & 3) * 8 + (k.lane & 7)) * 4);
}
FI f4 run4(u4 const (&w)[4], u32 sc, u4 const (&kb)[16]) {
  f4 a = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
  for (int rc = 0; rc < 4; ++rc) {
    float const s = asf(((sc >> (8 * rc)) & 0xffu) << 23);
#pragma unroll
    for (int q = 0; q < 4; ++q) a = mfma(fp4x8(w[rc][q], s), kb[rc * 4 + q], a);
  }
  return a;
}
FI void dr_gu(K const &k, u4 const (&w)[3][4], u32 const (&sc)[3], u32 *MD) {
  int const lane = k.lane, v = k.wave;
  u4 kb[16];
#pragma unroll
  for (int s = 0; s < 16; ++s) kb[s] = kb4(k, L_XI, s);
#pragma unroll
  for (int i = 0; i < 3; ++i) put_slot(k, i * 4 + v, run4(w[i], sc[i], kb));
  __syncthreads();
  if (v < 3 && !(lane & 8) && lane < 32) {
    f4 const g = sum_slotl(k, v * 4, lane), u = sum_slotl(k, v * 4, lane + 32);
    f4 m;
#pragma unroll
    for (int e = 0; e < 4; ++e) m[e] = g[e] * sg(g[e]) * u[e];
    std2(rsrc(MD), (u32)((((k.xcd * 96 + k.rank + 32 * v) * 8 + (lane & 7)) * 2 + (lane >> 4)) * 8), u2{tbf(m[0], m[1], k.par), tbf(m[2], m[3], k.par)});
  }
  __syncthreads();
}
// down projection on this XCD's 768 activations, one output tile per wave -> partials for the owners
FI void dr_dn(K const &k, u8 const *W, u32 const *MD, u32 *DP, int site) {
  int const tid = k.tid, lane = k.lane, c = k.rank + 32 * k.wave;
  auto const r = rsrc(W + (u64)(c * 8 + k.xcd) * DNB);
  u4 w[6], x[3];
#pragma unroll
  for (int i = 0; i < 6; ++i) w[i] = ldw(r, lane * 16, i << 10);
  u2 const sc = ldw2(r, 6144 + lane * 8, 0);
  u32 o[3];
#pragma unroll
  for (int n = 0; n < 3; ++n) o[n] = (u32)((k.xcd * 768 + tid + 256 * n) * 16);
  poll(k, x, rsrc(MD), o, k.par, site);
#pragma unroll
  for (int n = 0; n < 3; ++n) sl4(k.L + L_LB + (tid + 256 * n) * 4, un4(x[n]));
  __syncthreads();
  f4 a = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
  for (int rc = 0; rc < 6; ++rc) {
    float const s = asf(((sc[rc >> 2] >> (8 * (rc & 3))) & 0xffu) << 23);
#pragma unroll
    for (int q = 0; q < 4; ++q) a = mfma(fp4x8(w[rc][q], s), ll4(k.L + L_LB + ((rc * 16 + (lane >> 4) * 4 + q) * 8 + (lane & 7)) * 4), a);
  }
  if (!(lane & 8)) std4(rsrc(DP), (u32)((((c * 8 + k.xcd) * 8 + (lane & 7)) * 4 + (lane >> 4)) * 16), tf4(a, k.par));
  __syncthreads();
}

// ---- candidates ----
FI u32 fkey(float x) {
  u32 const u = asu(x);
  return (int)u < 0 ? ~u : u | 0x80000000u;
}
FI float unkey(u32 q) { return asf((int)q < 0 ? q & 0x7fffffffu : ~q); }
FI void ce(u32 &a, u32 &b) {
  u32 const h = a > b ? a : b, l = a > b ? b : a;
  a = h;
  b = l;
}
FI void top4of16(u32 (&x)[16]) {  // the lane's 4 largest, descending, in x[0 .. 3]
#pragma unroll
  for (int i = 0; i < 16; i += 4) {
    ce(x[i], x[i + 1]);
    ce(x[i + 2], x[i + 3]);
    ce(x[i], x[i + 2]);
    ce(x[i + 1], x[i + 3]);
    ce(x[i + 1], x[i + 2]);
  }
  auto mg = [&](int a, int b) {
#pragma unroll
    for (int i = 0; i < 4; ++i) x[a + i] = umx(x[a + i], x[b + 3 - i]);
    ce(x[a], x[a + 2]);
    ce(x[a + 1], x[a + 3]);
    ce(x[a], x[a + 1]);
    ce(x[a + 2], x[a + 3]);
  };
  mg(0, 4);
  mg(8, 12);
  mg(0, 8);
}
FI void top16(K const &k, u32 (&x)[16], u32 *dst) {  // the wave's 16 largest keys (at most 4 of a lane) -> dst
#pragma unroll 1
  for (int i = 0; i < 16; ++i) {
    u32 const m = wave_umax(x[0]);
    bool const hit = x[0] == m;
    x[0] = hit ? x[1] : x[0];
    x[1] = hit ? x[2] : x[1];
    x[2] = hit ? x[3] : x[2];
    x[3] = hit ? 0u : x[3];
    if (k.lane == 0) dst[i] = m;
  }
}
constexpr int DR = 8;  // MXFP4 head tiles in flight per workgroup
// final norm, hidden projection (16 workgroups), logits of this workgroup's ~970 tokens, its 16 best per row -> TK [wid][t][16]:
// 21 bits of the logit, 10 bits of the token's place in the workgroup
FI void dr_lm(K const &k, DraftW const &w, int hj, int site) {
  int const lane = k.lane, v = k.wave, ntl = (V / 16 - k.wid + 255) >> 8;
  u32 *const L = k.L;
  float *const F = Lf(k);
  u8 const *const W = sld(w.lm);
  u4 x[DR][4], kb[16];
  u32 sc[DR];
  auto ld = [&](int s, int i) { ld4(x[s], sc[s], k, W + (u64)(k.wid + 256 * (i < ntl ? i : 0)) * TB4, i < ntl); };
#pragma unroll
  for (int s = 0; s < DR; ++s) ld(s, s);
  dr_norm(k, sld(w.mb) + ND * DWDS + DO_H1, sld(w.fn), site);
  if (hj >= 0) {
    u4 wh[16];
    ld16(wh, k, sld(w.hp) + hj * 65536);
    tile16<false>(k, wh);
    pub16(k, sld(w.hid), hj, true);
  }
#pragma unroll
  for (int s = 0; s < 16; ++s) kb[s] = kb4(k, L_LB, s);
  float const rs = F[L_RS + (lane & 7)];
  __syncthreads();
#pragma unroll 1
  for (int i0 = 0; i0 < ntl; i0 += DR) {
#pragma unroll
    for (int s = 0; s < DR; ++s) {
      int const i = i0 + s;
      if (i < ntl) {
        put_slot(k, (s & 3) * 4 + v, run4(x[s], sc[s], kb));
        __syncthreads();
        if ((s & 3) == v && !(lane & 8)) {
          f4 const a = sum_slotl(k, v * 4, lane) * rs;
          int const id = i * 16 + (lane >> 4) * 4;
#pragma unroll
          for (int e = 0; e < 4; ++e) L[L_LB + (lane & 7) * 1024 + id + e] = (fkey(a[e]) & 0xfffff800u) | (u32)((1023 - id - e) << 1);
        }
        ld(s, i + DR);
      }
    }
  }
  __syncthreads();
#pragma unroll 1
  for (int n = 0; n < 2; ++n) {
    int const row = v + 4 * n;
    u32 y[16];
#pragma unroll
    for (int j = 0; j < 16; ++j) y[j] = j * 64 + lane < ntl * 16 ? L[L_LB + row * 1024 + j * 64 + lane] : 0u;
    top4of16(y);
    top16(k, y, L + L_SL + row * 16);
  }
  __syncthreads();
  if (k.tid < 32) std4(rsrc(sld(w.tk)), (u32)((k.wid * 32 + k.tid) * 16), (ll4(L + L_SL + k.tid * 4) & ~1u) | k.par);
  __syncthreads();
}
// row l = 1 .. 7: its 16 best tokens, the score of each after each of the previous row's 16, the best successor per predecessor
FI void dr_sel(K const &k, DraftW const &w, int l, int anchor, int site) {
  int const tid = k.tid, lane = k.lane, v = k.wave;
  u32 *const L = k.L;
  float *const F = Lf(k);
  constexpr int L_W = L_LB, L_TA = L_SL, L_ID = L_SL + 64, L_CV = L_ID + 64, L_CI = L_CV + 16, L_PI = L_CI + 16, L_HD = L_PI + 16, L_SS = L_HD + 128;
  {
    u32 o[4];
    u4 x[4];
#pragma unroll
    for (int n = 0; n < 4; ++n) o[n] = (u32)(((((tid >> 2) + 64 * n) * 8 + l) * 4 + (tid & 3)) * 16);
    poll(k, x, rsrc(sld(w.tk)), o, k.par, site);
    u32 y[16];
#pragma unroll
    for (int n = 0; n < 4; ++n) {
      sl4(L + L_W + (tid * 4 + n) * 4, x[n]);
#pragma unroll
      for (int e = 0; e < 4; ++e) y[n * 4 + e] = (x[n][e] & 0xfffff800u) | (u32)((63 - lane) << 4) | (u32)(15 - n * 4 - e);
    }
    top4of16(y);
    top16(k, y, L + L_TA + v * 16);
  }
  __syncthreads();
  if (v == 0) {
    u32 const m = L[L_TA + lane];
    int const td = (lane >> 4) * 64 + 63 - (int)((m >> 4) & 63u), sl = 15 - (int)(m & 15u);
    int const ix = 1023 - (int)((L[L_W + td * 16 + sl] >> 1) & 1023u), wd = (td >> 2) + 64 * (sl >> 2);
    L[L_ID + lane] = (u32)((wd + 256 * (ix >> 4)) * 16 + (ix & 15));
    u32 y = (m & 0xfffff800u) | (u32)(63 - lane);
#pragma unroll 1
    for (int i = 0; i < 16; ++i) {
      u32 const b = wave_umax(y);
      y = y == b ? 0u : y;
      if (lane == i) L[L_CI + i] = b;
    }
  }
  __syncthreads();
  if (tid < 16) {
    u32 const b = L[L_CI + tid], id = L[L_ID + 63 - (b & 63u)];
    F[L_CV + tid] = unkey(b & 0xfffff800u);
    std1(rsrc(sld(w.cnd)), (u32)((l * 16 + tid) * 4), (id << 1) | k.par);
    L[L_PI + tid] = (u32)anchor;
    L[L_TA + tid] = id;
  }
  __syncthreads();
  if (v == 0) {
    if (l > 1) {
      u32 const o[1] = {(u32)(((l - 1) * 4 + (lane & 3)) * 16)};
      u4 x[1];
      poll(k, x, rsrc(sld(w.cnd)), o, k.par, site + 1);
      if (lane < 4) sl4(L + L_PI + lane * 4, x[0] >> 1);
    }
    u32 const o[1] = {(u32)((((lane & 31) >> 1) * 16 + l * 2 + (lane & 1)) * 16)};  // [tile 16][t][2 quads]
    u4 x[1];
    poll(k, x, rsrc(sld(w.hid)), o, k.par, site + 2);
    if (lane < 32) sl4(L + L_HD + lane * 4, un4(x[0]));
  }
  __syncthreads();
  if (v == 0) {
    int const r = lane & 15, kg = lane >> 4;
    bf const *const pp = sld(w.pcb) + (long long)L[L_PI + r] * 256 + kg * 8, *const pc = sld(w.scb) + (long long)L[L_TA + r] * 256 + kg * 8;
    u4 a[8], b[8];
#pragma unroll
    for (int s = 0; s < 8; ++s) {
      a[s] = gld<u4>(pc + s * 32);
      b[s] = gld<u4>(pp + s * 32);
    }
    f4 acc = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
    for (int s = 0; s < 8; ++s) {
      u4 const h = ll4(L + L_HD + (s * 4 + kg) * 4);
      u4 y;
#pragma unroll
      for (int e = 0; e < 4; ++e) y[e] = pack2(lo(b[s][e]) * lo(h[e]), hi(b[s][e]) * hi(h[e]));
      acc = mfma(a[s], y, acc);
    }
    slf4(F + L_SS + (r * 4 + kg) * 4, acc + llf4(F + L_CV + kg * 4));  // [predecessor][candidate]
  }
  __syncthreads();
  if (tid < 16) {
    float m = -1e30f;
    int c = 0;
#pragma unroll 1
    for (int i = 0; i < 16; ++i) {
      float const x = F[L_SS + tid * 16 + i];
      c = x > m ? i : c;
      m = x > m ? x : m;
    }
    std1(rsrc(sld(w.nx)), (u32)((l * 16 + tid) * 4), (((L[L_TA + c] << 4) | (u32)c) << 1) | k.par);
  }
  __syncthreads();
}

// ---- absorb: the pass's 8 rows into the drafter's caches ----
FI void ab_fc(K const &k, DraftW const &w, u32 const *mb, int site) {  // feature f, up to 3 of the 128 output tiles
  int const f = k.wid % 5, i = k.wid / 5, n = f == 0 ? 52 : 51, ntl = i + 2 * n < 128 ? 3 : 2, lane = k.lane, v = k.wave;
  u8 const *const W = sld(w.fc);
  u4 x[3][4], kb[16];
  u32 sc[3];
#pragma unroll
  for (int s = 0; s < 3; ++s) ld4(x[s], sc[s], k, W + (u64)((s < ntl ? i + s * n : i) * 5 + f) * TB4, s < ntl);
  st_x(k, mb + (u64)(20 + 4 * f) * LWDS + O_XA, site);
  __syncthreads();
#pragma unroll
  for (int s = 0; s < 16; ++s) kb[s] = kb4(k, L_LB, s);
#pragma unroll
  for (int s = 0; s < 3; ++s) put_slot(k, s * 4 + v, run4(x[s], sc[s], kb));
  __syncthreads();
  if (v < ntl && !(lane & 8)) std4(rsrc(sld(w.fp)), (u32)(((((i + v * n) * 5 + f) * 8 + (lane & 7)) * 4 + (lane >> 4)) * 16), tf4(sum_slotl(k, v * 4, lane), k.par));
  __syncthreads();
}
FI void ab_th(K const &k, DraftW const &w, int site) {  // owner: sum of the 5 features' parts
  int const q = k.tid % 160;
  u32 const o[1] = {(u32)((k.wid * 160 + q) * 16)};
  u4 x[1];
  poll(k, x, rsrc(sld(w.fp)), o, k.par, site);
  sl4(k.L + L_SL + q * 4, un4(x[0]));
  __syncthreads();
  if (k.tid < 32) {
    float const *const p = Lf(k) + L_SL + k.tid * 4;
    f4 const s = (((llf4(p) + llf4(p + 128)) + llf4(p + 256)) + llf4(p + 384)) + llf4(p + 512);
    std2(rsrc(sld(w.th)), (u32)((k.wid * 32 + k.tid) * 8), u2{tbf(s[0], s[1], k.par), tbf(s[2], s[3], k.par)});
  }
  __syncthreads();
}
FI void ab_kv(K const &k, DraftW const &w, int P, int tl, int site) {  // tile [layer][k, v][head][16 dims]
  u4 wa[16];
  ld16(wa, k, sld(w.kv) + (u64)tl * 65536);
  dr_norm(k, sld(w.th), sld(w.hn), site);
  tile16<false>(k, wa);
  int const l = tl >> 5, isv = (tl >> 4) & 1;
  if (!isv) {
    pub16(k, sld(w.rk), l * 16 + (tl & 15), true);
  } else {
    if (k.wave == 0 && !(k.lane & 8)) {
      int const t = k.lane & 7;
      f4 const s = sum_slotl(k, 0, k.lane) * Lf(k)[L_RS + t];
      auto const r = rsrc(sld(w.l[l].V) + (tl & 15) * 16 * MAXP + P);
#pragma unroll
      for (int e = 0; e < 4; ++e) std16(r, (u32)((((k.lane >> 4) * 4 + e) * MAXP + t) * 2), pack2(s[e], 0.f));
      drain();
    }
    __syncthreads();
    if (k.tid == 0) std1(rsrc(sld(w.fl)), (u32)((l * 16 + (tl & 15)) * 4), k.par);
  }
}
FI void ab_key(K const &k, DraftW const &w, int P, int u, int site) {  // the 8 new keys of layer u / 2, head u % 2: norm, rotary
  int const l = u >> 1, hd = u & 1, q = k.tid & 127, tid = k.tid;
  float *const F = Lf(k);
  u32 const o[1] = {(u32)(((l * 16 + hd * 8) * 16 + q) * 16)};
  u4 x[1];
  poll(k, x, rsrc(sld(w.rk)), o, k.par, site);
  if (tid < 128) {
    float *const p = F + L_SL + ((q >> 1) & 7) * 132 + (q >> 4) * 16 + (q & 1) * 8;
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      u32 const y = x[0][e] & ~1u;
      p[2 * e] = lo(y);
      p[2 * e + 1] = hi(y);
    }
  }
  __syncthreads();
  auto const kc = rsrc(sld(w.l[l].K) + (hd * MAXP + P) * 128);
#pragma unroll 1
  for (int n = 0; n < 2; ++n) {
    int const t = k.wave + 4 * n;
    float o0, o1;
    norm_rope128(k, F + L_SL + t * 132, sld(w.l[l].kn), sld(w.rope), P + t, o0, o1);
    std16(kc, (u32)((t * 128 + k.lane) * 2), pack2(o0, 0.f));
    std16(kc, (u32)((t * 128 + 64 + k.lane) * 2), pack2(o1, 0.f));
  }
  drain();
  __syncthreads();
  if (tid == 0) std1(rsrc(sld(w.fl)), (u32)((80 + u) * 4), k.par);
  if (tid == 1 && u >= 8) std1(rsrc(sld(w.fl)), (u32)((82 + u) * 4), k.par);
}
FI void absorb(K const &k, DraftW const &w, u32 const *mb, int P) {
  ab_fc(fr(k), w, mb, 180);
  if (k.wid < 128) ab_th(fr(k), w, 181);
  if (k.wid < 160) ab_kv(fr(k), w, P, k.wid, 182);
  else if (k.wid < 170) ab_key(fr(k), w, P, k.wid - 160, 183);
  __syncthreads();
}

// ---- the drafter: k.par = parity of this draft ----
FI void drafter(K const &k0, DraftW const &w, int P0, int anchor) {
  K k = k0;
  u32 *const mb = sld(w.mb);
  bool const own = k.wid < 128, kp = k.rank >= 28, at = k.rank >= 16 && k.rank < 24;
  int const j = k.xcd + 8 * (k.rank - 28);
  if (own) {
    dr_emb(fr(k), anchor);
    dr_pub(fr(k), mb + DO_H1);
  }
#pragma unroll 1
  for (int i = 0; i < ND; ++i) {
    DLayerW const &q = w.l[i];
    u32 *const m = mb + i * DWDS;
    k.layer = 100 + i;
    {
      K const z = fr(k);
      u8 const *const wq = sld(q.qkv) + (z.xcd * 32 + z.rank) * 65536;
      u4 wa[16];
      ld16(wa, z, kp ? sld(q.ap) + j * 65536 : wq);
      dr_norm(z, m + DO_H1, sld(q.ln), 200);
      if (kp) {
        tile16<false>(z, wa);
        pub16(z, m + DO_Y1, j, true);
        ld16(wa, z, wq);
      }
      dr_xi(z, m + DO_Y1, sld(q.ab), 201);
      tile16<true>(z, wa);
      pub16(z, m + DO_Q, z.xcd * 32 + z.rank, false);
    }
    if (at) dr_attn(fr(k), q, sld(w.rope), m + DO_Q, m + DO_OA, P0, k.rank - 16, 202);
    if (own) {
      K const z = fr(k);
      u4 wa[16];
      ld16(wa, z, sld(q.o) + z.wid * 65536);
      st_x(z, m + DO_OA, 203);
      __syncthreads();
      tile16<false>(z, wa);
      if (z.wave == 0 && !(z.lane & 8)) slf4(Lf(z) + L_YL + ((z.lane & 7) * 4 + (z.lane >> 4)) * 4, sum_slotl(z, 0, z.lane));
      __syncthreads();
      dr_resid(fr(k), m + DO_Y1, sld(q.ab) + 2 * H, 204);
      dr_pub(fr(k), m + DO_H2);
    }
    {
      K const z = fr(k);
      u4 w3[3][4];
      u32 sc[3];
      auto gu = [&]() {
#pragma unroll
        for (int s = 0; s < 3; ++s) ld4(w3[s], sc[s], z, sld(q.gu) + (u64)(z.xcd * 96 + z.rank + 32 * s) * TB4, true);
      };
      if (kp) {
        u4 wa[16];
        ld16(wa, z, sld(q.mp) + j * 65536);
        dr_norm(z, m + DO_H2, sld(q.pn), 205);
        tile16<false>(z, wa);
        pub16(z, m + DO_Y2, j, true);
        gu();
      } else {
        gu();
        dr_norm(z, m + DO_H2, sld(q.pn), 205);
      }
      dr_xi(z, m + DO_Y2, sld(q.mb), 206);
      dr_gu(z, w3, sc, m + DO_MD);
    }
    dr_dn(fr(k), sld(q.dn), m + DO_MD, m + DO_DP, 207);
    if (own) {
      st_y(fr(k), m + DO_DP, 208);
      dr_resid(fr(k), m + DO_Y2, sld(q.mb) + 2 * H, 209);
      dr_pub(fr(k), m + DWDS + DO_H1);
    }
  }
  k.layer = 105;
  dr_lm(fr(k), w, k.rank == 16 || k.rank == 17 ? k.xcd + 8 * (k.rank - 16) : -1, 210);
  if (k.wid > 240 && k.wid < 248) dr_sel(fr(k), w, k.wid - 240, anchor, 211);
}
