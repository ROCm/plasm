// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// Qwen4-35B-A3B megakernel: one launch generates a whole answer (prompt in chunks of 8, then verify passes of 8 rows).
#include "qwen4_mega_draft.h"

constexpr int NTLM = V / 16, EOS_NG = 248044;
enum { F_DONE = 1, F_LOGITS = 2, F_DECODE = 4 };


// ---- pass descriptor (slot pass % 4): P, commits of the last pass, valid rows, flags, tokens [8], the two tokens before ----
FI void get_pd(K const &k, int pass) {
  u32 const par = (u32)(((pass >> 2) + 1) & 1);
  if (k.wave == 0) {
    u32 const o[1] = {(u32)(((pass & 3) * 4 + (k.tid & 3)) * 16)};
    u4 x[1];
    poll(k, x, rsrc(sld(k.A->pd)), o, par, 1);
    if (k.tid < 4) sl4(k.L + L_PD + k.tid * 4, x[0] >> 1);
  }
  __syncthreads();
}
FI void put_pd(K const &k, int pass, int const (&w)[16]) {  // one thread
  u32 const par = (u32)(((pass >> 2) + 1) & 1);
  auto const r = rsrc(sld(k.A->pd));
#pragma unroll
  for (int i = 0; i < 4; ++i)
    std4(r, (u32)(((pass & 3) * 4 + i) * 16), (u4{(u32)w[4 * i], (u32)w[4 * i + 1], (u32)w[4 * i + 2], (u32)w[4 * i + 3]} << 1) | par);
}

