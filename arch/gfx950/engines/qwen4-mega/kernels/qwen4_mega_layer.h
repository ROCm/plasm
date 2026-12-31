// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// Qwen4-35B-A3B decoder layers for one persistent launch on an MI355X in SPX: 256 workgroups of 256 threads (4 waves),
// one per compute unit, stay resident; every stage is a fixed list of tasks and a workgroup walks the stages in order.
// Workgroups hand values over through self-validating mailboxes (qwen4_mega_util.h): no grid barrier anywhere.
//
// A pass runs T = 8 token rows (a verify block, or 8 prompt tokens). Who does what (wid = xcd + 8 rank):
//   owners   wid < 128: column tile c = wid (16 of the 2048 hidden columns). They keep the residual streams of their
//            columns in workgroup memory for the whole launch, run the mixers' up projections and every residual add.
//   down     wid 128 .. 195: the mixers' down projections (16-row tile j, stream b).
//   router   wid 196 .. 212.     All 256: input projections, state update / attention, output projection, experts.
#pragma once
#include <type_traits>
#include <utility>
#include "qwen4_mega_util.h"

constexpr int H = 2048, HC = 4, NL = 40, T = 8, NWG = 256, NT = 256, V = 248320, MAXP = 2048 + 64;
constexpr float EPS = 1e-6f;

// ---- mailbox regions of a layer (words) ----
constexpr int O_HA = 0;               // residual streams before the attention mix [b 4][c 128][t][8]
constexpr int O_DA = O_HA + 32768;    // its down partials [j 17][b 4][t][8]: bf16; j = 16: 4 injection partials, rstd in fp32
constexpr int O_XA = O_DA + 4352;     // block input [c][t][8]
constexpr int O_IP = O_XA + 8192;     // input projection outputs [xcd][tile 104][t][8]
constexpr int O_SQ = O_IP + 53248;    // state update: sums of squares [xcd][task 32][wave 4][t]
constexpr int O_OG = O_SQ + 8192;     // gated outputs [xcd][task 32][t][8] (state layers: before the head's rms scale)
constexpr int O_OP = O_OG + 16384;    // output projection partials [c][xcd][t][16]
constexpr int O_HM = O_OP + 131072;   // the same for the MLP half
constexpr int O_DM = O_HM + 32768;
constexpr int O_XM = O_DM + 4352;
constexpr int O_RL = O_XM + 8192;     // router logits [17][t][16]
constexpr int O_MD = O_RL + 2304;     // expert activations [pair 72][32][8] (pair = t * 8 + rank; 64 + t: shared expert)
constexpr int O_DP = O_MD + 18432;    // second halves of the expert sums [c][t][16]
constexpr int LWDS = 337920;          // stride of a layer
static_assert(O_DP + 16384 <= LWDS, "layer mailbox");
constexpr int APW = 4160;             // attention partials of a workgroup: [q 16][16 pieces][16], then [q][2]

// ---- weights ----
struct HcW {
  u8 const *down;   // [j 17][b 4][64 K steps] KB
  u8 const *up;     // [c 128][b 4][8] KB
  bf const *norm;   // [4][2048]
};
struct LayerW {
  HcW a, m;
  u8 const *ip;      // [wid][tile 3][wave 4][16] KB
  u8 const *ba;      // [xcd][wave 4][16] KB: b / a tile
  u8 const *o;       // [xcd][rank][wave 4][16] KB
  u8 const *rt;      // [17][wave 4][16] KB
  u8 const *gu;      // routed experts, gate / up pairs: GUS bytes per (expert, pair 32)
  u8 const *dn;      // routed experts, down: [expert][tile 128][8 chunks of 64 inputs]: 512 B of values, 64 scale bytes
  u8 const *sgu;     // shared expert [32][wave 4][2][16] KB
  u8 const *sdn;     // shared expert [128][16] KB
  bf const *cw;      // conv weights [1024 groups of 8 channels][4 taps][8]
  float const *na, *dt, *nw;
  bf const *qn, *kn; // [256]
  float *S;          // [32][128][128], as of the last committed row of the pass before the last
  u8 *sv;            // two copies of the last pass's rows (SV_*)
  bf *kc, *vc;       // [2][MAXP][256], [2][256][MAXP]
  u8 const *ip8;     // MXFP8 [wid][tile 3][wave 4][WT8]: input projections
  u8 const *o8;      // MXFP8 [xcd][rank][wave 4][WT8]: output projection, inputs 512 xcd .., outputs c = rank + 32 wave
  u8 const *bax;     // bf16 [xcd][wave 4][8 rec][2] KB: b / a tile, inputs in the MXFP8 tiles' order
};
constexpr int WT8 = 8704;  // a wave's part of an MXFP8 tile: 8 records of 64 inputs, [lane][16 values]; 8 scale bytes a lane
constexpr int GUS = 34816, DNS = 4608;  // bytes of a gate / up pair and of a down tile
constexpr int SV_CW = 0, SV_KN = 196608, SV_DV = SV_KN + 65536, SV_B = 409600;  // conv windows, keys, deltas; bytes a copy

struct Args {
  LayerW lw[NL];
  HcW mix;                       // the final mixer
  u8 *arena;                     // mailboxes: [NL + 1][LWDS] words, then the regions below
  u32 *ap, *z, *ps, *keys, *pd;  // [10][256][APW], [640][t][8], [128][32][4], [256][8][4], [4][16]
  bf const *emb;                 // [V][2048]
  u8 const *lm;                  // [15520][wave 4][16] KB
  u8 const *ple;                 // [640][wave 4][16] KB
  bf const *plk, *plq, *plc;     // norms [4][2048]
  bf const *plw;                 // conv [4][2048][4 taps]
  bf const *tab;                 // n-gram table [rows][128]
  long long const *ngm, *ngs, *ngo;  // hash multipliers [3], table sizes [16], offsets [16]
  float const *rope;             // [MAXP][32][2] cos, sin
  u32 *err;                      // [1024][4]
  u32 *cnt;                      // [8] workgroups per XCD
  int const *prompt, *oracle;
  int *out;                      // [cap + 16]
  u64 *tl;                       // [passes][8]
  u32 *prof;                     // [wid][events] or null
  u8 const *dw;                  // DraftW (qwen4_mega_draft.h) or null
  int *hout;                     // tokens + 1 in host memory, zeroed by the host, or null
  u8 const *lm8;                 // LM head, MXFP8 [15520][wave 4][WT8]
  int nprompt, cap, noracle, maxpass, stop1, stop2, corrupt, dbg;
  long long limit;               // 100 MHz ticks until a waiting workgroup gives up
};

// ---- workgroup memory (words) ----
constexpr int L_HL = 0, L_GATE = 512, L_RR = 544, L_INJ = 576, L_YL = 704, L_PD = 832, L_PH = 864;  // whole launch
constexpr int L_RED = 1984, L_PR = 2048;                                                           // small sums; [b][t][4][4]
constexpr int L_LB = 4096, L_SL = 12288;  // staged activations (32 KB); MFMA sums per wave: slot = 64 lanes x 4
constexpr int L_TI = 30720, L_TW = 30784, L_MK = 30848, L_SE = 30880, L_RK = 30944, L_RQ = 31456, L_WT = 31968, LDSW = 32512;
constexpr int L_QK = L_LB, L_KP = L_LB + 2048, L_DV = L_KP + 1024, L_GP = L_DV + 128, L_VL = L_GP + 8, L_ZL = L_VL + 128, L_BA = L_ZL + 128,
              L_SC = L_BA + 64;

struct K {
  int tid, lane, wave, wid, xcd, rank;
  u32 par;
  u32 *L;
  Args const *A;
  u64 dl;
  int pass, layer;
};
// the same thread behind an opaque move, so that a stage's lane arithmetic stays inside the layer loop
FI K fr(K const &k) {
  K r = k;
  int t, w = k.wave;
  asm volatile("v_mov_b32 %0, %1" : "=v"(t) : "v"(k.tid));
  asm volatile("" : "+s"(w));
  r.tid = t;
  r.lane = t & 63;
  r.wave = w;
  return r;
}
// fused multiply-add of a vector by a scalar. The build turns automatic contraction off: for a b + c d the compiler may fuse either
// product and picks differently in different copies of the same code, so a row's bits would depend on its place in the pass
FI f4 ma4(f4 a, float b, f4 c) { return f4{fmaf(a[0], b, c[0]), fmaf(a[1], b, c[1]), fmaf(a[2], b, c[2]), fmaf(a[3], b, c[3])}; }
template <class X>
FI X gld(void const *p) { return *(X AS1 const *)p; }
FI float *Lf(K const &k) { return reinterpret_cast<float *>(k.L); }
FI void sl4(u32 *p, u4 v) { *reinterpret_cast<u4 *>(p) = v; }
FI u4 ll4(u32 const *p) { return *reinterpret_cast<u4 const *>(p); }
FI void slf4(float *p, f4 v) { *reinterpret_cast<f4 *>(p) = v; }
FI f4 llf4(float const *p) { return *reinterpret_cast<f4 const *>(p); }
FI u4 lb(K const &k, int s) { return ll4(k.L + L_LB + (s * 32 + (k.lane >> 4) * 8 + (k.lane & 7)) * 4); }  // MFMA B operand: row lane % 8, inputs 32 s + 8 kg ..
FI void put_slot(K const &k, int slot, f4 v) { slf4(Lf(k) + L_SL + (slot * 64 + k.lane) * 4, v); }
FI f4 sum_slot(K const &k, int s0) {  // the four waves' parts of a tile
  float const *const p = Lf(k) + L_SL + k.lane * 4;
  f4 r = llf4(p + s0 * 256);
  r += llf4(p + (s0 + 1) * 256);
  r += llf4(p + (s0 + 2) * 256);
  r += llf4(p + (s0 + 3) * 256);
  return r;
}

FI void die(K const &k, int site) {
  u32 *const e = sld(k.A->err) + (k.wid * 4 + k.wave) * 4;
  e[0] = 0x80000000u | (u32)site;
  e[1] = (u32)k.layer;
  e[2] = (u32)k.pass;
  e[3] = k.par;
  asm volatile("s_waitcnt vmcnt(0)" ::: "memory");
  __builtin_amdgcn_endpgm();
}
#define POLLNAP() __builtin_amdgcn_s_sleep(0)
constexpr int AT0 = 90;   // our accumulation registers from here on: tiles 0 and 1 of the next layer's input projection (loaded a layer ahead)
constexpr int AT1 = 124;
constexpr int ADN = 158;  // down weights of 32 experts, groups of 8: [16 value dwords][8 scales]; outside the expert stage: tile 2 of the
                          // input projection, then the output projection's tile
