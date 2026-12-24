// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// Helpers of the Qwen4 megakernel: loads and stores with their cache scope, bf16, lane exchanges, MFMA, and the
// mailbox protocol.
//
// Mailbox protocol: every 32-bit word one workgroup writes for others carries the parity of its pass in bit 0. A word is
// written exactly once per pass, so a reader knows a fresh word from the previous pass's one without flags, barriers or
// tags: it polls the data itself. A bf16 pair gives up the last mantissa bit of its low half, an fp32 word its last bit.
#pragma once
#include <hip/hip_runtime.h>

#define FI __device__ __forceinline__
typedef unsigned u32;
typedef unsigned long long u64;
typedef unsigned char u8;
typedef unsigned short bf;  // bf16 bits
typedef unsigned u4 __attribute__((ext_vector_type(4)));
typedef unsigned u2 __attribute__((ext_vector_type(2)));
typedef __bf16 bf8v __attribute__((ext_vector_type(8)));
typedef __bf16 bf2v __attribute__((ext_vector_type(2)));
typedef float f4 __attribute__((ext_vector_type(4)));
typedef float f2v __attribute__((ext_vector_type(2)));
#define AS1 __attribute__((address_space(1)))
#define AS4 __attribute__((address_space(4)))

FI float asf(u32 x) { return __uint_as_float(x); }
FI u32 asu(float x) { return __float_as_uint(x); }
// a field of a read-only struct at a uniform address (scalar load)
template <class X>
FI X sld(X const &p) { return *(X const AS4 *)(&p); }

// ---- bf16 ----
FI u32 pack2(float a, float b) { return __builtin_bit_cast(u32, __builtin_convertvector(f2v{a, b}, bf2v)); }
FI float rb(float f) { return (float)(__bf16)f; }
FI float lo(u32 w) { return asf(w << 16); }
FI float hi(u32 w) { return asf(w & 0xffff0000u); }

// ---- memory ----
FI __amdgpu_buffer_rsrc_t rsrc(void const *p) {
  u64 const u = (u64)p;
  u32 const l = (u32)__builtin_amdgcn_readfirstlane((int)(u32)u), h = (u32)__builtin_amdgcn_readfirstlane((int)(u32)(u >> 32));
  return __builtin_amdgcn_make_buffer_rsrc((void *)(((u64)h << 32) | l), (short)0, 0x7ffffff0, 0x00020000);
}
constexpr u32 OOR = 0x7ffffff0u;  // an offset past every record: the load returns zeros without touching memory
FI u4 ldw(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b128(r, (int)vo, (int)so, 2); }   // weights: nontemporal
FI u4 ldd(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b128(r, (int)vo, (int)so, 16); }  // others' data: past the L1
FI u4 ldp(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b128(r, (int)vo, (int)so, 0); }   // read-only, cached
FI u2 ldw2(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b64(r, (int)vo, (int)so, 2); }
FI u2 ldp2(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b64(r, (int)vo, (int)so, 0); }
FI u32 ldp1(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b32(r, (int)vo, (int)so, 0); }
FI u32 ldd1(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b32(r, (int)vo, (int)so, 16); }
FI u32 ldwb(__amdgpu_buffer_rsrc_t r, u32 vo, u32 so) { return __builtin_amdgcn_raw_buffer_load_b8(r, (int)vo, (int)so, 2); }
// stores other workgroups read: device scope
FI void std4(__amdgpu_buffer_rsrc_t r, u32 vo, u4 v) { __builtin_amdgcn_raw_buffer_store_b128(v, r, (int)vo, 0, 16); }
FI void std2(__amdgpu_buffer_rsrc_t r, u32 vo, u2 v) { __builtin_amdgcn_raw_buffer_store_b64(v, r, (int)vo, 0, 16); }
FI void std1(__amdgpu_buffer_rsrc_t r, u32 vo, u32 v) { __builtin_amdgcn_raw_buffer_store_b32(v, r, (int)vo, 0, 16); }
FI void std16(__amdgpu_buffer_rsrc_t r, u32 vo, u32 v) { __builtin_amdgcn_raw_buffer_store_b16((unsigned short)v, r, (int)vo, 0, 16); }