// ---- owners: embeddings of the rows into the four streams ----
FI void st_embed(K const &k) {
  if (k.tid < 64) {
    int const t = k.tid >> 3, i = (k.tid & 7) * 2, tok = (int)k.L[L_PD + 4 + t];
    u32 const w = gld<u32>(sld(k.A->emb) + (long long)tok * H + k.wid * 16 + i);
#pragma unroll
    for (int b = 0; b < 4; ++b) {
      float *const h = Lf(k) + L_HL + (t * 4 + b) * 16 + i;
      h[0] = lo(w);
      h[1] = hi(w);
    }
  }
  __syncthreads();
}
// ---- n-gram block, first half (all workgroups, start of the pass): table rows of the 8 tokens through kv_proj -> Z ----
FI void st_ple(K const &k, u32 *Z) {
  int const tid = k.tid, lane = k.lane, v = k.wave;
  Args const *const A = k.A;
  u32 *const L = k.L;
  if (tid < 128) {
    int const t = tid >> 4, g = tid & 15;
    auto tk = [&](int i) { return (long long)(i >= 0 ? L[L_PD + 4 + i] : L[L_PD + 11 - i]); };  // -1, -2: words 12, 13
    long long const a = tk(t), b = tk(t - 1), c = b == EOS_NG ? EOS_NG : tk(t - 2);
    long long const *const mu = sld(A->ngm);
    long long m = (long long)((u64)a * (u64)sld(mu[0])) ^ (long long)((u64)b * (u64)sld(mu[1]));
    if (g >= 8) m ^= (long long)((u64)c * (u64)sld(mu[2]));
    long long const sz = gld<long long>(sld(A->ngs) + g), of = gld<long long>(sld(A->ngo) + g);
    long long r = m % sz;
    if (r < 0) r += sz;
    L[L_SL + tid] = (u32)(r + of);
  }
  int const ntl = k.wid < 128 ? 3 : 2;
  auto const wr = rsrc(sld(A->ple) + ((u64)(k.wid * 4 + v) << 14));
  u4 wa[16];
#pragma unroll
  for (int s = 0; s < 16; ++s) wa[s] = ldw(wr, lane * 16, s << 10);
  __syncthreads();
  {
    int const c0 = tid >> 4, t = (tid >> 1) & 7, hf = tid & 1;
    u4 x[8];
#pragma unroll
    for (int i = 0; i < 8; ++i) {
      int const c = c0 + 16 * i;
      x[i] = gld<u4>(sld(A->tab) + (u64)L[L_SL + t * 16 + (c >> 3)] * 128 + ((c & 7) * 2 + hf) * 8);
    }
    int const un = (c0 >> 1) * 32 + ((c0 & 1) * 2 + hf) * 8 + t;
#pragma unroll
    for (int i = 0; i < 8; ++i) sl4(L + L_LB + (un + i * 256) * 4, x[i]);
  }
  __syncthreads();
  u4 kb[16];
#pragma unroll
  for (int s = 0; s < 16; ++s) kb[s] = lb(k, v * 16 + s);
#pragma unroll 1
  for (int i = 0; i < ntl; ++i) {
    f4 acc = f4{0.f, 0.f, 0.f, 0.f};
    u32 const o = i + 1 < ntl ? (u32)(lane * 16) : OOR;
#pragma unroll
    for (int s = 0; s < 16; ++s) {
      acc = mfma(wa[s], kb[s], acc);
      wa[s] = ldw(wr, o, (u32)((i + 1) << 24) + (s << 10));  // 256 tiles x 64 KB further
    }
    put_slot(k, i * 4 + v, acc);
  }
  __syncthreads();
  if (v < ntl && !(lane & 8)) {
    f4 const s = sum_slot(k, v * 4);
    std2(rsrc(Z), (u32)((((k.wid + 256 * v) * 8 + (lane & 7)) * 4 + (lane >> 4)) * 8), u2{tbf(s[0], s[1], k.par), tbf(s[2], s[3], k.par)});
  }
  __syncthreads();
}
// ---- n-gram block, second half (owners, before layer 1): gate, dilated conv over the last 9 rows, residual ----
FI void st_ple_add(K const &k, u32 const *Z, u32 *PS, int nc) {
  int const tid = k.tid, c = k.wid;
  Args const *const A = k.A;
  float *const F = Lf(k);
  constexpr int L_ZK = L_SL, L_NW = L_SL + 640, L_CW = L_NW + 192, L_PT = L_CW + 256, L_GG = L_PT + 1024, L_ZG = L_GG + 128;
  float old[3];
#pragma unroll
  for (int n = 0; n < 3; ++n) {
    int const i = tid + 256 * n;
    old[n] = i < 576 ? F[L_PH + nc * 64 + i] : 0.f;
  }
  int const zq = tid % 80;
  u32 const o[1] = {(u32)(((((zq < 64 ? (zq >> 4) * 128 : 512) + c) * 8 + ((zq >> 1) & 7)) * 2 + (zq & 1)) * 16)};
  u4 x[1];
  poll(k, x, rsrc(Z), o, k.par, 20);
  __syncthreads();
#pragma unroll
  for (int n = 0; n < 3; ++n) {
    int const i = tid + 256 * n;
    if (i < 576) F[L_PH + i] = old[n];
  }
  if (tid < 80) {
    float *const p = F + L_ZK + ((tid >> 4) * 8 + ((tid >> 1) & 7)) * 16 + (tid & 1) * 8;
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      u32 const w = x[0][e] & ~1u;
      p[2 * e] = lo(w);
      p[2 * e + 1] = hi(w);
    }
  }
  if (tid < 96) {
    int const kd = tid >> 5, q = tid & 31;
    bf const *const n = kd == 0 ? sld(A->plk) : kd == 1 ? sld(A->plq) : sld(A->plc);
    u32 const w = gld<u32>(n + (q >> 3) * H + c * 16 + (q & 7) * 2);
    F[L_NW + kd * 64 + q * 2] = 1.f + lo(w);
    F[L_NW + kd * 64 + q * 2 + 1] = 1.f + hi(w);
  }
  if (tid >= 128 && tid < 192) {
    int const q = tid - 128;
    u2 const w = gld<u2>(sld(A->plw) + ((q >> 4) * H + c * 16 + (q & 15)) * 4);
    slf4(F + L_CW + q * 4, f4{lo(w[0]), hi(w[0]), lo(w[1]), hi(w[1])});
  }
  __syncthreads();
  int const i = tid & 15;