constexpr int AP0 = 192;  // two requests of 8 quads, from the state update's convolution to the expert stage
constexpr int ACV = 200;  // conv windows and weights of the state update: y [3], yb [3], ca [4], cb [4] quads
constexpr int RT(int t) { return t == 0 ? AT0 : t == 1 ? AT1 : ADN; }
// ---- loads into accumulation registers: fixed ones from a90 up, which the inline assembly manages by number (finish_inline_asm.py checks
// that the rest of the code stays below). Loads return in order: once a load issued after them is back, they are too
template <int... I, class F>
FI void fe_(std::integer_sequence<int, I...>, F &&f) { (f(std::integral_constant<int, I>{}), ...); }
template <int N, class F>
FI void feach(F &&f) { fe_(std::make_integer_sequence<int, N>{}, f); }
FI u4 desc(void const *p) {
  u64 const u = (u64)p;
  return u4{(u32)__builtin_amdgcn_readfirstlane((int)(u32)u), (u32)__builtin_amdgcn_readfirstlane((int)(u32)(u >> 32)) & 0xffffu, 0x7ff00000u, 0x00020000u};
}
template <int R>
FI void la4(u4 d, u32 vo, u32 so) { asm volatile("buffer_load_dwordx4 a[%c0:%c1], %2, %3, %4 offen nt" : : "n"(R), "n"(R + 3), "v"(vo), "s"(d), "s"(so)); }
template <int R>
FI void la4p(u4 d, u32 vo, u32 so) { asm volatile("buffer_load_dwordx4 a[%c0:%c1], %2, %3, %4 offen" : : "n"(R), "n"(R + 3), "v"(vo), "s"(d), "s"(so)); }  // cached
template <int R>
FI void la4d(u4 d, u32 vo, u32 so) { asm volatile("buffer_load_dwordx4 a[%c0:%c1], %2, %3, %4 offen sc1" : : "n"(R), "n"(R + 3), "v"(vo), "s"(d), "s"(so)); }  // others' data
template <int R>
FI void la2(u4 d, u32 vo, u32 so) { asm volatile("buffer_load_dwordx2 a[%c0:%c1], %2, %3, %4 offen nt" : : "n"(R), "n"(R + 1), "v"(vo), "s"(d), "s"(so)); }
template <int R>
FI void la1b(u4 d, u32 vo, u32 so) { asm volatile("buffer_load_ubyte a%c0, %1, %2, %3 offen nt" : : "n"(R), "v"(vo), "s"(d), "s"(so)); }
template <int N>
FI void vmw() { asm volatile("s_waitcnt vmcnt(%c0)" : : "n"(N < 63 ? N : 63)); }
template <int R>
FI u32 ra() {
  u32 x;
  asm volatile("v_accvgpr_read_b32 %0, a%c1" : "=v"(x) : "n"(R));
  return x;
}
template <int R>
FI u4 ra4() {
  u32 a, b, c, d;
  asm volatile("v_accvgpr_read_b32 %0, a%c4\n\tv_accvgpr_read_b32 %1, a%c5\n\tv_accvgpr_read_b32 %2, a%c6\n\tv_accvgpr_read_b32 %3, a%c7"
               : "=&v"(a), "=&v"(b), "=&v"(c), "=v"(d) : "n"(R), "n"(R + 1), "n"(R + 2), "n"(R + 3));
  return u4{a, b, c, d};
}
FI __amdgpu_buffer_rsrc_t rsrcn(void const *p, int n) {
  u64 const u = (u64)p;
  u32 const l = (u32)__builtin_amdgcn_readfirstlane((int)(u32)u), h = (u32)__builtin_amdgcn_readfirstlane((int)(u32)(u >> 32));
  return __builtin_amdgcn_make_buffer_rsrc((void *)(((u64)h << 32) | l), (short)0, n, 0x00020000);
}
// load N quads per lane until every word of the wave carries parity par: one combined check, every lane needs valid offsets
constexpr int AUXP = (int)(16u | 0x80000000u);  // device scope, volatile
template <int N>
FI bool stale(u4 const (&v)[N], u32 par) {
  if (par) {
    u32 a = 0xffffffffu;
#pragma unroll
    for (int i = 0; i < N; ++i) a &= v[i][0] & v[i][1] & v[i][2] & v[i][3];
    return __builtin_amdgcn_ballot_w64((a & 1u) == 0u) != 0ull;
  }
  u32 a = 0u;
#pragma unroll
  for (int i = 0; i < N; ++i) a |= v[i][0] | v[i][1] | v[i][2] | v[i][3];
  return __builtin_amdgcn_ballot_w64((a & 1u) != 0u) != 0ull;
}
template <int N>
FI void pissue(u4 (&v)[N], __amdgpu_buffer_rsrc_t r, u32 const (&o)[N]) {
#pragma unroll
  for (int i = 0; i < N; ++i) v[i] = __builtin_amdgcn_raw_buffer_load_b128(r, (int)o[i], 0, AUXP);
}
template <int N>
FI void psettle(K const &k, u4 (&v)[N], __amdgpu_buffer_rsrc_t r, u32 const (&o)[N], u32 par, int site) {
  int n = 0;
  while (stale(v, par)) {
    if ((++n & 255) == 0 && clk() > k.dl) die(k, site);
    POLLNAP();
    pissue(v, r, o);
  }
}
template <int N>
FI void poll(K const &k, u4 (&v)[N], __amdgpu_buffer_rsrc_t r, u32 const (&o)[N], u32 par, int site) {
  pissue(v, r, o);
  psettle(k, v, r, o, par, site);
}
// The same with two requests in flight, half a round trip apart: a reader that just misses the data sees it that much sooner, and the
// next stage waits for the unluckiest reader. Both answers go to accumulation registers of ours, R .. R + 8 N - 1; the one that is not
// needed lands there later, before anything a later load puts there
constexpr int GAP = 16;  // s_sleep units of 64 cycles between the two
template <int R>
FI void la4v(u4 d, u32 vo) { asm volatile("buffer_load_dwordx4 a[%c0:%c1], %2, %3, 0 offen sc1" : : "n"(R), "n"(R + 3), "v"(vo), "s"(d)); }
template <int R>
FI void la2v(u4 d, u32 vo) { asm volatile("buffer_load_dwordx2 a[%c0:%c1], %2, %3, 0 offen sc1" : : "n"(R), "n"(R + 1), "v"(vo), "s"(d)); }
template <int R, int N>
FI void pollx(K const &k, u4 (&v)[N], void const *p, u32 const (&o)[N], u32 par, int site) {
  u4 const d = desc(p);
  auto ask = [&](auto Q) { feach<N>([&](auto I) { la4v<decltype(Q)::value + 4 * decltype(I)::value>(d, o[decltype(I)::value]); }); };
  auto get = [&](auto Q) {
    vmw<N>();  // everything but the other request
    feach<N>([&](auto I) { v[decltype(I)::value] = ra4<decltype(Q)::value + 4 * decltype(I)::value>(); });
    return !stale(v, par);
  };
  std::integral_constant<int, R> A;
  std::integral_constant<int, R + 4 * N> B;
  ask(A);
  __builtin_amdgcn_s_sleep(GAP);
  ask(B);
  int n = 0;
#pragma unroll 1
  for (;;) {
    if (get(A)) return;
    ask(A);
    if (get(B)) return;
    ask(B);
    if ((++n & 127) == 0 && clk() > k.dl) die(k, site);
  }
}
template <int R, int N>
FI void pollx2(K const &k, u2 (&v)[N], void const *p, u32 const (&o)[N], u32 par, int site) {  // 8 bytes a lane
  u4 const d = desc(p);
  auto ask = [&](auto Q) { feach<N>([&](auto I) { la2v<decltype(Q)::value + 2 * decltype(I)::value>(d, o[decltype(I)::value]); }); };
  auto get = [&](auto Q) {
    vmw<N>();
    u32 a = 0xffffffffu, b = 0u;
    feach<N / 2>([&](auto I) {
      constexpr int i = 2 * decltype(I)::value;
      u4 const x = ra4<decltype(Q)::value + 2 * i>();
      v[i] = u2{x[0], x[1]};
      v[i + 1] = u2{x[2], x[3]};
      a &= x[0] & x[1] & x[2] & x[3];
      b |= x[0] | x[1] | x[2] | x[3];
    });
    return __builtin_amdgcn_ballot_w64(((par ? ~a : b) & 1u) != 0u) == 0ull;
  };
  std::integral_constant<int, R> A;
  std::integral_constant<int, R + 2 * N> B;
  ask(A);
  __builtin_amdgcn_s_sleep(GAP);
  ask(B);
  int n = 0;
#pragma unroll 1
  for (;;) {
    if (get(A)) return;
    ask(A);
    if (get(B)) return;
    ask(B);
    if ((++n & 127) == 0 && clk() > k.dl) die(k, site);
  }
}
template <int N>
FI void poll2(K const &k, u2 (&v)[N], __amdgpu_buffer_rsrc_t r, u32 const (&o)[N], u32 par, int site) {
  int n = 0;
  for (;;) {
    u32 a = 0xffffffffu, b = 0u;
#pragma unroll
    for (int i = 0; i < N; ++i) v[i] = __builtin_amdgcn_raw_buffer_load_b64(r, (int)o[i], 0, AUXP);
#pragma unroll
    for (int i = 0; i < N; ++i) {
      a &= v[i][0] & v[i][1];
      b |= v[i][0] | v[i][1];
    }
    if (__builtin_amdgcn_ballot_w64(((par ? ~a : b) & 1u) != 0u) == 0ull) return;
    if ((++n & 255) == 0 && clk() > k.dl) die(k, site);
    POLLNAP();
  }
}
FI f4 join8(f4 a0, f4 a1) {  // columns 0 .. 7: even steps' sums + odd steps' sums
  f4 r;
#pragma unroll
  for (int e = 0; e < 4; ++e) r[e] = a0[e] + dppf<DR8>(a1[e]);
  return r;
}
FI f4 join8x2(bool lo8, f4 a0, f4 a1, f4 b0, f4 b1) {  // two tiles at once: columns 0 .. 7: tile a's 8 rows, 8 .. 15: tile b's
  f4 r;
#pragma unroll
  for (int e = 0; e < 4; ++e) r[e] = (lo8 ? a0[e] : b1[e]) + dppf<DR8>(lo8 ? b0[e] : a1[e]);
  return r;
}
// ---- MXFP8 tiles ----
template <int R>
FI void pf8(u4 d, u32 so, int lane, bool on) {  // a wave's part of a tile -> a[R .. R + 33]
  u32 const vo = (u32)(lane * 16), vs = (u32)(lane * 8), b = on ? so : 0x7ff00000u;  // past the end: off
  feach<8>([&](auto S) { la4<R + 4 * decltype(S)::value>(d, vo, b + (u32)(decltype(S)::value << 10)); });
  la2<R + 32>(d, vs, b + 8192u);
}
template <int R, int S0, int S1>
FI void run8(u4 const (&x)[8], f4 &a0, f4 &a1) {  // records S0 .. S1 - 1 of a tile in registers; x: columns 0 .. 7 inputs of step 0, 8 .. 15 of step 1
  feach<S1 - S0>([&](auto I) {
    constexpr int s = S0 + decltype(I)::value;
    float const f = asf(((ra<R + 32 + (s >> 2)>() >> (8 * (s & 3))) & 0xffu) << 23);
    u4 const q = ra4<R + 4 * s>();
    a0 = mfma(fp8x8(q[0], q[1], f), x[s], a0);
    a1 = mfma(fp8x8(q[2], q[3], f), x[s], a1);
  });
}
FI u32 x8off(K const &k, int s) {  // block input rows [c][t][16] in that order: record s of this wave
  int const r = k.lane & 15;
  return (u32)((((32 * k.wave + 4 * s + (k.lane >> 4)) * 8 + (r & 7)) * 2 + (r >> 3)) * 16);
}
FI u32 x16off(K const &k, int i) {  // the same rows for bf16 tiles: steps 2 i (columns 0 .. 7) and 2 i + 1 of 32 inputs: 8 kg ..
  int const r = k.lane & 15, kg = k.lane >> 4;
  return (u32)((((32 * k.wave + 4 * i + 2 * (r >> 3) + (kg >> 1)) * 8 + (r & 7)) * 2 + (kg & 1)) * 16);
}
FI void run16(u4 const (&w)[16], u4 const (&x)[8], f4 &a0, f4 &a1) {
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    a0 = mfma(w[2 * i], x[i], a0);
    a1 = mfma(w[2 * i + 1], x[i], a1);
  }
}
template <int T0, int T1>
FI void pf_ip(K const &k, LayerW const &w, bool full) {  // tiles T0 .. T1 - 1 of this workgroup's input projection
  u4 const d = desc(sld(w.ip8));
  feach<T1 - T0>([&](auto I) {
    constexpr int t = T0 + decltype(I)::value;
    pf8<RT(t)>(d, (u32)((k.wid * 3 + t) * 4 + k.wave) * (u32)WT8, k.lane, t < 2 || !full || k.rank < 8);
  });
}

// ---- 32 KB of bf16 rows [c 128][t][16] -> L_LB ----
FI void st_x(K const &k, u32 const *reg, int site) {
  auto const r = rsrc(reg);
  int const c0 = k.tid >> 4, t = (k.tid >> 1) & 7, hf = k.tid & 1;
  u32 o[8];
  u4 v[8];
#pragma unroll
  for (int i = 0; i < 8; ++i) o[i] = (u32)(((c0 * 8 + t) * 2 + hf) * 16 + i * 4096);
  poll(k, v, r, o, k.par, site);
  int const un = (c0 >> 1) * 32 + ((c0 & 1) * 2 + hf) * 8 + t;
#pragma unroll
  for (int i = 0; i < 8; ++i) sl4(k.L + L_LB + (un + i * 256) * 4, un4(v[i]));
}