// ---- lane exchanges ----
FI u32 dppm(u32 x, int) = delete;
template <int C>
FI u32 dpp(u32 x) { return (u32)__builtin_amdgcn_mov_dpp((int)x, C, 0xf, 0xf, 1); }
template <int C>
FI float dppf(float x) { return asf(dpp<C>(asu(x))); }
constexpr int DX1 = 0xB1, DX2 = 0x4E, DR4 = 0x124, DR8 = 0x128;  // lane ^ 1, ^ 2, rotate by 4 / 8 inside 16 lanes
FI void swap16(u32 &a, u32 &b) { u2 const r = __builtin_bit_cast(u2, __builtin_amdgcn_permlane16_swap(a, b, 0, 0)); a = r[0]; b = r[1]; }
FI void swap32(u32 &a, u32 &b) { u2 const r = __builtin_bit_cast(u2, __builtin_amdgcn_permlane32_swap(a, b, 0, 0)); a = r[0]; b = r[1]; }
FI float sx16(float x) { u32 a = asu(x), b = a; swap16(a, b); return asf(a) + asf(b); }
FI float sx32(float x) { u32 a = asu(x), b = a; swap32(a, b); return asf(a) + asf(b); }
FI u32 mx16(u32 x) { u32 a = x, b = x; swap16(a, b); return a > b ? a : b; }
FI u32 mx32(u32 x) { u32 a = x, b = x; swap32(a, b); return a > b ? a : b; }
FI u32 umx(u32 a, u32 b) { return a > b ? a : b; }
// sum over the 16 lanes of a row: every lane gets the same bits (the rotation by 4 acts on data of period 8)
FI float row_sum(float x) {
  x += dppf<DR8>(x);
  x += dppf<DR4>(x);
  x += dppf<DX2>(x);
  x += dppf<DX1>(x);
  return x;
}
FI float wave_sum(float x) { return row_sum(sx16(sx32(x))); }
FI float row_max(float x) {
  x = fmaxf(x, dppf<DR8>(x));
  x = fmaxf(x, dppf<DR4>(x));
  x = fmaxf(x, dppf<DX2>(x));
  return fmaxf(x, dppf<DX1>(x));
}
FI u32 wave_umax(u32 x) {
  x = mx16(mx32(x));
  x = umx(x, dpp<DR8>(x));
  x = umx(x, dpp<DR4>(x));
  x = umx(x, dpp<DX2>(x));
  return umx(x, dpp<DX1>(x));
}

// ---- math ----
FI float rsq(float x) { return __builtin_amdgcn_rsqf(x); }
FI float ex(float x) { return __builtin_amdgcn_exp2f(x * 1.4426950408889634f); }
FI float sg(float x) { return __builtin_amdgcn_rcpf(1.f + ex(-x)); }  // sigmoid
FI f4 mfma(u4 a, u4 b, f4 c) { return __builtin_amdgcn_mfma_f32_16x16x32_bf16(__builtin_bit_cast(bf8v, a), __builtin_bit_cast(bf8v, b), c, 0, 0, 0); }
FI float dot2bf(u32 x, float c) {  // c + x0^2 + x1^2 of a bf16 pair
  bf2v const a = __builtin_bit_cast(bf2v, x);
  return __builtin_amdgcn_fdot2_f32_bf16(a, a, c, false);
}
// 8 MXFP4 values (one dword) with their block's scale byte -> bf16
FI u4 fp4x8(u32 w, float s) {
  bf2v const a = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp4(w, s, 0), b = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp4(w, s, 1);
  bf2v const c = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp4(w, s, 2), d = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp4(w, s, 3);
  return u4{__builtin_bit_cast(u32, a), __builtin_bit_cast(u32, b), __builtin_bit_cast(u32, c), __builtin_bit_cast(u32, d)};
}

// 8 MXFP8 values (two dwords) with their block's scale -> bf16
FI u4 fp8x8(u32 w0, u32 w1, float s) {
  bf2v const a = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp8(w0, s, 0), b = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp8(w0, s, 1);
  bf2v const c = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp8(w1, s, 0), d = __builtin_amdgcn_cvt_scalef32_pk_bf16_fp8(w1, s, 1);
  return u4{__builtin_bit_cast(u32, a), __builtin_bit_cast(u32, b), __builtin_bit_cast(u32, c), __builtin_bit_cast(u32, d)};
}

// ---- mailbox words ----
FI u32 tbf(float a, float b, u32 par) {  // bf16 pair; the low half rounded to 6 mantissa bits
  u32 const l = (asu(a) + 0x10000u) >> 16;
  return (l & 0xfffeu) | (pack2(a, b) & 0xffff0000u) | par;
}
FI u32 tf(float a, u32 par) { return (asu(a) & ~1u) | par; }
FI float uf(u32 w) { return asf(w & ~1u); }
FI u4 tf4(f4 a, u32 par) { return u4{tf(a[0], par), tf(a[1], par), tf(a[2], par), tf(a[3], par)}; }
FI u4 un4(u4 a) { return a & ~1u; }

FI u64 clk() { return __builtin_amdgcn_s_memrealtime(); }
