// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Number formats and weight layouts of the one-launch step, share of one rank (C1_FFN_COLS expert columns, padded to C1_FFN_PAD). */
#ifndef C1_PACK_H
#define C1_PACK_H
#include "step1_c1.h"
#include <math.h>
#include <stdint.h>
#include <string.h>
static inline float c1_bf(uint16_t v) { uint32_t u = (uint32_t)v << 16; float f; memcpy(&f, &u, 4); return f; }
static inline uint16_t c1_tobf(float f) {                              /* ties to even */
    uint32_t u; memcpy(&u, &f, 4);
    if ((u & 0x7FFFFFFF) > 0x7F800000) return 0x7FC0;
    return (uint16_t)((u + 0x7FFF + ((u >> 16) & 1)) >> 16);
}
static inline uint8_t c1_toe4m3(float x) {                             /* |x| <= 448, ties to even */
    uint32_t u; memcpy(&u, &x, 4); uint8_t s = (uint8_t)(u >> 24 & 0x80); float a = fabsf(x);
    if (a < 0.015625f) return s | (uint8_t)lrintf(a*512.0f);           /* below 2^-6: steps of 2^-9, 8 rolls into the first normal */
    memcpy(&u, &a, 4); u += 0x7FFFF + ((u >> 20) & 1); u >>= 20;
    return s | (uint8_t)(u - (120 << 3));
}
/* w[n][kb] rows of packed FP4 bytes -> 16-row tiles: [n/16][kb/32][2][16 rows][16 B] */
static inline void c1_shuffle_row(uint8_t *out, const uint8_t *src, size_t row, size_t kb) {
    uint8_t *t = out + row/16*16*kb + row%16*16;
    for (size_t x = 0; x < kb; x += 16) { if (src) memcpy(t + x*16, src + x, 16); else memset(t + x*16, 0, 16); }
}
/* scales[n][ks] -> [n/32][ks/4][32 rows][4] */
static inline void c1_scale_row(uint8_t *out, const uint8_t *src, size_t row, size_t ks, size_t have) {
    uint8_t *t = out + row/32*32*ks + row%32*4;
    for (size_t q = 0; q < ks; q++) t[q/4*128 + q%4] = src && q < have ? src[q] : 127;
}
/* One routed expert: gate and up rows [2304][2560] FP4, their scales [2304][160]; rows lo .. lo+C1_FFN_COLS-1 are this rank's. */
static inline void c1_pack_gu(uint8_t *w, uint8_t *s, const uint8_t *g, const uint8_t *gs, const uint8_t *u, const uint8_t *us, size_t lo) {
    for (size_t i = 0; i < C1_FFN_PAD; i++) for (int k = 0; k < 2; k++) {
        const uint8_t *a = k ? u : g, *b = k ? us : gs;
        c1_shuffle_row(w, i < C1_FFN_COLS ? a + (lo + i)*2560 : NULL, 2*i + k, 2560);
        c1_scale_row(s, i < C1_FFN_COLS ? b + (lo + i)*160 : NULL, 2*i + k, 160, 160);
    }
}
/* Down weights [5120][1152] FP4, scales [5120][72]; columns lo .. lo+C1_FFN_COLS-1 are this rank's. */
static inline void c1_pack_dn(uint8_t *w, uint8_t *s, const uint8_t *d, const uint8_t *ds, size_t lo) {
    for (size_t r = 0; r < 5120; r++) {
        uint8_t row[C1_FFN_PAD/2] = {0}; memcpy(row, d + r*1152 + lo/2, C1_FFN_COLS/2);
        c1_shuffle_row(w, row, r, C1_FFN_PAD/2); c1_scale_row(s, ds + r*72 + lo/32, r, C1_FFN_PAD/32, C1_FFN_COLS/32);
    }
}
/* The shared expert, FP8 with 32 x 32 scales: units of 32 lanes x 64 B + 32 x 4 scales. Gate/up units first, then the down units
 * (18 x 160 and 320 x 5 for 576 columns, 9 x 160 and 320 x 3 for 288). */
static inline void c1_pack_shared(uint8_t *out, const uint8_t *g, const uint8_t *gs, const uint8_t *u, const uint8_t *us, const uint8_t *d, const uint8_t *ds, size_t lo) {
    for (size_t t = 0; t < C1_FFN_COLS/8; t++) for (size_t k = 0; k < 40; k++) {
        uint8_t *p = out + ((t/4*40 + k)*4 + t%4)*2176;
        for (size_t l = 0; l < 32; l++) {
            size_t r = l%16, row = lo + t*8 + r%8; const uint8_t *w = (r < 8 ? g : u) + row*5120 + k*128 + l/16*16, *s = (r < 8 ? gs : us) + row/32*160 + k*4;
            for (size_t c = 0; c < 4; c++) memcpy(p + l*64 + c*16, w + c*32, 16);
            memcpy(p + 2048 + l*4, s, 4);
        }
    }
    for (size_t t = 0; t < 320; t++) for (size_t k = 0; k < (C1_FFN_COLS + 127)/128; k++) {
        uint8_t *p = out + (C1_FFN_COLS*5 + t*((C1_FFN_COLS + 127)/128) + k)*2176;
        for (size_t l = 0; l < 32; l++) {
            size_t row = t*16 + l%16;
            for (size_t c = 0; c < 4; c++) { size_t x = k*128 + l/16*16 + c*32; if (x < C1_FFN_COLS) memcpy(p + l*64 + c*16, d + row*2304 + lo + x, 16); else memset(p + l*64 + c*16, 0, 16); }
            for (size_t q = 0; q < 4; q++) p[2048 + l*4 + q] = k*4 + q < C1_FFN_COLS/32 ? ds[row/32*72 + lo/32 + k*4 + q] : 127;
        }
    }
}
/* Head share [C1_HEAD_ROWS][5120] bf16 -> [C1_HEAD_TILES tiles][40 steps][32 lanes x 64 B FP8, 16 rows x 4 scales]; t = one tile. */
static inline void c1_pack_head(uint8_t *out, const uint16_t *w, size_t t) {
    for (size_t k = 0; k < 40; k++) for (size_t r = 0; r < 16; r++) for (size_t q = 0; q < 4; q++) {
        const uint16_t *x = w + (t*16 + r)*5120 + k*128 + q*32; float a = 0; int e; uint8_t *p = out + (t*40 + k)*2112;
        for (int i = 0; i < 32; i++) a = fmaxf(a, fabsf(c1_bf(x[i])));
        float m = frexpf(fmaxf(a, 1e-10f)/448.0f, &e); int c = e - (m == 0.5f) + 127; c = c < 1 ? 1 : c > 254 ? 254 : c;
        for (int i = 0; i < 32; i++) p[((size_t)(i/16)*16 + r)*64 + q*16 + (size_t)(i%16)] = c1_toe4m3(fminf(fmaxf(ldexpf(c1_bf(x[i]), 127 - c), -448.0f), 448.0f));
        p[2048 + r*4 + q] = (uint8_t)c;
    }
}
#endif