// ---- mixer, down projection: tile j of 17 x stream b: partial d [t][16] scaled by the stream's rstd. The stream's norm weights are
// part of the matrix (pack_qwen4_mega.py), so the rows go into the MFMA as they are ----
template <bool TWO>  // two requests in flight
FI void st_down(K const &k, HcW const &w, u32 const *Hr, u32 *D, int task, int site) {
  int const j = task >> 2, b = task & 3, lane = k.lane, r = lane & 15;
  float *const F = Lf(k);
  auto const wr = rsrc(sld(w.down) + ((u32)((j * 4 + b) * 64 + k.wave * 16) << 10));
  u4 wa[16], x[8];
#pragma unroll
  for (int s = 0; s < 16; ++s) wa[s] = ldw(wr, lane * 16, s << 10);
  u32 o[8];
#pragma unroll
  for (int i = 0; i < 8; ++i) o[i] = x16off(k, i);
  if constexpr (TWO) pollx<AP0>(k, x, Hr + b * 8192, o, k.par, site);
  else poll(k, x, rsrc(Hr + b * 8192), o, k.par, site);
  float ss = 0.f;
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    x[i] = un4(x[i]);
#pragma unroll
    for (int e = 0; e < 4; ++e) ss = dot2bf(x[i][e], ss);
  }
  f4 a0 = f4{0.f, 0.f, 0.f, 0.f}, a1 = a0;
  run16(wa, x, a0, a1);
  ss = sx16(sx32(ss));
  ss += dppf<DR8>(ss);
  if (lane < 8) F[L_RED + k.wave * 8 + lane] = ss;
  put_slot(k, k.wave, join8(a0, a1));
  __syncthreads();
  if (k.wave == 0 && r < 8) {
    int const f = lane >> 4;
    float const rs = rsq((F[L_RED + r] + F[L_RED + 8 + r] + F[L_RED + 16 + r] + F[L_RED + 24 + r]) * (1.f / H) + EPS);
    f4 s = sum_slot(k, 0) * rs;
    u32 const p = (u32)(((j * 4 + b) * 8 + r) * 32);
    if (j == 16) {
      if (f == 1) s = f4{rs, 0.f, 0.f, 0.f};
      if (f < 2) std4(rsrc(D), p + f * 16, tf4(s, k.par));
    } else {
      std2(rsrc(D), p + f * 8, u2{tbf(s[0], s[1], k.par), tbf(s[2], s[3], k.par)});
    }
  }
  __syncthreads();
}

// ---- mixer, up projection and gated mean on an owner: block input x [t][16] -> X; the injection gates -> L_GATE ----
template <bool TWO, class F0>
FI void st_up(K const &k, HcW const &w, u32 const *D, u32 *X, F0 &&meanwhile, int site) {  // meanwhile(): loads behind the last wait
  int const c = k.wid, b = k.wave, lane = k.lane, tid = k.tid;
  float *const F = Lf(k);
  auto const wr = rsrc(sld(w.up) + ((u32)((c * 4 + b) * 8) << 10));
  u4 wa[8], v[5];
#pragma unroll
  for (int s = 0; s < 8; ++s) wa[s] = ldw(wr, lane * 16, s << 10);
  u2 const nw = ldp2(rsrc(sld(w.norm) + b * H + c * 16), (lane >> 4) * 8, 0);
  // lane: row t, tile j, half hf: 8 of the 256 values, one part per stream; quad 4 (lanes < 64): injection partials, rstd
  int const t = tid & 7, hf = (tid >> 3) & 1, j = tid >> 4, u = tid & 63;
  u32 o[5];
#pragma unroll
  for (int q = 0; q < 4; ++q) o[q] = (u32)((((j * 4 + q) * 8 + t) * 2 + hf) * 16);
  o[4] = (u32)((((16 * 4 + (u >> 4)) * 8 + ((u >> 1) & 7)) * 2 + (u & 1)) * 16);
  if constexpr (TWO) pollx<AP0>(k, v, D, o, k.par, site);
  else poll(k, v, rsrc(D), o, k.par, site);
  meanwhile();
  {
    u4 q;
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      u32 const a = v[0][e] & ~1u, b1 = v[1][e] & ~1u, c1 = v[2][e] & ~1u, d1 = v[3][e] & ~1u;
      float const x = (((lo(a) + lo(b1)) + lo(c1)) + lo(d1)) * 0.25f, y = (((hi(a) + hi(b1)) + hi(c1)) + hi(d1)) * 0.25f;
      q[e] = pack2(x * sg(x), y * sg(y));
    }
    sl4(k.L + L_LB + ((j >> 1) * 32 + ((j & 1) * 2 + hf) * 8 + t) * 4, q);  // [step 8][kg][t]
  }
  if (tid < 64) {
    int const q = ((tid >> 1) & 7) * 4 + (tid >> 4);
    if (tid & 1)
      F[L_RR + q] = uf(v[4][0]);
    else
      sl4(k.L + L_INJ + q * 4, un4(v[4]));
  }
  __syncthreads();
  int const r = lane & 15, f = lane >> 4, rt = r & 7;
  f4 a0 = f4{0.f, 0.f, 0.f, 0.f}, a1 = a0;
#pragma unroll
  for (int i = 0; i < 4; ++i) {
    u4 const y = ll4(k.L + L_LB + ((2 * i + (r >> 3)) * 32 + f * 8 + rt) * 4);
    a0 = mfma(wa[2 * i], y, a0);
    a1 = mfma(wa[2 * i + 1], y, a1);
  }
  f4 const acc = join8(a0, a1);
  if (r < 8) {
    float const rs = F[L_RR + r * 4 + b];
    f4 const h = llf4(F + L_HL + (r * 4 + b) * 16 + f * 4);
    f4 p;
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      float const wn = e & 1 ? hi(nw[e >> 1]) : lo(nw[e >> 1]);
      p[e] = sg(acc[e]) * rb(h[e] * rs * (1.f + wn));
    }
    slf4(F + L_PR + ((b * 8 + r) * 4 + f) * 4, p);
  }
  __syncthreads();
  if (tid < 32) {
    f4 const s = (((llf4(F + L_PR + tid * 4) + llf4(F + L_PR + 128 + tid * 4)) + llf4(F + L_PR + 256 + tid * 4)) + llf4(F + L_PR + 384 + tid * 4)) * 0.25f;
    std2(rsrc(X), (u32)(((c * 8 + (tid >> 2)) * 4 + (tid & 3)) * 8), u2{tbf(s[0], s[1], k.par), tbf(s[2], s[3], k.par)});
  } else if (tid < 64) {
    int const g = (tid >> 2) & 7, q = tid & 3;
    float const *const p = F + L_INJ + g * 16 + q;
    F[L_GATE + g * 4 + q] = 2.f * sg((((p[0] + p[4]) + p[8]) + p[12]) * 0.25f);
  }
  __syncthreads();
}

// ---- residual add on an owner: h += y gate (y in L_YL) ----
FI void st_add(K const &k) {
  float *const F = Lf(k);
  int const b = k.wave, t = k.lane >> 3, i = (k.lane & 7) * 2;
  float const g = F[L_GATE + t * 4 + b];
  float *const h = F + L_HL + (t * 4 + b) * 16 + i;
  h[0] = rb(fmaf(F[L_YL + t * 16 + i], g, h[0]));
  h[1] = rb(fmaf(F[L_YL + t * 16 + i + 1], g, h[1]));
  __syncthreads();
}
FI void pub_h(K const &k, u32 *Hr) {
  float const *const h = Lf(k) + L_HL + ((k.lane >> 3) * 4 + k.wave) * 16 + (k.lane & 7) * 2;
  std1(rsrc(Hr), (u32)((((k.wave * 128 + k.wid) * 8 + (k.lane >> 3)) * 8 + (k.lane & 7)) * 4), tbf(h[0], h[1], k.par));
  __syncthreads();
}

// ---- input projection: 3 tiles per workgroup (attention layers: 2, ranks 0 .. 7 a third; state layers: rank 31 also b / a). The
// weights are in registers already (pf_ip); meanwhile() runs while the block input is on its way ----
template <class F>
FI void st_ip(K const &k, LayerW const &w, u32 const *X, u32 *IP, bool full, F &&meanwhile, int site) {
  int const lane = k.lane, v = k.wave, r = lane & 15;
  bool const ba = !full && k.rank == 31, t2 = !full || k.rank < 8, lo8 = r < 8;
  u4 wb[16];
  if (ba) {
    auto const br = rsrc(sld(w.bax) + ((u32)(k.xcd * 4 + v) << 14));
#pragma unroll
    for (int s = 0; s < 16; ++s) wb[s] = ldw(br, (u32)(lane * 16), s << 10);
  }
  auto const xr = rsrc(X);
  u32 o[8];
  u4 x[8];
#pragma unroll
  for (int s = 0; s < 8; ++s) o[s] = x8off(k, s);
  pissue(x, xr, o);
  meanwhile();
  psettle(k, x, xr, o, k.par, site);
#pragma unroll
  for (int s = 0; s < 8; ++s) x[s] = un4(x[s]);
  f4 const z = f4{0.f, 0.f, 0.f, 0.f};
  f4 a[4][2] = {{z, z}, {z, z}, {z, z}, {z, z}};
  run8<RT(0), 0, 8>(x, a[0][0], a[0][1]);
  run8<RT(1), 0, 8>(x, a[1][0], a[1][1]);
  put_slot(k, v, join8x2(lo8, a[0][0], a[0][1], a[1][0], a[1][1]));
  if (t2) {
    run8<RT(2), 0, 8>(x, a[2][0], a[2][1]);
    if (ba)
#pragma unroll
      for (int s = 0; s < 8; ++s) {
        a[3][0] = mfma(wb[2 * s], x[s], a[3][0]);
        a[3][1] = mfma(wb[2 * s + 1], x[s], a[3][1]);
      }
    put_slot(k, 4 + v, join8x2(lo8, a[2][0], a[2][1], a[3][0], a[3][1]));
  }
  __syncthreads();
  int const j = v * 2 + (r >> 3);
  if (v == 0 || (v == 1 && t2)) {
    f4 const s = sum_slot(k, v * 4);
    if (j < 3 || ba) std2(rsrc(IP), (u32)((((k.xcd * 104 + (j < 3 ? j * 32 + k.rank : 96)) * 8 + (r & 7)) * 4 + (lane >> 4)) * 8), u2{tbf(s[0], s[1], k.par), tbf(s[2], s[3], k.par)});
  }
  __syncthreads();
}