#pragma unroll
  for (int n = 0; n < 2; ++n) {
    int const tb = (tid >> 4) + 16 * n, t = tb >> 2, b = tb & 3;
    float const kz = F[L_ZK + (b * 8 + t) * 16 + i], h = F[L_HL + tb * 16 + i], vz = F[L_ZK + (32 + t) * 16 + i];
    float const sk = row_sum(kz * kz), sq = row_sum(h * h), sv = row_sum(vz * vz);
    float const kq = row_sum(kz * F[L_NW + b * 16 + i] * h * F[L_NW + 64 + b * 16 + i]);
    if (i == 0) std4(rsrc(PS), (u32)((c * 32 + tb) * 16), tf4(f4{sk, sq, kq, sv}, k.par));
  }
  f4 s = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll 1
  for (int n = 0; n < 2; ++n) {
    u32 oo[8];
    u4 y[8];
#pragma unroll
    for (int e = 0; e < 8; ++e) oo[e] = (u32)((((tid >> 5) + 8 * (n * 8 + e)) * 32 + (tid & 31)) * 16);
    poll(k, y, rsrc(PS), oo, k.par, 21);
#pragma unroll
    for (int e = 0; e < 8; ++e) s += __builtin_bit_cast(f4, un4(y[e]));
  }
  slf4(F + L_PT + tid * 4, s);
  __syncthreads();
  if (tid < 32) {
    f4 r = llf4(F + L_PT + tid * 4);
#pragma unroll
    for (int e = 1; e < 8; ++e) r += llf4(F + L_PT + (e * 32 + tid) * 4);
    float const d = rb(r[2] * rsq(r[0] * (1.f / H) + EPS) * rsq(r[1] * (1.f / H) + EPS) * 0.022097086912079608f);
    float const mg = rb(sqrtf(fmaxf(fabsf(d), 1e-6f)));
    float const g = rb(sg(d > 0.f ? mg : d < 0.f ? -mg : 0.f));
    F[L_GG + tid * 2] = g;
    F[L_GG + tid * 2 + 1] = rsq(g * g * r[3] * (1.f / H) + EPS);
  }
  __syncthreads();
#pragma unroll
  for (int n = 0; n < 2; ++n) {
    int const tb = (tid >> 4) + 16 * n, t = tb >> 2, b = tb & 3;
    float const gd = rb(F[L_GG + tb * 2] * F[L_ZK + (32 + t) * 16 + i]);
    F[L_ZG + tb * 16 + i] = gd;
    F[L_PH + (9 + t) * 64 + b * 16 + i] = rb(gd * F[L_GG + tb * 2 + 1] * F[L_NW + 128 + b * 16 + i]);
  }
  __syncthreads();
#pragma unroll
  for (int n = 0; n < 2; ++n) {
    int const tb = (tid >> 4) + 16 * n, t = tb >> 2, q = (tb & 3) * 16 + i;
    f4 const w = llf4(F + L_CW + q * 4);
    float a = 0.f;
#pragma unroll
    for (int e = 0; e < 4; ++e) a = fmaf(w[e], F[L_PH + (t + 3 * e) * 64 + q], a);
    a = rb(a);
    a = rb(a * sg(a));
    F[L_HL + tb * 16 + i] = rb(F[L_HL + tb * 16 + i] + rb(F[L_ZG + tb * 16 + i] + a));
  }
  __syncthreads();
}

