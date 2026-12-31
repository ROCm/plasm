/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
#include "c1_kv4.h"
#include <string.h>
static float f32(uint32_t u) { float f; memcpy(&f, &u, 4); return f; }
static uint32_t bits(float f) { uint32_t u; memcpy(&u, &f, 4); return u; }
static float bf(uint16_t v) { return f32((uint32_t)v << 16); }
static float two(int e) { return f32((uint32_t)(e + 127) << 23); }                          /* 2^e, -126 .. 127 */
/* E4M3, nearest, ties to even, at most 448. Adding 2^k rounds the float to steps of 2^(k-23), with the rounding of the FPU itself. */
static uint8_t e4m3(float x) {
    uint32_t u = bits(x), s = u >> 24 & 0x80; float a = f32(u & 0x7FFFFFFF); if (!(a < 448)) return (uint8_t)(s | 0x7E);
    int e = (int)(bits(a) >> 23) - 127; if (e < -6) e = -6;                                  /* below 2^-6 the step stays 2^-9 */
    volatile float big = two(e + 20), sum = a + big; int n = (int)((sum - big)*two(3 - e));  /* 0 .. 16 steps of 2^(e-3); 16 carries into the next exponent */
    return (uint8_t)(s | (uint32_t)((e + 6)*8 + n));
}
static float of_e4m3(uint8_t b) { int e = b >> 3 & 15, m = b & 7; float a = e ? (float)(8 + m)*two(e - 10) : (float)m*two(-9); return b & 0x80 ? -a : a; }
static const float half[8] = {0, .5f, 1, 1.5f, 2, 3, 4, 6};
static uint8_t e2m1(float x) {                                                               /* the nearest of half[], a tie goes to the even code */
    float a = f32(bits(x) & 0x7FFFFFFF); int i = 0; while (i < 7 && (a > (half[i] + half[i + 1])/2 || (a == (half[i] + half[i + 1])/2 && i & 1))) i++;
    return (uint8_t)(i | (bits(x) >> 28 & 8));
}
static float top(const uint16_t *v, int n) { uint16_t m = 0; for (int i = 0; i < n; i++) if ((v[i] & 0x7FFF) > m) m = v[i] & 0x7FFF; return bf(m); }
void c1_window_row(const uint16_t v[512], uint8_t data[512], uint8_t scale[16]) {
    for (int g = 0; g < 16; g++, v += 32, data += 32) {
        float m = top(v, 32); uint32_t u = bits((m > 1e-10f ? m : 1e-10f)/448); int c = (int)(u >> 23) + ((u & 0x7FFFFF) != 0);   /* the power of two at or above it */
        c = c < 1 ? 1 : c > 254 ? 254 : c; scale[g] = (uint8_t)c; for (int i = 0; i < 32; i++) data[i] = e4m3(c == 254 ? bf(v[i])*two(-64)*two(-63) : bf(v[i])*two(127 - c));
    }
}
void c1_main_row(const uint16_t v[512], uint8_t data[256], uint8_t scale[32]) {
    for (int g = 0; g < 32; g++, v += 16, data += 8) {
        float m = top(v, 16), least = 6*two(-9), q = (m > least ? m : least)*(1.0f/6.0f); scale[g] = e4m3(q); float s = of_e4m3(scale[g]);
        for (int i = 0; i < 8; i++) data[i] = (uint8_t)(e2m1(bf(v[2*i])/s) | e2m1(bf(v[2*i + 1])/s) << 4);
    }
}
static uint16_t to_bf(float f) { return (uint16_t)(bits(f) >> 16); }
void c1_window_back(const uint8_t data[512], const uint8_t scale[16], uint16_t v[512]) {
    for (int i = 0; i < 512; i++) { int c = scale[i/32]; float f = of_e4m3(data[i]); v[i] = to_bf(c > 127 ? f*two(c - 127) : f*two(-1)*two(c - 126)); }
}
void c1_main_back(const uint8_t data[256], const uint8_t scale[32], uint16_t v[512]) {
    for (int i = 0; i < 512; i++) { int n = data[i/2] >> 4*(i & 1); float f = half[n & 7]*of_e4m3(scale[i/16]); v[i] = to_bf(n & 8 ? -f : f); }
}