// ---- gated delta rule: value head hv = 4 xcd + rank / 8, 16 of its 128 value rows; nc rows of the last pass committed ----
struct CoreIn {
  u4 s0, s1, kp, dp;
  u32 nwl;
};
FI void core_pre(K const &k, LayerW const &w, int nc, CoreIn &c) {  // the state and what the last pass left to commit: on their way early
  int const tid = k.tid, hh = k.rank >> 3, hv = k.xcd * 4 + hh, sp = k.rank & 7;
  u8 *const svp = sld(w.sv) + ((k.pass & 1) ^ 1) * SV_B;
  auto const sr = rsrc(sld(w.S) + (hv * 128 + sp * 16) * 128);
  c.s0 = ldd(sr, tid * 32, 0);
  c.s1 = ldd(sr, tid * 32, 16);
  c.kp = ldd(rsrc(svp + SV_KN + (k.xcd * 2 + (hh >> 1)) * 4096), tid * 16, 0);
  c.dp = ldd(rsrc(svp + SV_DV + (k.xcd * 32 + k.rank) * 576), tid < 34 ? tid * 16 : OOR, 0);
  int const t = tid & 7, g8 = tid >> 3, kind = g8 >> 4, g15 = g8 & 15, kk = hh >> 1, wta = 32 + kind * 16 + kk * 8 + (g15 >> 1), tv = hh * 8 + sp;
  bool const isv = tid < 16;
  u4 const cr = desc(svp + SV_CW + k.xcd * 64 * 384), wr = desc(sld(w.cw));
  feach<3>([&](auto I) {
    constexpr int d = decltype(I)::value + 1;
    int const r = t - d;  // rows before the pass
    la4d<ACV + 4 * (d - 1)>(cr, r < 0 ? (u32)((wta * 12 + nc + 3 + r) * 32 + (g8 & 1) * 16) : OOR, 0u);
    la4d<ACV + 12 + 4 * (d - 1)>(cr, isv && r < 0 ? (u32)((tv * 12 + nc + 3 + r) * 32 + (g8 & 1) * 16) : OOR, 0u);
  });
  u32 const wa = (u32)((kind * 256 + (k.xcd * 2 + kk) * 16 + g15) * 64), wb = isv ? (u32)((512 + hv * 16 + sp * 2 + (g8 & 1)) * 64) : OOR;
  feach<4>([&](auto I) {
    constexpr int d = decltype(I)::value;
    la4p<ACV + 24 + 4 * d>(wr, wa, (u32)(d * 16));
    la4p<ACV + 40 + 4 * d>(wr, wb, (u32)(d * 16));
  });
  c.nwl = ldp1(rsrc(sld(w.nw) + sp * 16), (tid >> 4) * 4, 0);
}
FI void core_commit(K const &k, LayerW const &w, CoreIn const &ci, int nc, float (&s)[8]) {  // the accepted rows of the last pass -> the state
  int const tid = k.tid, hv = k.xcd * 4 + (k.rank >> 3), sp = k.rank & 7, j = tid >> 4, cc = tid & 15;
  float *const F = Lf(k);
  sl4(k.L + L_KP + tid * 4, ci.kp);
  if (tid < 34) sl4(k.L + L_DV + tid * 4, ci.dp);  // 32 quads of deltas, then the 8 decays (L_GP)
  __syncthreads();
#pragma unroll
  for (int e = 0; e < 4; ++e) {
    s[e] = asf(ci.s0[e]);
    s[4 + e] = asf(ci.s1[e]);
  }
#pragma unroll 1
  for (int i = 0; i < nc; ++i) {
    float const g = F[L_GP + i], d = F[L_DV + i * 16 + j];
    f4 const ka = llf4(F + L_KP + i * 128 + cc * 8), kb = llf4(F + L_KP + i * 128 + cc * 8 + 4);
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      s[e] = fmaf(s[e], g, ka[e] * d);
      s[4 + e] = fmaf(s[4 + e], g, kb[e] * d);
    }
  }
  if (nc > 0) {
    auto const sr = rsrc(sld(w.S) + (hv * 128 + sp * 16) * 128);
    __builtin_amdgcn_raw_buffer_store_b128(u4{asu(s[0]), asu(s[1]), asu(s[2]), asu(s[3])}, sr, tid * 32, 0, 0);
    __builtin_amdgcn_raw_buffer_store_b128(u4{asu(s[4]), asu(s[5]), asu(s[6]), asu(s[7])}, sr, tid * 32, 16, 0);
  }
  __syncthreads();  // L_KP .. is free again
}
template <class F0>
FI void st_core(K const &k, LayerW const &w, CoreIn const &ci, float (&s)[8], u32 const *IP, u32 *SQ, u32 *OG, F0 &&meanwhile, int site) {
  int const tid = k.tid, lane = k.lane, hh = k.rank >> 3, sp = k.rank & 7, kk = hh >> 1, hv = k.xcd * 4 + hh;
  float *const F = Lf(k);
  u8 *const svc = sld(w.sv) + (k.pass & 1) * SV_B;
  int const j = tid >> 4, cc = tid & 15;
  // conv inputs. A: q (g8 < 16) and k channels of the key head; B, wave 0 only: own v rows (tid < 16), z (16 .. 31), b / a
  int const t = tid & 7, g8 = tid >> 3, kind = g8 >> 4, g15 = g8 & 15;
  int const ta = 64 + kind * 16 + kk * 8 + (g15 >> 1), wta = 32 + kind * 16 + kk * 8 + (g15 >> 1), ha = g8 & 1;
  int const tv = hh * 8 + sp;
  bool const isv = tid < 16, isz = tid >= 16 && tid < 32;
  u32 o[4], o2[8];
  u4 x[4], xb[4];
#pragma unroll
  for (int d = 0; d < 4; ++d) {
    int const r = t - d, r0 = r >= 0 ? r : t;  // rows before the pass come from the saved window
    o[d] = o2[d] = (u32)(((ta * 8 + r0) * 2 + ha) * 16);
    o2[4 + d] = isv ? (u32)(((tv * 8 + r0) * 2 + (g8 & 1)) * 16)
                    : isz ? (u32)((((32 + tv) * 8 + t) * 2 + (g8 & 1)) * 16) : (u32)(((96 * 8 + t) * 2) * 16);
  }
  int const kh = k.xcd * 2 + kk;
  if (k.wave == 0) {
    u4 z[8];
    pollx<AT0>(k, z, IP + k.xcd * 104 * 64, o2, k.par, site);
#pragma unroll
    for (int d = 0; d < 4; ++d) {
      x[d] = z[d];
      xb[d] = z[4 + d];
    }
  } else {
    pollx<AT0>(k, x, IP + k.xcd * 104 * 64, o, k.par, site);
  }
  u4 y[3], yb[3], ca[4], cb[4];  // issued before what the poll waited for, so they are here
  feach<3>([&](auto I) {
    y[decltype(I)::value] = ra4<ACV + 4 * decltype(I)::value>();
    if (k.wave == 0) yb[decltype(I)::value] = ra4<ACV + 12 + 4 * decltype(I)::value>();
  });
  feach<4>([&](auto I) {
    ca[decltype(I)::value] = ra4<ACV + 24 + 4 * decltype(I)::value>();
    if (k.wave == 0) cb[decltype(I)::value] = ra4<ACV + 40 + 4 * decltype(I)::value>();
  });
  pf8<ADN>(desc(sld(w.o8)), (u32)((k.xcd * 32 + k.rank) * 4 + k.wave) * (u32)WT8, lane, true);  // the output projection's weights, on their way
#pragma unroll
  for (int d = 0; d < 4; ++d) {
    x[d] = d > 0 && t < d ? y[d - 1] : un4(x[d]);
    xb[d] = d > 0 && t < d ? yb[d - 1] : un4(xb[d]);
  }
  auto conv = [&](u4 const *xx, u4 const *cw, float *dst) {
#pragma unroll
    for (int q = 0; q < 2; ++q) {
      f4 r;
#pragma unroll
      for (int e = 0; e < 4; ++e) {
        int const wd = q * 2 + (e >> 1);
        float a = 0.f;
#pragma unroll
        for (int tp = 0; tp < 4; ++tp) {
          u32 const xw = xx[3 - tp][wd], c4 = cw[tp][wd];
          a = e & 1 ? fmaf(hi(c4), hi(xw), a) : fmaf(lo(c4), lo(xw), a);
        }
        r[e] = rb(a * sg(a));
      }
      slf4(dst + q * 4, r);
    }
  };
  conv(x, ca, F + L_QK + kind * 1024 + t * 128 + g15 * 8);
  if (isv) conv(xb, cb, F + L_VL + t * 16 + (g8 & 1) * 8);
  if (tid >= 16 && tid < 40) {
    float *const p = isz ? F + L_ZL + t * 16 + (g8 & 1) * 8 : F + L_BA + t * 8;
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      p[2 * e] = lo(xb[0][e]);
      p[2 * e + 1] = hi(xb[0][e]);
    }
  }
  // this pass's conv windows for the next one: the task's own v tile, and one q / k tile of the 16 its key head has
  {
    auto const cw = rsrc(svc + SV_CW + k.xcd * 64 * 384);
    if (kind * 8 + (g15 >> 1) == (k.rank & 15)) {
      u32 const p = (u32)(wta * 384 + ha * 16);
      std4(cw, p + (3 + t) * 32, x[0]);
      if (t == 0) {
        std4(cw, p + 64, x[1]);
        std4(cw, p + 32, x[2]);
        std4(cw, p, x[3]);
      }
    }
    if (isv) {
      u32 const p = (u32)(tv * 384 + (g8 & 1) * 16);
      std4(cw, p + (3 + t) * 32, xb[0]);
      if (t == 0) {
        std4(cw, p + 64, xb[1]);
        std4(cw, p + 32, xb[2]);
        std4(cw, p, xb[3]);
      }
    }
  }
  __syncthreads();
  // l2 norms of q and k, k . q, beta and decay: wave v has rows v and v + 4
  float const na = sld(sld(w.na)[hv]), dt = sld(sld(w.dt)[hv]);
#pragma unroll
  for (int n = 0; n < 2; ++n) {
    int const r = k.wave + 4 * n;
    float *const q = F + L_QK + r * 128 + lane * 2, *const p = q + 1024;
    float const q0 = q[0], q1 = q[1], k0 = p[0], k1 = p[1];
    float const sqq = wave_sum(fmaf(q0, q0, q1 * q1)), skk = wave_sum(fmaf(k0, k0, k1 * k1)), sqk = wave_sum(fmaf(q0, k0, q1 * k1));
    float const rq = rsq(sqq + 1e-6f) * 0.08838834764831845f, rk = rsq(skk + 1e-6f);
    q[0] = q0 * rq;
    q[1] = q1 * rq;
    p[0] = k0 * rk;
    p[1] = k1 * rk;
    if (lane == 0) {
      float const xa = F[L_BA + r * 8 + 4 + hh] + dt;
      float const spl = xa > 20.f ? xa : __builtin_amdgcn_logf(1.f + ex(xa)) * 0.6931471805599453f;
      slf4(F + L_SC + r * 4, f4{sg(F[L_BA + r * 8 + hh]), ex(na * spl), sqk * rq * rk, 0.f});
    }
  }
  __syncthreads();
  meanwhile();
  f4 qa[T], qb[T], ka[T], kb[T];
  float be[T], de[T], kq[T], vj[T];
#pragma unroll
  for (int r = 0; r < T; ++r) {
    qa[r] = llf4(F + L_QK + r * 128 + cc * 8);
    qb[r] = llf4(F + L_QK + r * 128 + cc * 8 + 4);
    ka[r] = llf4(F + L_QK + 1024 + r * 128 + cc * 8);
    kb[r] = llf4(F + L_QK + 1024 + r * 128 + cc * 8 + 4);
    f4 const sc = llf4(F + L_SC + r * 4);
    be[r] = sc[0];
    de[r] = sc[1];
    kq[r] = sc[2];
    vj[r] = F[L_VL + r * 16 + j];
  }
  float om = 0.f, dm = 0.f;  // lane cc < 8 of a value row keeps token cc's output and delta
#pragma unroll
  for (int r = 0; r < T; ++r) {
    float sk = s[0] * ka[r][0], sq = s[0] * qa[r][0];
#pragma unroll
    for (int e = 1; e < 8; ++e) {
      sk = fmaf(s[e], e < 4 ? ka[r][e] : kb[r][e - 4], sk);
      sq = fmaf(s[e], e < 4 ? qa[r][e] : qb[r][e - 4], sq);
    }
    sk = row_sum(sk);
    sq = row_sum(sq);
    float const vn = fmaf(-de[r], sk, vj[r]) * be[r], oo = fmaf(de[r], sq, vn * kq[r]);
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      s[e] = fmaf(s[e], de[r], ka[r][e] * vn);
      s[4 + e] = fmaf(s[4 + e], de[r], kb[r][e] * vn);
    }
    om = cc == r ? oo : om;
    dm = cc == r ? vn : dm;
  }
  // the rms norm of a head's 128 outputs is a factor per row: the output projection applies it (it sums the 32 parts)
  om = rb(om);
  float ss = sx16(sx32(om * om));
  float const og = cc < 8 ? rb(om * asf(ci.nwl)) * sg(F[L_ZL + cc * 16 + j]) : 0.f;
  u32 a_ = asu(og), b_ = a_;
  swap16(a_, b_);  // a_: value row j & ~1, b_: j | 1
  auto const dw = rsrc(svc + SV_DV + (k.xcd * 32 + k.rank) * 576);
  if (cc < 8) {
    if ((lane >> 4) == 0) std1(rsrc(SQ + k.xcd * 1024), (u32)(((k.rank * 4 + k.wave) * 8 + cc) * 4), tf(ss, k.par));
    if (!(j & 1)) std1(rsrc(OG), (u32)((((k.xcd * 32 + k.rank) * 8 + cc) * 8 + (j >> 1)) * 4), tbf(asf(a_), asf(b_), k.par));
    std1(dw, (u32)((cc * 16 + j) * 4), asu(dm));
  }
  if (tid < 8) std1(dw, 512 + tid * 4, k.L[L_SC + tid * 4 + 1]);
  int const u = k.rank & 15;
  if (tid < 16) std4(rsrc(svc + SV_KN + kh * 4096), (u * 16 + tid) * 16, ll4(k.L + L_QK + 1024 + (u * 16 + tid) * 4));
  __syncthreads();
}