// ---- LM head (MXFP8): every workgroup's best (logit, token) per row -> KEYS. Four tiles in flight, two tiles per exchange of sums ----
FI void st_lm(K const &k, u32 const *X, u32 *KEYS, u32 lpar) {
  int const lane = k.lane, v = k.wave, r = lane & 15, ntl = (NTLM - k.wid + 255) >> 8;
  bool const lo8 = r < 8;
  float *const F = Lf(k);
  auto const wr = rsrc(sld(k.A->lm8));
  u4 w[4][8];
  u2 sc[4];
  auto ld = [&](int n, int i) {
    bool const on = i < ntl;
    u32 const b = on ? (u32)((k.wid + 256 * i) * 4 + v) * (u32)WT8 : 0u, vo = on ? (u32)(lane * 16) : OOR;
#pragma unroll
    for (int s = 0; s < 8; ++s) w[n][s] = ldw(wr, vo, b + (u32)(s << 10));
    sc[n] = ldw2(wr, on ? (u32)(lane * 8) : OOR, b + 8192u);
  };
#pragma unroll
  for (int n = 0; n < 4; ++n) ld(n, n);
  u32 o[8];
  u4 x[8];
#pragma unroll
  for (int s = 0; s < 8; ++s) o[s] = x8off(k, s);
  poll(k, x, rsrc(X), o, k.par, 30);
#pragma unroll
  for (int s = 0; s < 8; ++s) x[s] = un4(x[s]);
  float bv = -__builtin_huge_valf();
  u32 bi = 0u;
  auto run = [&](int n, f4 (&a)[2]) {
    a[0] = a[1] = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
    for (int s = 0; s < 8; ++s) {
      float const f = asf(((sc[n][s >> 2] >> (8 * (s & 3))) & 0xffu) << 23);
      a[0] = mfma(fp8x8(w[n][s][0], w[n][s][1], f), x[s], a[0]);
      a[1] = mfma(fp8x8(w[n][s][2], w[n][s][3], f), x[s], a[1]);
    }
  };
#pragma unroll 1
  for (int i = 0; i < ntl; i += 4) {
#pragma unroll
    for (int p = 0; p < 2; ++p)
      if (i + 2 * p < ntl) {
        f4 a[2], b[2];
        run(2 * p, a);
        ld(2 * p, i + 2 * p + 4);
        run(2 * p + 1, b);
        ld(2 * p + 1, i + 2 * p + 5);
        int const q = ((i >> 1) + p) & 3;
        put_slot(k, q * 4 + v, join8x2(lo8, a[0], a[1], b[0], b[1]));
        __syncthreads();
        if (q == v) {  // before these slots are written again, four more synchronizations pass
          f4 const s = sum_slot(k, v * 4);
          int const tl = i + 2 * p + (r >> 3);
          u32 const id = (u32)((k.wid + 256 * tl) * 16 + (lane >> 4) * 4);
#pragma unroll
          for (int e = 0; e < 4; ++e) {
            bool const g = s[e] > bv && tl < ntl;
            bv = g ? s[e] : bv;
            bi = g ? id + e : bi;
          }
        }
      }
  }
  F[L_SL + (v * 64 + lane) * 2 + 4096] = bv;
  k.L[L_SL + (v * 64 + lane) * 2 + 4097] = bi;
  __syncthreads();
  if (k.tid < 8) {
    float b = -__builtin_huge_valf();
    u32 id = 0u;
#pragma unroll 1
    for (int q = 0; q < 32; ++q) {
      int const n = q * 8 + k.tid;
      float const f = F[L_SL + n * 2 + 4096];
      u32 const y = k.L[L_SL + n * 2 + 4097];
      if (f > b || (f == b && y < id)) {
        b = f;
        id = y;
      }
    }
    std4(rsrc(KEYS), (u32)((k.wid * 8 + k.tid) * 16), u4{tf(b, lpar), (id << 1) | lpar, lpar, lpar});
  }
  __syncthreads();
}
// the best token of each row over all workgroups -> L_SL + 512 .. [8] (one workgroup)
FI void st_best(K const &k, u32 const *KEYS, u32 lpar) {
  float *const F = Lf(k);
  u32 o[8];
  u4 x[8];
#pragma unroll
  for (int i = 0; i < 8; ++i) o[i] = (u32)((((k.tid >> 3) + 32 * i) * 8 + (k.tid & 7)) * 16);
  poll(k, x, rsrc(KEYS), o, lpar, 40);
  float b = -__builtin_huge_valf();
  u32 id = 0u;
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    float const f = uf(x[i][0]);
    u32 const y = x[i][1] >> 1;
    if (f > b || (f == b && y < id)) {
      b = f;
      id = y;
    }
  }
  F[L_SL + k.tid * 2] = b;
  k.L[L_SL + k.tid * 2 + 1] = id;
  __syncthreads();
  if (k.tid < 8) {
    b = -__builtin_huge_valf();
    id = 0u;
#pragma unroll 1
    for (int q = 0; q < 32; ++q) {
      float const f = F[L_SL + (q * 8 + k.tid) * 2];
      u32 const y = k.L[L_SL + (q * 8 + k.tid) * 2 + 1];
      if (f > b || (f == b && y < id)) {
        b = f;
        id = y;
      }
    }
    k.L[L_SL + 512 + k.tid] = id;
  }
  __syncthreads();
}