// ---- attention (every fourth layer): this XCD's two q heads x 8 rows. Keys in chunks of 32 absolute positions, chunk c on rank
// c % 32, so how a row's sums are grouped depends on its own position only: drafts and passes cannot change a result.
// Caches: K [2][position][256], V [2][block of 8 positions][256 dims][8] ----
template <class F0>
FI void st_attn(K const &k, LayerW const &w, u32 const *IP, u32 *AP, int P, F0 &&behind, int site) {
  int const tid = k.tid, lane = k.lane, v = k.wave, g = k.xcd >> 2, r16 = lane & 15, kg = lane >> 4;
  float *const F = Lf(k);
  constexpr int L_QR = L_SL, L_KR = L_SL + 4160, L_VR = L_KR + 2080, L_KA = L_LB + 4096;  // raw rows; new keys [s][kg][row 8]
  constexpr int L_SM = L_SL, L_PB = L_SL + 2048, L_VT = L_VR + 2080;                      // scores [q][100]; weights; new values [dim][2][8 keys]
  int const c0 = P >> 5, c1 = (P + T - 1) >> 5;  // the chunks the new rows fall in
  bool const nw_ = (c0 & 31) == k.rank || (c1 & 31) == k.rank, own = (k.xcd & 3) == 0 && (c0 & 31) == k.rank;
  int const ng = P + T > k.rank * 32 ? (P + T - k.rank * 32 + 1023) >> 10 : 0;  // this rank's chunks: rank, rank + 32, + 64
  // everything whose address is known is on its way before the projections are: tables, cached keys and values of the first chunk
  auto const rr = rsrc(sld(k.A->rope) + P * 64), kc = rsrc(sld(w.kc) + g * MAXP * 256), vc = rsrc(sld(w.vc) + g * 256 * MAXP);
  u2 const qn = ldp2(rsrc(sld(w.qn)), lane * 8, 0), kn = ldp2(rsrc(sld(w.kn)), nw_ ? (u32)(lane * 8) : OOR, 0);
  u4 cq[4][2], ck[2][2];
#pragma unroll
  for (int n = 0; n < 4; ++n) {
    u32 const o = lane < 16 ? (u32)(((v * 4 + n) & 7) * 256 + (lane & 7) * 32) : OOR;
    cq[n][0] = ldp(rr, o, 0);
    cq[n][1] = ldp(rr, o, 16);
  }
#pragma unroll
  for (int n = 0; n < 2; ++n) {
    u32 const o = nw_ && lane < 16 ? (u32)((v * 2 + n) * 256 + (lane & 7) * 32) : OOR;
    ck[n][0] = ldp(rr, o, 0);
    ck[n][1] = ldp(rr, o, 16);
  }
  auto ldk = [&](int i, u4 (&a)[8]) {  // 16 keys
    int const key = (k.rank + 32 * (i >> 1)) * 32 + (i & 1) * 16 + r16;
#pragma unroll
    for (int s = 0; s < 8; ++s) a[s] = ldd(kc, i < ng * 2 && key < P ? (u32)(key * 512 + kg * 16) : OOR, s * 64);
  };
  auto ldv = [&](int i, int G) {  // values of 32 keys, 16 of the 256 dims
    int const kb = (k.rank + 32 * G) * 32 + kg * 8;
    return ldd(vc, G < ng && kb < P ? (u32)(((kb >> 3) * 256 + (v * 4 + i) * 16 + r16) * 16) : OOR, 0);
  };
  u4 ka[8], va[4];
  ldk(v, ka);
#pragma unroll
  for (int i = 0; i < 4; ++i) va[i] = ldv(i, 0);
  u4 const vo = ldd(vc, own ? (u32)(((P >> 3) * 256 + tid) * 16) : OOR, 0);  // the block the new values start in
  auto unq = [&](u4 x, float *p) {
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      u32 const a = x[e] & ~1u;
      p[2 * e] = lo(a);
      p[2 * e + 1] = hi(a);
    }
  };
  {
    int const d16 = tid >> 4, t = (tid >> 1) & 7, hf = tid & 1;
    u32 const b = (u32)((((k.xcd * 104 + d16) * 8 + t) * 2 + hf) * 16);
    float *const p = F + L_QR + t * 260 + d16 * 16 + hf * 8;
    if (nw_) {
      u32 const o[4] = {b, b + 32 * 256, (u32)(((((g * 4 + (d16 >> 3)) * 104 + 64 + (d16 & 7)) * 8 + t) * 2 + hf) * 16),
                        (u32)(((((g * 4 + 2 + (d16 >> 3)) * 104 + 64 + (d16 & 7)) * 8 + t) * 2 + hf) * 16)};
      u4 x[4];
      poll(k, x, rsrc(IP), o, k.par, site);
      unq(x[0], p);
      unq(x[1], p + 8 * 260);
      unq(x[2], F + L_KR + t * 260 + d16 * 16 + hf * 8);
      unq(x[3], F + L_VR + t * 260 + d16 * 16 + hf * 8);
    } else {
      u32 const o[2] = {b, b + 32 * 256};
      u4 x[2];
      poll(k, x, rsrc(IP), o, k.par, site);
      unq(x[0], p);
      unq(x[1], p + 8 * 260);
    }
  }
  __syncthreads();
  // rms norm and rotary embedding (first 64 of 256 dims, halves of 32): a wave per row, lane = dims 4 lane ..
  auto norm_rope = [&](float const *src, u2 n, u4 const (&c)[2], float (&y)[4]) {
    f4 const x = llf4(src + lane * 4);
    float const r = rsq(wave_sum(fmaf(x[3], x[3], fmaf(x[2], x[2], fmaf(x[1], x[1], x[0] * x[0])))) * (1.f / 256) + EPS);
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      float const wn = e & 1 ? hi(n[e >> 1]) : lo(n[e >> 1]);
      float const a = rb(x[e] * r * (1.f + wn)), q = dppf<DR8>(a);  // the other half's value
      float const co = asf(c[e >> 1][2 * (e & 1)]), si = asf(c[e >> 1][2 * (e & 1) + 1]);
      y[e] = lane < 8 ? rb(fmaf(a, co, -(q * si))) : lane < 16 ? rb(fmaf(a, co, q * si)) : a;
    }
  };
  int const kw = ((lane >> 3) * 64 + ((lane >> 1) & 3) * 16) * 4 + (lane & 1) * 2;  // dims 4 lane: [s][kg][row 16], half a quad
#pragma unroll
  for (int n = 0; n < 4; ++n) {
    int const q = v * 4 + n;
    float y[4];
    norm_rope(F + L_QR + q * 260, qn, cq[n], y);
    u32 *const p = k.L + L_LB + kw + q * 4;
    p[0] = pack2(y[0], y[1]);
    p[1] = pack2(y[2], y[3]);
  }
  if (nw_) {
    int const kn_ = ((lane >> 3) * 32 + ((lane >> 1) & 3) * 8) * 4 + (lane & 1) * 2;
    sl4(k.L + L_VT + tid * 8, u4{0u, 0u, 0u, 0u});
    sl4(k.L + L_VT + tid * 8 + 4, u4{0u, 0u, 0u, 0u});
    __syncthreads();
#pragma unroll
    for (int n = 0; n < 2; ++n) {
      int const t = v * 2 + n;
      float y[4];
      norm_rope(F + L_KR + t * 260, kn, ck[n], y);
      u32 *const p = k.L + L_KA + kn_ + t * 4;
      u2 const a = u2{pack2(y[0], y[1]), pack2(y[2], y[3])};
      p[0] = a[0];
      p[1] = a[1];
      if (own) std2(kc, (u32)(((P + t) * 64 + lane) * 8), a);
      f4 const vv = llf4(F + L_VR + t * 260 + lane * 4);
#pragma unroll
      for (int e = 0; e < 4; ++e) reinterpret_cast<unsigned short *>(k.L + L_VT)[(lane * 4 + e) * 16 + (P & 7) + t] = (unsigned short)pack2(vv[e], 0.f);
    }
    __syncthreads();
    if (own) {  // the new values' two blocks as whole quads, the rows before P in the first one kept
      u4 a = ll4(k.L + L_VT + tid * 8);
      int const n = P & 7;
#pragma unroll
      for (int e = 0; e < 4; ++e) a[e] |= vo[e] & (n >= 2 * e + 2 ? 0xffffffffu : n == 2 * e + 1 ? 0xffffu : 0u);
      std4(vc, (u32)(((P >> 3) * 256 + tid) * 16), a);
      std4(vc, (u32)((((P >> 3) + 1) * 256 + tid) * 16), ll4(k.L + L_VT + tid * 8 + 4));
    }
  }
  __syncthreads();
  u4 qb[8];
#pragma unroll
  for (int s = 0; s < 8; ++s) qb[s] = ll4(k.L + L_LB + (s * 64 + lane) * 4);
  __syncthreads();
  auto score = [&](int i, u4 (&a)[8]) {
    int const nk = (k.rank + 32 * (i >> 1)) * 32 + (i & 1) * 16 + r16 - P;
    if (nw_)
#pragma unroll
      for (int s = 0; s < 8; ++s) {
        u4 const n = ll4(k.L + L_KA + (s * 32 + kg * 8 + (nk & 7)) * 4);
        a[s] = nk >= 0 && nk < T ? n : a[s];
      }
    f4 acc = f4{0.f, 0.f, 0.f, 0.f};
#pragma unroll
    for (int s = 0; s < 8; ++s) acc = mfma(a[s], qb[s], acc);
    slf4(F + L_SM + r16 * 100 + i * 16 + kg * 4, acc);
  };
  if (v < ng * 2) score(v, ka);
  if (v + 4 < ng * 2) {
    u4 a[8];
    ldk(v + 4, a);
    score(v + 4, a);
  }
  __syncthreads();
  {
    int const q = tid >> 4, kk = (tid & 15) * 2, last = P + (q & 7);  // a row sees keys up to its own position
    float sc[6], m = -1e30f, l = 0.f;
#pragma unroll
    for (int e = 0; e < 6; ++e) {
      int const G = e >> 1, key = (k.rank + 32 * G) * 32 + kk + (e & 1);
      sc[e] = G < ng && key <= last ? F[L_SM + q * 100 + G * 32 + kk + (e & 1)] * 0.0625f : -1e30f;
      m = fmaxf(m, sc[e]);
    }
    m = row_max(m);
#pragma unroll
    for (int e = 0; e < 6; ++e) {
      sc[e] = sc[e] > -1e29f ? ex(sc[e] - m) : 0.f;
      l += sc[e];
    }
    l = row_sum(l);
#pragma unroll
    for (int G = 0; G < 3; ++G) k.L[L_PB + (G * 64 + (kk >> 3) * 16 + q) * 4 + ((kk >> 1) & 3)] = pack2(sc[2 * G], sc[2 * G + 1]);
    if (kk == 0) std2(rsrc(AP), (u32)((4096 + q * 2) * 4), u2{tf(m, k.par), tf(l, k.par)});
  }
  __syncthreads();
#pragma unroll
  for (int i = 0; i < 4; ++i) {  // 16 of the 256 dims
    int const d = (v * 4 + i) * 16 + r16;
    f4 acc = f4{0.f, 0.f, 0.f, 0.f};
    auto add = [&](int G, u4 a) {
      if (nw_) {  // keys from P on: this pass's values
        int const kb = (k.rank + 32 * G) * 32 + kg * 8, n = P - kb, q = kb - (P & ~7);
        u4 const x = ll4(k.L + L_VT + d * 8 + (q == 8 ? 4 : 0));
#pragma unroll
        for (int e = 0; e < 4; ++e) {
          u32 const keep = n >= 2 * e + 2 ? 0xffffffffu : n == 2 * e + 1 ? 0xffffu : 0u;
          a[e] = (a[e] & keep) | (q == 0 || q == 8 ? x[e] : 0u);
        }
      }
      acc = mfma(a, ll4(k.L + L_PB + (G * 64 + lane) * 4), acc);
    };
    add(0, va[i]);
    if (ng > 1) {
      add(1, ldv(i, 1));
      add(2, ldv(i, 2));
    }
    std4(rsrc(AP), (u32)(((r16 * 16 + v * 4 + i) * 4 + kg) * 16), tf4(acc, k.par));
  }
  pf8<ADN>(desc(sld(w.o8)), (u32)((k.xcd * 32 + k.rank) * 4 + k.wave) * (u32)WT8, lane, true);  // the output projection's weights
  __syncthreads();
  behind();
}
// ---- the 32 chunks' partials of head rank / 16, dims 16 (rank % 16) .. of the 8 rows; output gate -> OG ----
template <class F0>
FI void st_merge(K const &k, u32 const *IP, u32 const *APx, u32 *OG, F0 &&behind, int site) {
  int const tid = k.tid, lane = k.lane, v = k.wave, hh = k.rank >> 4, d16 = k.rank & 15;
  float *const F = Lf(k);
  constexpr int L_MO = L_SL, L_MM = L_SL + 4096 + 64, L_MG = L_MM + 512, L_MS = L_MG + 128, L_MX = L_MS + 1024;
  auto const r = rsrc(APx);
  u32 o[5];
  u4 x[5];
#pragma unroll
  for (int i = 0; i < 4; ++i) {
    int const cu = (tid >> 5) + 8 * i;
    o[i] = (u32)(cu * APW * 4 + (((hh * 8 + ((tid >> 2) & 7)) * 16 + d16) * 4 + (tid & 3)) * 16);
  }
  o[4] = (u32)(((tid & 127) >> 2) * APW * 4 + (4096 + (hh * 8 + (tid & 3) * 2) * 2) * 4);  // rows 2 (tid % 4), + 1
  poll(k, x, r, o, k.par, site);
  u4 gx[1];
  if (v == 0) {
    int const q = tid & 15;
    u32 const og[1] = {(u32)((((k.xcd * 104 + hh * 32 + 16 + d16) * 8 + (q >> 1)) * 2 + (q & 1)) * 16)};
    poll(k, gx, rsrc(IP), og, k.par, site + 1);
  }
#pragma unroll
  for (int i = 0; i < 4; ++i) sl4(k.L + L_MO + (((tid >> 5) + 8 * i) * 32 + (tid & 31)) * 4, un4(x[i]));
  if (tid < 128) sl4(k.L + L_MM + ((tid >> 2) * 8 + (tid & 3) * 2) * 2, un4(x[4]));  // [cu][t][m, l]
  if (tid < 16)
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      u32 const a = gx[0][e] & ~1u;
      F[L_MG + (tid >> 1) * 16 + (tid & 1) * 8 + 2 * e] = lo(a);
      F[L_MG + (tid >> 1) * 16 + (tid & 1) * 8 + 2 * e + 1] = hi(a);
    }
  __syncthreads();
  {  // the largest score of each row: a wave takes 8 chunks, lane: chunk lane / 8, row lane % 8
    float m = F[L_MM + ((v * 8 + (lane >> 3)) * 8 + (lane & 7)) * 2];
    u32 a = asu(m), b = a;
    swap32(a, b);
    a = b = asu(fmaxf(asf(a), asf(b)));
    swap16(a, b);
    m = fmaxf(asf(a), asf(b));
    m = fmaxf(m, dppf<DR8>(m));
    if (lane < 8) F[L_MX + v * 8 + lane] = m;
  }
  __syncthreads();
  {  // wave v: chunks 8 v ..; lane: row lane / 8, dims 2 (lane % 8), + 1
    int const t = lane >> 3, i = (lane & 7) * 2;
    float const m = fmaxf(fmaxf(F[L_MX + t], F[L_MX + 8 + t]), fmaxf(F[L_MX + 16 + t], F[L_MX + 24 + t]));
    float a = 0.f, b = 0.f, l = 0.f;
#pragma unroll
    for (int c = 0; c < 8; ++c) {
      float const *const q = F + L_MM + ((v * 8 + c) * 8 + t) * 2, *const p = F + L_MO + ((v * 8 + c) * 8 + t) * 16 + i;
      float const e = ex(q[0] - m);
      l = fmaf(q[1], e, l);
      a = fmaf(p[0], e, a);
      b = fmaf(p[1], e, b);
    }
    slf4(F + L_MS + (v * 64 + lane) * 4, f4{a, b, l, 0.f});
  }
  __syncthreads();
  if (tid < 64) {
    f4 const s = (llf4(F + L_MS + tid * 4) + llf4(F + L_MS + 256 + tid * 4)) + (llf4(F + L_MS + 512 + tid * 4) + llf4(F + L_MS + 768 + tid * 4));
    int const t = tid >> 3, i = (tid & 7) * 2;
    float const il = __builtin_amdgcn_rcpf(s[2]);
    float const a = s[0] * il * rb(sg(F[L_MG + t * 16 + i])), b = s[1] * il * rb(sg(F[L_MG + t * 16 + i + 1]));
    std1(rsrc(OG), (u32)((((k.xcd * 32 + k.rank) * 8 + t) * 8 + (tid & 7)) * 4), tbf(a, b, k.par));
  }
  __syncthreads();
}

// ---- output projection: inputs = this XCD's 512 of 4096 (4 heads), one output tile per wave; weights in registers already ----
FI void st_out(K const &k, LayerW const &w, u32 const *SQ, u32 const *OG, u32 *OP, bool full, int site) {
  int const lane = k.lane, v = k.wave, c = k.rank + 32 * v, tid = k.tid, r = lane & 15, t = r & 7, kg = lane >> 4;
  float *const F = Lf(k);
  // sums of squares: wave v has head v's parts [task 8][wave 4][rows 0 .. 3 | 4 .. 7]
  u32 o[8];
  u4 x[8], sq[1];
#pragma unroll
  for (int s = 0; s < 8; ++s) o[s] = (u32)((O_OG + k.xcd * 2048) * 4 + (((4 * s + kg) * 8 + t) * 2 + (r >> 3)) * 16);
  pollx<AP0>(k, x, OG - O_OG, o, k.par, site);
  if (!full) {
    u32 const os[1] = {(u32)((O_SQ + k.xcd * 1024) * 4 + tid * 16)};
    poll(k, sq, rsrc(OG - O_OG), os, k.par, site);
    f4 q;
#pragma unroll
    for (int e = 0; e < 4; ++e) {
      float a = sx16(sx32(uf(sq[0][e])));
      a += dppf<DR8>(a);
      a += dppf<DR4>(a);
      a += dppf<DX2>(a);
      q[e] = rsq(a * (1.f / 128) + EPS);
    }
    if (lane < 2)
#pragma unroll
      for (int e = 0; e < 4; ++e) F[L_PR + (lane * 4 + e) * 4 + v] = q[e];
  }
  u4 b[8];
#pragma unroll
  for (int s = 0; s < 8; ++s) b[s] = un4(x[s]);
  f4 const z = f4{0.f, 0.f, 0.f, 0.f};
  f4 a0 = z, a1 = z;
  if (full) {
    run8<ADN, 0, 8>(b, a0, a1);
  } else {
    f4 h[4][2] = {{z, z}, {z, z}, {z, z}, {z, z}};
    run8<ADN, 0, 2>(b, h[0][0], h[0][1]);
    run8<ADN, 2, 4>(b, h[1][0], h[1][1]);
    run8<ADN, 4, 6>(b, h[2][0], h[2][1]);
    run8<ADN, 6, 8>(b, h[3][0], h[3][1]);
    __syncthreads();
    f4 const rs = llf4(F + L_PR + t * 4);
#pragma unroll
    for (int i = 0; i < 4; ++i) {
      a0 = ma4(h[i][0], rs[i], a0);
      a1 = ma4(h[i][1], rs[i], a1);
    }
  }
  f4 const y = join8(a0, a1);
  if (r < 8) std4(rsrc(OP), (u32)((((c * 8 + k.xcd) * 8 + t) * 4 + kg) * 16), tf4(y, k.par));
  __syncthreads();
}
// ---- owner: y [t][16] = the eight XCDs' partials, then h += y gate, published for the next mixer: a stream per wave ----
FI void st_y(K const &k, u32 const *OP, int site) {  // the sum alone -> L_YL (the drafter)
  float *const F = Lf(k);
  u32 o[1] = {(u32)(k.tid * 16)};
  u4 x[1];
  poll(k, x, rsrc(OP + k.wid * 1024), o, k.par, site);
  sl4(k.L + L_SL + k.tid * 4, un4(x[0]));
  __syncthreads();
  if (k.tid < 32) {
    f4 s = llf4(F + L_SL + k.tid * 4);
#pragma unroll
    for (int q = 1; q < 8; ++q) s += llf4(F + L_SL + (q * 32 + k.tid) * 4);
    slf4(F + L_YL + k.tid * 4, s);
  }
  __syncthreads();
}
FI void st_yadd(K const &k, u32 const *OP, u32 *Hr, int site) {
  int const b = k.wave, t = k.lane >> 3, i = k.lane & 7;
  u32 o[8];
  u2 x[8];
#pragma unroll
  for (int q = 0; q < 8; ++q) o[q] = (u32)(((q * 8 + t) * 8 + i) * 8);
  pollx2<AP0>(k, x, OP + k.wid * 1024, o, k.par, site);
  float y0 = uf(x[0][0]), y1 = uf(x[0][1]);
#pragma unroll
  for (int q = 1; q < 8; ++q) {
    y0 += uf(x[q][0]);
    y1 += uf(x[q][1]);
  }
  float *const F = Lf(k), *const h = F + L_HL + (t * 4 + b) * 16 + i * 2;
  float const g = F[L_GATE + t * 4 + b], h0 = rb(fmaf(y0, g, h[0])), h1 = rb(fmaf(y1, g, h[1]));
  h[0] = h0;
  h[1] = h1;
  std1(rsrc(Hr), (u32)((((b * 128 + k.wid) * 8 + t) * 8 + i) * 4), tbf(h0, h1, k.par));
  __syncthreads();
}

// ---- router: 256 expert logits and the shared expert's gate (tile 16) ----
FI void x16(K const &k, u32 const *X, u4 (&x)[8], int site) {  // block input rows as bf16 tiles want them
  u32 o[8];
#pragma unroll
  for (int i = 0; i < 8; ++i) o[i] = x16off(k, i);
  pollx<AP0>(k, x, X, o, k.par, site);
#pragma unroll
  for (int i = 0; i < 8; ++i) x[i] = un4(x[i]);
}
FI void st_router(K const &k, LayerW const &w, u32 const *X, u32 *RL, int j, int site) {
  int const lane = k.lane, v = k.wave;
  auto const wr = rsrc(sld(w.rt) + ((u32)(j * 4 + v) << 14));
  u4 wa[16], x[8];
#pragma unroll
  for (int s = 0; s < 16; ++s) wa[s] = ldw(wr, lane * 16, s << 10);
  x16(k, X, x, site);
  f4 a0 = f4{0.f, 0.f, 0.f, 0.f}, a1 = a0;
  run16(wa, x, a0, a1);
  put_slot(k, v, join8(a0, a1));
  __syncthreads();
  if (v == 0 && !(lane & 8)) std4(rsrc(RL), (u32)(((j * 8 + (lane & 7)) * 4 + (lane >> 4)) * 16), tf4(sum_slot(k, 0), k.par));
  __syncthreads();
}
FI void xmoe(K const &k, u32 const *X, u4 (&kb)[8], int site) {  // the same rows for MXFP4 gate / up tiles: inputs 512 v + 128 rec + 32 kg + 8 q ..
  int const r = k.lane & 15, kg = k.lane >> 4;                    // rec = s / 2, q = 2 (s % 2) + r / 8
  u32 o[8];
#pragma unroll
  for (int s = 0; s < 8; ++s) o[s] = (u32)((((32 * k.wave + 8 * (s >> 1) + 2 * kg + (s & 1)) * 8 + (r & 7)) * 2 + (r >> 3)) * 16);
  pollx<AP0>(k, kb, X, o, k.par, site);
#pragma unroll
  for (int s = 0; s < 8; ++s) kb[s] = un4(kb[s]);
}