// ---- one workgroup decides what the next pass runs (thread 0) ----
struct Ctl {
  int ngen, npass, stop;
};
FI int tok_at(K const &k, int q, int L) {  // token at position q (positions before the start: end of text)
  if (q < 0) return EOS_NG;
  return q < L ? gld<int>(sld(k.A->prompt) + q) : gld<int>(sld(k.A->out) + 16 + q - L);
}
FI void next_prompt(K const &k, int pass, int P, int nc) {
  Args const *const A = k.A;
  int const L = sld(A->nprompt), nv = L - P < T ? L - P : T;
  int w[16];
  w[0] = P;
  w[1] = nc;
  w[2] = nv;
  w[3] = P + nv == L ? F_LOGITS : 0;
#pragma unroll 1
  for (int i = 0; i < T; ++i) w[4 + i] = tok_at(k, i < nv ? P + i : L - 1, L);
  w[12] = tok_at(k, P - 1, L);
  w[13] = tok_at(k, P - 2, L);
  w[14] = w[15] = 0;
  put_pd(k, pass, w);
}
FI void next_decode(K const &k, int pass, Ctl &ct, DraftW const *dw, u32 lpar) {
  Args const *const A = k.A;
  u32 const *const L = k.L;
  int const Lp = sld(A->nprompt), cap = sld(A->cap), P = (int)L[L_PD], nv = (int)L[L_PD + 2], fl = (int)L[L_PD + 3];
  int AS1 *const out = (int AS1 *)sld(A->out);
  int AS1 *const ho = (int AS1 *)sld(A->hout);
  int m = 0, first = nv - 1;
  bool const tf = sld(A->dbg) & 1;
  if (fl & F_DECODE) {
    first = 0;
    while (m + 1 < nv && L[L_PD + 4 + m + 1] == L[L_SL + 512 + m]) ++m;
    if (tf) m = nv - 1;
  }
  int w[16], done = 0, ng = ct.ngen;
  for (int i = 0; i <= m && !done; ++i) {
    int tk = (int)L[L_SL + 512 + first + i];
    if (tf) {  // test: follow the given text, log the kernel's own choice
      out[4096 + ng] = tk;
      tk = gld<int>(sld(A->oracle) + ng);
    }
    out[16 + ng] = tk;
    if (ho) __hip_atomic_store(ho + ng, tk + 1, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_SYSTEM);  // the host polls the tokens themselves
    ++ng;
    done = tk == sld(A->stop1) || tk == sld(A->stop2) || ng >= cap;
  }
  ct.ngen = ng;
  ct.npass += 1;
  int const nc = fl & F_DECODE ? m + 1 : nv;
  w[0] = P + nc;
  w[1] = nc;
  w[2] = cap - ng < T ? (cap - ng > 0 ? cap - ng : 1) : T;
  w[3] = done ? F_DONE : F_LOGITS | F_DECODE;
  w[4] = out[16 + ng - 1];
  int const no = sld(A->noracle), cr = sld(A->corrupt);
#pragma unroll 1
  for (int i = 1; i < T; ++i) {
    int const q = ng + i - 1;
    int tk = q < no ? gld<int>(sld(A->oracle) + q) : 0;
    if (cr > 0 && q % cr == cr - 1) tk = (tk + 1) % V;
    w[4 + i] = tk;
  }
  w[12] = tok_at(k, P + nc - 1, Lp);
  w[13] = tok_at(k, P + nc - 2, Lp);
  w[14] = w[15] = 0;
  drain();
  if (dw) {  // everybody drafts from here; the descriptor follows with the drafts
#pragma unroll
    for (int i = 0; i < 16; ++i) k.L[L_CT + i] = (u32)w[i];
    std4(rsrc(sld(dw->dec)), 0u, (u4{(u32)w[0], (u32)w[1], (u32)w[4], (u32)w[3]} << 1) | lpar);
    if (!done) return;
  }
  put_pd(k, pass, w);
}
// ---- drafter: the decision everybody waits for, the absorbed rows' flags, the walk through the pair scores ----
FI void get_dec(K const &k, DraftW const &w) {
  if (k.wave == 0) {
    u32 const o[1] = {0u};
    u4 x[1];
    poll(k, x, rsrc(sld(w.dec)), o, k.par, 60);
    if (k.tid == 0) sl4(k.L + L_PD + 16, x[0] >> 1);
  }
  __syncthreads();
}
FI void ab_wait(K const &k, DraftW const &w) {
  if (k.wave == 0) {
    u32 const o[1] = {(u32)((k.tid % 23) * 16)};
    u4 x[1];
    poll(k, x, rsrc(sld(w.fl)), o, k.par, 61);
  }
  __syncthreads();
}
FI void walk(K const &k, DraftW const &w, int pass) {
  if (k.wave == 0) {
    int const q = 4 + k.tid % 28;  // rows 1 .. 7
    u32 const o[1] = {(u32)(q * 16)};
    u4 x[1];
    poll(k, x, rsrc(sld(w.nx)), o, k.par, 62);
    sl4(k.L + L_SL + q * 4, x[0] >> 1);
  }
  __syncthreads();
  if (k.tid == 0) {
    int d[16], p = 0;
#pragma unroll
    for (int i = 0; i < 16; ++i) d[i] = (int)k.L[L_CT + i];
#pragma unroll
    for (int l = 1; l < T; ++l) {
      u32 const x = k.L[L_SL + l * 16 + p];
      d[4 + l] = (int)(x >> 4);
      p = (int)(x & 15u);
    }
    put_pd(k, pass, d);
  }
  __syncthreads();
}

extern "C" __global__ __attribute__((amdgpu_flat_work_group_size(256, 256), amdgpu_waves_per_eu(1, 1))) void qwen4_mega(Args const *Ap) {
  __shared__ __align__(16) u32 Lm[LDSW];
  Args const *const A = Ap;
  K k;
  asm volatile("" : : : "a255");  // the kernel owns all 256 accumulation registers (qwen4_mega_layer.h: la4 ..)
  k.A = A;
  k.L = Lm;
  k.tid = (int)threadIdx.x;
  k.lane = k.tid & 63;
  k.wave = __builtin_amdgcn_readfirstlane(k.tid >> 6);
  k.xcd = (int)(__builtin_amdgcn_s_getreg((3 << 11) | 20) & 7u);
  k.pass = k.layer = 0;
  k.par = 0u;
  u64 const lim = (u64)sld(A->limit);
  k.dl = clk() + lim;
  for (int i = k.tid; i < 2048; i += 256) Lm[i] = 0u;
  __syncthreads();
  if (k.tid == 0) Lm[0] = __hip_atomic_fetch_add((AS1 u32 *)(sld(A->cnt) + k.xcd), 1u, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT);
  __syncthreads();
  k.rank = __builtin_amdgcn_readfirstlane((int)Lm[0]);
  __syncthreads();
  if (k.tid == 0) Lm[0] = 0u;
  __syncthreads();
  if (k.rank > 31) {
    if (k.tid == 0) sld(A->err)[3] = 0xdead0000u | (u32)k.xcd;
    return;
  }
  k.wid = k.xcd + 8 * k.rank;
  bool const own = k.wid < 128, ctl = k.wid == 255;
  int const dtask = k.wid - 128;                                // mixer down tasks 0 .. 67, router tiles 68 .. 84
  bool const dn = dtask >= 0 && dtask < 68, rt = dtask >= 68 && dtask < 85, sh = k.wid >= 224;
  u32 *const mb = reinterpret_cast<u32 *>(sld(A->arena));
  Ctl ct{0, 0, 0};
  DraftW const *const dw = reinterpret_cast<DraftW const *>(sld(A->dw));  // null: rows from the oracle
  int nlm = 0;
  u64 t0 = 0ull, t1 = 0ull, t2 = 0ull;
  auto stamp = [&](int pass, int P, int nc, int fl) {
    if (ctl && k.tid == 0) {
      u64 AS1 *const tl = (u64 AS1 *)sld(A->tl) + pass * 8;
      tl[0] = t0;
      tl[1] = t1;
      tl[2] = clk();
      tl[3] = (u64)(u32)P | ((u64)(u32)nc << 32) | ((u64)(u32)fl << 48);
      tl[4] = t2;
    }
  };
  int const maxpass = sld(A->maxpass);
#pragma unroll 1
  for (int pass = 0; pass < maxpass; ++pass) {
    k.pass = pass;
    k.layer = -1;
    k.par = (u32)((pass + 1) & 1);
    k.dl = clk() + lim;
    get_pd(fr(k), pass);
    if (ctl) t0 = clk();
    int const P = __builtin_amdgcn_readfirstlane((int)Lm[L_PD]), nc = __builtin_amdgcn_readfirstlane((int)Lm[L_PD + 1]);
    int const nv = __builtin_amdgcn_readfirstlane((int)Lm[L_PD + 2]), fl = __builtin_amdgcn_readfirstlane((int)Lm[L_PD + 3]);
    if (fl & F_DONE) break;
    if (ctl && !(fl & F_LOGITS) && k.tid == 0) next_prompt(k, pass + 1, P + nv, nv);
    st_ple(fr(k), sld(A->z));
    if (own) {
      st_embed(fr(k));
      pub_h(fr(k), mb + O_HA);
    }
    // the input projections' weights come ahead, in the gaps where a workgroup has nothing urgent to load or store: the first tile
    // during the layer before (state update, attention merge), the second behind that layer's output projection, the third at the
    // layer's start: owners take it once the mixer's sums are in, the mixer's down tasks once their sums are out
    if (dn || own) pf_ip<0, 2>(fr(k), A->lw[0], false);
    else pf_ip<0, 3>(fr(k), A->lw[0], false);
#pragma unroll 1
    for (int l = 0; l < NL; ++l) {
      LayerW const &w = A->lw[l];
      u32 *const m = mb + (u64)l * LWDS;
      bool const full = (l & 3) == 3;
      k.layer = l;
      CoreIn ci;
      float cs[8];
      auto ahead = [&]() {  // the first tile of the next layer's input projection
        if (l + 1 < NL) pf_ip<0, 1>(fr(k), A->lw[l + 1], (l & 3) == 2);
      };
      auto ahead1 = [&]() {  // the second
        if (l + 1 < NL) pf_ip<1, 2>(fr(k), A->lw[l + 1], (l & 3) == 2);
      };
      if (dn) {
        st_down<false>(fr(k), w.a, m + O_HA, m + O_DA, dtask, 100);
        pf_ip<2, 3>(fr(k), w, full);
      }
      if (!full) core_pre(fr(k), w, nc, ci);
      if (own) st_up<false>(fr(k), w.a, m + O_DA, m + O_XA, [&]() { pf_ip<2, 3>(fr(k), w, full); }, 101);
      st_ip(fr(k), w, m + O_XA, m + O_IP, full, [&]() {
        if (!full) core_commit(fr(k), w, ci, nc, cs);
      }, 102);
      if (full) {
        u32 *const ap = sld(A->ap) + (u64)(l >> 2) * (256 * APW) + k.xcd * (32 * APW);
        st_attn(fr(k), w, m + O_IP, ap + k.rank * APW, P, ahead, 103);
        st_merge(fr(k), m + O_IP, ap, m + O_OG, ahead, 104);
      } else {
        st_core(fr(k), w, ci, cs, m + O_IP, m + O_SQ, m + O_OG, ahead, 106);
      }
      st_out(fr(k), w, m + O_SQ, m + O_OG, m + O_OP, full, 108);
      if (own) st_yadd(fr(k), m + O_OP, m + O_HM, 109);
      if (dn) st_down<true>(fr(k), w.m, m + O_HM, m + O_DM, dtask, 110);
      ahead1();
      if (own) st_up<true>(fr(k), w.m, m + O_DM, m + O_XM, []() {}, 111);
      if (sh) st_sgu(fr(k), w, m + O_XM, m + O_MD, k.wid - 224, 112);
      else if (rt) st_router(fr(k), w, m + O_XM, m + O_RL, dtask - 68, 113);
      u4 kb[8];
      xmoe(fr(k), m + O_XM, kb, 114);
      int const U = st_route(fr(k), m + O_RL, 115);
      st_moe(fr(k), w, kb, m + O_MD, m + O_DP, m + LWDS + O_HA, U, l == 0, 116);
      if (own && l == 0) {
        st_add(fr(k));
        st_ple_add(fr(k), sld(A->z), sld(A->ps), nc);
        pub_h(fr(k), m + LWDS + O_HA);
      }
      if (l + 1 < NL && !own && !dn) pf_ip<2, 3>(fr(k), A->lw[l + 1], (l & 3) == 2);
    }
    k.layer = NL;
    {
      u32 *const m = mb + (u64)NL * LWDS;
      if (dn) st_down<true>(fr(k), A->mix, m + O_HA, m + O_DA, dtask, 120);
      if (own) st_up<true>(fr(k), A->mix, m + O_DA, m + O_XA, []() {}, 121);
      if (ctl) t1 = clk();
      if (dw) absorb(k, *dw, mb, P);
      if (fl & F_LOGITS) {
        u32 const lpar = (u32)((++nlm) & 1);
        st_lm(fr(k), m + O_XA, sld(A->keys), lpar);
        if (ctl) {
          st_best(fr(k), sld(A->keys), lpar);
          if (dw) ab_wait(fr(k), *dw);
          if (k.tid == 0) next_decode(k, pass + 1, ct, dw, lpar);
          t2 = clk();
        }
        if (dw) {
          K q = k;
          q.par = lpar;
          get_dec(fr(q), *dw);
          int const P1 = __builtin_amdgcn_readfirstlane((int)Lm[L_PD + 16]), an = __builtin_amdgcn_readfirstlane((int)Lm[L_PD + 18]);
          if (__builtin_amdgcn_readfirstlane((int)Lm[L_PD + 19]) & F_DONE) {
            stamp(pass, P, nc, fl);
            k.pass = pass + 1;
            break;
          }
          drafter(q, *dw, P1, an);
          if (ctl) walk(fr(q), *dw, pass + 1);
        }
      }
    }
    stamp(pass, P, nc, fl);
  }
  if (ctl && k.tid == 0) {
    int AS1 *const out = (int AS1 *)sld(A->out);
    out[0] = ct.ngen;
    out[1] = ct.npass;
    out[2] = k.pass;
  }
}