// ---- experts ----
FI u32 okey(float x) {  // bf16 value -> unsigned order, high half
  u32 const u = pack2(0.f, x) & 0xffff0000u;
  return (u & 0x80000000u) ? (~u & 0xffff0000u) : (u | 0x80000000u);
}
FI float ukey(u32 q) {
  u32 const u = q & 0xffff0000u;
  return asf((u & 0x80000000u) ? (u & 0x7fff0000u) : (~u & 0xffff0000u));
}
// top 8 of each row, their weights, the union of the experts (slots in id order, so a row adds its experts in the same order whatever
// the other rows chose) -> number of slots. Tables: L_SE [slot] expert; L_RK [slot][row] rank + 1 or 0, L_WT weight;
// L_RQ [row][slot] byte offset of the row's activations in their mailbox, NOPAIR where the expert is not the row's
constexpr u32 NOPAIR = 0x40000001u;  // odd, and past the mailbox's end: the load returns zeros
constexpr int L_UN = L_MK + 8, L_SG = L_MK + 16;
FI int st_route(K const &k, u32 const *RL, int site) {
  int const tid = k.tid, lane = k.lane, v = k.wave;
  float *const F = Lf(k);
  u32 *const L = k.L;
  L[L_RK + tid] = 0u;
  L[L_RK + 256 + tid] = 0u;
  L[L_RQ + tid] = NOPAIR;
  L[L_RQ + 256 + tid] = NOPAIR;
  if (tid < 8) L[L_MK + tid] = 0u;
  u32 o[3];
  u4 x[3];  // wave v: rows v and v + 4, lane: logits 4 lane ..; the shared expert's gates
  o[0] = (u32)((((lane >> 2) * 8 + v) * 4 + (lane & 3)) * 16);
  o[1] = o[0] + 4 * 64;
  o[2] = (u32)(((16 * 8 + (lane & 7)) * 4) * 16);
  pollx<AP0>(k, x, RL, o, k.par, site);
  if (tid < 8) F[L_SG + tid] = sg(rb(uf(x[2][0])));
  u32 q[2][4];
#pragma unroll
  for (int n = 0; n < 2; ++n) {
#pragma unroll
    for (int i = 0; i < 4; ++i) q[n][i] = okey(uf(x[n][i])) | (u32)(255 - (lane * 4 + i));
    auto ce = [&](int a, int b) {
      u32 const h = q[n][a] > q[n][b] ? q[n][a] : q[n][b], l = q[n][a] > q[n][b] ? q[n][b] : q[n][a];
      q[n][a] = h;
      q[n][b] = l;
    };
    ce(0, 1); ce(2, 3); ce(0, 2); ce(1, 3); ce(1, 2);
  }
  u32 top[2][8];
#pragma unroll
  for (int i = 0; i < 8; ++i) {
    u32 a = q[0][0], b = q[1][0];
    swap32(a, b);  // lanes 0 .. 31: both halves of the first row, lanes 32 .. 63: of the second
    a = mx16(umx(a, b));
    a = umx(a, dpp<DR8>(a));
    a = umx(a, dpp<DR4>(a));
    a = umx(a, dpp<DX2>(a));
    a = umx(a, dpp<DX1>(a));
    b = a;
    swap32(a, b);  // a: the first row's largest key, b: the second's, in every lane
    top[0][i] = a;
    top[1][i] = b;
#pragma unroll
    for (int n = 0; n < 2; ++n) {
      bool const hit = q[n][0] == top[n][i];
      q[n][0] = hit ? q[n][1] : q[n][0];
      q[n][1] = hit ? q[n][2] : q[n][1];
      q[n][2] = hit ? q[n][3] : q[n][2];
      q[n][3] = hit ? 0u : q[n][3];
    }
  }
  if (lane == 0)
#pragma unroll
    for (int n = 0; n < 2; ++n) {
      sl4(L + L_TI + (v + 4 * n) * 8, u4{top[n][0], top[n][1], top[n][2], top[n][3]});
      sl4(L + L_TI + (v + 4 * n) * 8 + 4, u4{top[n][4], top[n][5], top[n][6], top[n][7]});
    }
  __syncthreads();
  if (v == 0) {  // the 64 (row, rank) pairs
    int const t = lane >> 3, r = lane & 7;
    u32 const key = L[L_TI + lane], id = 255u - (key & 0xffffu);
    u4 const ka = ll4(L + L_TI + t * 8), kb = ll4(L + L_TI + t * 8 + 4);
    float const k0 = ukey(ka[0]);
    float s = 1.f;
#pragma unroll
    for (int i = 1; i < 8; ++i) s += ex(ukey(i < 4 ? ka[i] : kb[i - 4]) - k0);
    __hip_atomic_fetch_or(L + L_MK + (id >> 5), 1u << (id & 31u), __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_WORKGROUP);
    asm volatile("" ::: "memory");  // one wave: its reads below come after its ORs
    u4 const ma = ll4(L + L_MK), mb = ll4(L + L_MK + 4);
    int sl = 0, un = 0;
    int const wd = (int)(id >> 5);
#pragma unroll
    for (int i = 0; i < 8; ++i) {
      u32 const m = i < 4 ? ma[i] : mb[i - 4];
      un += __builtin_popcount(m);
      sl += __builtin_popcount(i < wd ? m : i == wd ? m & ((1u << (id & 31u)) - 1u) : 0u);
    }
    L[L_SE + sl] = id;
    L[L_RK + sl * 8 + t] = (u32)(r + 1);
    F[L_WT + sl * 8 + t] = ex(ukey(key) - k0) * __builtin_amdgcn_rcpf(s);
    L[L_RQ + t * 64 + sl] = (u32)((t * 8 + r) * 1024);
    if (lane == 0) L[L_UN] = (u32)un;
  }
  __syncthreads();
  return __builtin_amdgcn_readfirstlane((int)L[L_UN]);
}
// one lane's view of a gate / up tile: 4 output rows for token lane % 8 -> the activation of routed rows
FI void pub_mid(K const &k, u32 *MD, f4 g, f4 u, int pair, int n, float wt) {
  f4 m;
#pragma unroll
  for (int e = 0; e < 4; ++e) m[e] = g[e] * sg(g[e]) * u[e] * wt;
  std2(rsrc(MD), (u32)(((pair * 32 + n) * 4 + (k.lane >> 4)) * 8), u2{tbf(m[0], m[1], k.par), tbf(m[2], m[3], k.par)});
}
// the shared expert's gate / up pair n (bf16), before the routing is known
FI void st_sgu(K const &k, LayerW const &w, u32 const *X, u32 *MD, int n, int site) {
  int const lane = k.lane, v = k.wave;
  auto const wr = rsrc(sld(w.sgu) + ((u32)(n * 8 + v * 2) << 14));
  u4 wg[16], wu[16], x[8];
#pragma unroll
  for (int s = 0; s < 16; ++s) {
    wg[s] = ldw(wr, lane * 16, s << 10);
    wu[s] = ldw(wr, lane * 16, (16 + s) << 10);
  }
  x16(k, X, x, site);
  f4 const z = f4{0.f, 0.f, 0.f, 0.f};
  f4 g0 = z, g1 = z, u0 = z, u1 = z;
  run16(wg, x, g0, g1);
  run16(wu, x, u0, u1);
  put_slot(k, v, join8x2((lane & 15) < 8, g0, g1, u0, u1));
  __syncthreads();
  if (v == 0) {
    f4 const s = sum_slot(k, 0);
    f4 u;
#pragma unroll
    for (int e = 0; e < 4; ++e) u[e] = dppf<DR8>(s[e]);
    if (!(lane & 8)) pub_mid(k, MD, s, u, 64 + (lane & 7), n, 1.f);
  }
  __syncthreads();
}
// routed experts: gate / up pairs p = (slot, 16 outputs) spread over all workgroups, then the down projection: output tile o = wid % 128,
// inputs of half wid / 128 of every expert, so all workgroups do the same work and a row's sum never depends on the other rows; the
// second half's sum goes to the first half's owner -> L_YL.
// The weights are one stream: about 9 KB a wave in flight (more would only block the wave at the full load queue). Every record is
// multiplied as it lands and makes room for the next load; behind the last pair's records come the down weights, which wait for their
// activations in accumulation registers.
// Of an MFMA's 16 columns the 8 rows use 8. Columns 0 .. 7 get the inputs of even steps, columns 8 .. 15 those of odd steps, each with
// an accumulator of its own: one load of activations serves two steps.
#define SCHED() __builtin_amdgcn_sched_barrier(0)
FI void rec_run(u4 const (&kb)[8], u2 sc, u4 x, f4 (&a)[2][2], int s) {  // record s: gate 0 .. 3, up 4 .. 7
  int const gu = s >> 2, rc = s & 3;
  float const f = asf(((sc[gu] >> (8 * rc)) & 0xffu) << 23);
#pragma unroll
  for (int q = 0; q < 4; ++q) a[gu][q & 1] = mfma(fp4x8(x[q], f), kb[rc * 2 + (q >> 1)], a[gu][q & 1]);
}
// pair I from x0 (on its way), pair I + 1 from x1 (behind it). A record's registers are free once it is multiplied: the load that takes
// its place in the stream belongs to pair I + 2 or, behind the last pair, to the down weights: groups 0 and 1, then the others.
// Every number of pairs has its own code to the end of tail(): where paths meet, the compiler could not count the outstanding loads
template <int I, class LS, class LR, class DA, class DB, class FN, class TL>
FI void pairs(K const &k, int np, u4 const (&kb)[8], u2 s0, u4 const (&x0)[8], u2 s1, u4 const (&x1)[8], LS &lsc, LR &lrc, DA &dna, DB &dnb, FN &fin, TL &tail) {
  f4 const z = f4{0.f, 0.f, 0.f, 0.f};
  f4 a[2][2] = {{z, z}, {z, z}};
  if constexpr (I < 3)
    if (I + 2 < np) {
      u4 xn[8];
      u2 const sn = lsc(I + 2);
#pragma unroll
      for (int s = 0; s < 8; ++s) {
        rec_run(kb, s0, x0[s], a, s);
        xn[s] = lrc(I + 2, s);
        SCHED();
      }
      fin(I, a);
      pairs<I + 1>(k, np, kb, s1, x1, sn, xn, lsc, lrc, dna, dnb, fin, tail);
      return;
    }
  u4 ma[8], mb[8];  // activations of groups 0 and 1
  feach<8>([&](auto S) {
    rec_run(kb, s0, x0[decltype(S)::value], a, decltype(S)::value);
    dna(S, ma, mb);
    SCHED();
  });
  fin(I, a);
  if (I + 1 < np) {
    f4 c[2][2] = {{z, z}, {z, z}};
    feach<8>([&](auto S) {
      rec_run(kb, s1, x1[decltype(S)::value], c, decltype(S)::value);
      dnb(S);
      SCHED();
    });
    fin(I + 1, c);
  }
  tail(ma, mb);
}
template <int N>
FI bool stale_o(u4 const (&v)[N], u32 const (&o)[N], u32 par) {  // an odd offset: nothing to wait for
  if (par) {
    u32 a = 0xffffffffu;
#pragma unroll
    for (int i = 0; i < N; ++i) a &= (v[i][0] & v[i][1] & v[i][2] & v[i][3]) | o[i];
    return __builtin_amdgcn_ballot_w64((a & 1u) == 0u) != 0ull;
  }
  u32 a = 0u;
#pragma unroll
  for (int i = 0; i < N; ++i) a |= v[i][0] | v[i][1] | v[i][2] | v[i][3];
  return __builtin_amdgcn_ballot_w64((a & 1u) != 0u) != 0ull;
}
FI void st_moe(K const &k, LayerW const &w, u4 const (&kb)[8], u32 *MD, u32 *DP, u32 *Hr, int U, bool raw, int site) {  // raw: only the sum, -> L_YL
  int const tid = k.tid, lane = k.lane, v = k.wave, r = lane & 15, t = lane & 7, kg = lane >> 4, o_ = k.wid & 127, half = k.wid >> 7;
  u32 *const L = k.L;
  float *const F = Lf(k);
  constexpr int L_DS = L_LB;  // the waves' sums
  int const p0 = k.wid ^ 128, np = (U * 32 - p0 + 255) >> 8;  // at least 8 experts, so at least one pair
  int const se = (int)L[L_SE + lane];
  auto const gr = rsrc(sld(w.gu)), dr = rsrc(sld(w.dn));
  u4 const dd = desc(sld(w.dn));
  u32 const l16 = (u32)(lane * 16), l8 = (u32)(lane * 8), lsb = (u32)(32768 + (v * 64 + lane) * 8), lb1 = (u32)(512 + lane);
  auto gb = [&](int i) {
    int const p = p0 + 256 * i;
    return (u32)(__builtin_amdgcn_readlane(se, p >> 5) * 32 + (p & 31)) * (u32)GUS;
  };
  auto lsc = [&](int i) { return ldw2(gr, lsb, gb(i)); };
  auto lrc = [&](int i, int s) { return ldw(gr, l16, gb(i) + ((v * 8 + s) << 10)); };
  auto db = [&](int i) { return (u32)((__builtin_amdgcn_readlane(se, i) * 128 + o_) * 8 + half * 4 + v) * 576u; };
  auto dwn = [&](auto E) {  // the down weights of expert e -> its registers
    constexpr int e = decltype(E)::value, R = ADN + 24 * (e >> 3), j = e & 7;
    u32 const so = e < U ? db(e) : OOR;  // the scalar offset counts in the range check: off for the whole wave
    la2<R + 2 * j>(dd, l8, so);
    la1b<R + 16 + j>(dd, lb1, so);
  };
  auto fin = [&](int i, f4 const (&a)[2][2]) {  // the four waves' parts of pair i, activation times routing weight -> its mailbox
    bool const lo8 = r < 8;  // rows 0 .. 7 of the slot: gate, rows 8 .. 15: up
    f4 x;
#pragma unroll
    for (int e = 0; e < 4; ++e) x[e] = (lo8 ? a[0][0][e] : a[1][1][e]) + dppf<DR8>(lo8 ? a[1][0][e] : a[0][1][e]);
    put_slot(k, i * 4 + v, x);
    __syncthreads();
    if ((i & 3) == v) {
      f4 const s = sum_slot(k, i * 4);
      f4 u;
#pragma unroll
      for (int e = 0; e < 4; ++e) u[e] = dppf<DR8>(s[e]);
      if (lo8) {
        int const p = p0 + 256 * i;
        u32 const rk = L[L_RK + (p >> 5) * 8 + t];
        if (rk) pub_mid(k, MD, s, u, t * 8 + (int)rk - 1, p & 31, F[L_WT + (p >> 5) * 8 + t]);
      }
    }
  };
  // the down projection: activations of 8 slots at a time, straight into the MFMA's columns, each group behind its weights
  auto const mr = rsrcn(MD, 65536);
  u32 const lc = (u32)(((half * 16 + v * 4 + kg) * 2 + (r >> 3)) * 16);
  f4 acc0 = f4{0.f, 0.f, 0.f, 0.f}, acc1 = acc0;
  auto offs = [&](int g, u32 (&o)[8]) {
#pragma unroll
    for (int h = 0; h < 2; ++h) {
      u4 const x = ll4(L + L_RQ + t * 64 + g * 8 + h * 4);
#pragma unroll
      for (int j = 0; j < 4; ++j) o[h * 4 + j] = x[j] + lc;
    }
  };
  auto issue = [&](int g, u4 (&m)[8]) {
    u32 o[8];
    offs(g, o);
#pragma unroll
    for (int j = 0; j < 8; ++j) m[j] = __builtin_amdgcn_raw_buffer_load_b128(mr, (int)o[j], 0, AUXP);
  };
  auto settle = [&](int g, u4 (&m)[8]) {
    u32 o[8];
    offs(g, o);
    int n = 0;
    while (stale_o(m, o, k.par)) {
      if ((++n & 255) == 0 && clk() > k.dl) die(k, site);
      POLLNAP();
#pragma unroll
      for (int j = 0; j < 8; ++j) m[j] = __builtin_amdgcn_raw_buffer_load_b128(mr, (int)o[j], 0, AUXP);
    }
  };
  auto comp = [&](auto G, u4 const (&m)[8]) {
    feach<8>([&](auto J) {
      constexpr int R = ADN + 24 * decltype(G)::value, j = decltype(J)::value;
      float const s = asf(ra<R + 16 + j>() << 23);
      u4 const b = un4(m[j]);
      acc0 = mfma(fp4x8(ra<R + 2 * j>(), s), b, acc0);
      acc1 = mfma(fp4x8(ra<R + 2 * j + 1>(), s), b, acc1);
    });
  };
  std::integral_constant<int, 0> G0;
  std::integral_constant<int, 1> G1;
  std::integral_constant<int, 2> G2;
  std::integral_constant<int, 3> G3;
  auto ldg = [&](int i0, u2 (&wa)[8], u32 (&sd)[8]) {  // the down weights of experts i0 .. i0 + 7 in ordinary registers
#pragma unroll
    for (int j = 0; j < 8; ++j) {
      u32 const so = i0 + j < U ? db(i0 + j < U ? i0 + j : 0) : OOR;
      wa[j] = ldw2(dr, l8, so);
      sd[j] = ldwb(dr, lb1, so);
    }
  };
  auto comp2 = [&](u2 const (&wa)[8], u32 const (&sd)[8], u4 const (&m)[8]) {
#pragma unroll
    for (int j = 0; j < 8; ++j) {
      float const s = asf(sd[j] << 23);
      u4 const b = un4(m[j]);
      acc0 = mfma(fp4x8(wa[j][0], s), b, acc0);
      acc1 = mfma(fp4x8(wa[j][1], s), b, acc1);
    }
  };
  auto fresh = [&](int g, u4 const (&m)[8]) {
    u32 o[8];
    offs(g, o);
    return !stale_o(m, o, k.par);
  };
  // more than 40 experts: the pairs past the fifth first, on their own
#pragma unroll 1
  for (int i = 5; i < np; ++i) {
    f4 const z = f4{0.f, 0.f, 0.f, 0.f};
    f4 a[2][2] = {{z, z}, {z, z}};
    u2 const sc = lsc(i);
    u4 x[8];
#pragma unroll
    for (int s = 0; s < 8; ++s) x[s] = lrc(i, s);
#pragma unroll
    for (int s = 0; s < 8; ++s) rec_run(kb, sc, x[s], a, s);
    fin(i, a);
  }
  {
    auto dna = [&](auto S, u4 (&ma)[8], u4 (&mb)[8]) {  // record s of the last pair but one: experts 2 s, 2 s + 1; then the activations of groups 0 and 1
      constexpr int s = decltype(S)::value;
      dwn(std::integral_constant<int, 2 * s>{});
      dwn(std::integral_constant<int, 2 * s + 1>{});
      if constexpr (s == 7) {
        issue(0, ma);
        issue(1, mb);
      }
    };
    // the down projection of up to 40 experts. A request for activations comes back empty-handed if
    // the slowest workgroup has not written them yet: ask late, and a second time while the group before is multiplied
    auto tail = [&](u4 (&ma)[8], u4 (&mb)[8]) {
      u4 mc[8];
      issue(1, mb);
      settle(0, ma);
      comp(G0, ma);
      issue(2, mc);
      if (U > 8) {
        settle(1, mb);
        comp(G1, mb);
      }
      u2 wa[8];
      u32 sd[8];
      if (U > 32) ldg(32, wa, sd);
      if (U > 16) {
        settle(2, mc);
        issue(3, ma);
        comp(G2, mc);
      }
      if (U > 32) issue(4, mc);
      if (U > 24) {
        settle(3, ma);
        comp(G3, ma);
      }
      if (U > 32) {
        settle(4, mc);
        comp2(wa, sd, mc);
      }
    };
    auto dnb = [&](auto S) {
      constexpr int s = decltype(S)::value;
      if (U > 16) {
        dwn(std::integral_constant<int, 16 + 2 * s>{});
        dwn(std::integral_constant<int, 17 + 2 * s>{});
      }
    };
    // two pairs are on their way at any time
    u2 const s0 = lsc(0);
    u4 x0[8], x1[8];
#pragma unroll
    for (int s = 0; s < 8; ++s) x0[s] = lrc(0, s);
    int const i1 = np > 1 ? 1 : 0;
    u2 const s1 = lsc(i1);
#pragma unroll
    for (int s = 0; s < 8; ++s) x1[s] = lrc(i1, s);
    pairs<0>(k, np, kb, s0, x0, s1, x1, lsc, lrc, dna, dnb, fin, tail);
  }
  u4 a[2];
  {
    auto const rs = rsrc(sld(w.sdn) + ((u32)(o_ * 16 + (half * 4 + v) * 2) << 10));
    a[0] = ldw(rs, l16, 0);
    a[1] = ldw(rs, l16, 1024);
  }
#pragma unroll 1
  for (int i0 = 40; i0 < U; i0 += 8) {
    u2 wb[8];
    u32 se_[8];
    u4 mm[8];
    ldg(i0, wb, se_);
    issue(i0 >> 3, mm);
    settle(i0 >> 3, mm);
    comp2(wb, se_, mm);
  }
  {  // the shared expert (bf16): inputs 256 half + 64 v + 32 (r / 8) + 8 kg ..
    u32 const og[1] = {(u32)((((64 + t) * 32 + half * 16 + v * 4 + (r >> 3) * 2 + (kg >> 1)) * 2 + (kg & 1)) * 16)};
    u4 y[1];
    poll(k, y, rsrc(MD), og, k.par, site);
    u4 const b = un4(y[0]);
    f4 const z = f4{0.f, 0.f, 0.f, 0.f}, c0 = mfma(a[0], b, z), c1 = mfma(a[1], b, z);
    float const g = F[L_SG + t];
    acc0 = ma4(c0, g, acc0);
    acc1 = ma4(c1, g, acc1);
  }
  slf4(F + L_DS + tid * 4, join8(acc0, acc1));
  __syncthreads();
  if (half) {
    if (v == 0) {
      float const *const p = F + L_DS + lane * 4;
      f4 const s = ((llf4(p) + llf4(p + 256)) + llf4(p + 512)) + llf4(p + 768);
      if (r < 8) std4(rsrc(DP), (u32)(((o_ * 8 + t) * 4 + kg) * 16), tf4(s, k.par));
    }
  } else {  // an owner: a stream per wave, lane: row lane / 8, columns 2 (lane % 8), + 1
    int const tr = lane >> 3, i = lane & 7, q = (i >> 1) * 16 + tr, e = (i & 1) * 2;
    u32 const og[1] = {(u32)(((o_ * 8 + tr) * 8 + i) * 8)};
    u2 y[1];
    poll2(k, y, rsrc(DP), og, k.par, site + 1);
    float const *const p = F + L_DS + q * 4 + e;
    float y0 = ((p[0] + p[256]) + p[512]) + p[768], y1 = ((p[1] + p[257]) + p[513]) + p[769];
    y0 += uf(y[0][0]);
    y1 += uf(y[0][1]);
    if (!raw) {
      float *const h = F + L_HL + (tr * 4 + v) * 16 + i * 2;
      float const g = F[L_GATE + tr * 4 + v], h0 = rb(fmaf(y0, g, h[0])), h1 = rb(fmaf(y1, g, h[1]));
      h[0] = h0;
      h[1] = h1;
      std1(rsrc(Hr), (u32)((((v * 128 + k.wid) * 8 + tr) * 8 + i) * 4), tbf(h0, h1, k.par));
    } else if (v == 0) {
      F[L_YL + tr * 16 + i * 2] = y0;
      F[L_YL + tr * 16 + i * 2 + 1] = y1;
    }
  }
  __syncthreads();
}
