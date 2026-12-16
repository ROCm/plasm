#pragma once
#include <stdint.h>

/* Exact inverse frequencies for rope_theta = 1e7, rotary_dim = 64 */
static const uint32_t g_rope_inv_freq_bits[32] = {
    0x3f800000u, 0x3f1ab32bu, 0x3ebaf81au, 0x3e61f836u,
    0x3e088d77u, 0x3da50957u, 0x3d47763fu, 0x3cf11176u,
    0x3c91ad39u, 0x3c301052u, 0x3bd4ca14u, 0x3b80967du,
    0x3b1b690du, 0x3abbd3ecu, 0x3a6301e2u, 0x3a092e02u,
    0x39a5cb5fu, 0x394860c1u, 0x38f22ce3u, 0x3892587fu,
    0x3830df51u, 0x37d5c442u, 0x37812dacu, 0x371c1fc4u,
    0x36bcb0c1u, 0x36640cc6u, 0x3609cf4bu, 0x35a68e4cu,
    0x35494c56u, 0x34f3499cu, 0x3493048eu, 0x3431af44u,
};

static inline float mm_rope_frequency(unsigned i) {
    union { uint32_t u; float f; } v;
    v.u = g_rope_inv_freq_bits[i];
    return v.f;
}

/* Freestanding double-precision range reduction + degree-11 minimax sin/cos (<1e-7 f32 error) */
static inline void mm_rope_sincos(double x, float *out_sin, float *out_cos) {
    const double inv_pi2 = 0.63661977236758134308;     /* 2 / pi */
    const double pi2_hi  = 1.57079632673412561417;     /* pi/2 hi */
    const double pi2_lo  = 6.07710050650619224932e-11; /* pi/2 lo */
    double kd = x * inv_pi2;
    int64_t k = (kd >= 0.0) ? (int64_t)(kd + 0.5) : (int64_t)(kd - 0.5);
    double r = (x - (double)k * pi2_hi) - (double)k * pi2_lo;
    double r2 = r * r;
    double s = r * (1.0 + r2 * (-1.66666666666666324348e-1
                  + r2 * ( 8.33333333332248946124e-3
                  + r2 * (-1.98412698298579493134e-4
                  + r2 * ( 2.75573137070700676789e-6
                  + r2 * (-2.50507602534068634195e-8))))));
    double c = 1.0 + r2 * (-0.5
                  + r2 * ( 4.16666666666666019037e-2
                  + r2 * (-1.38888888888741095749e-3
                  + r2 * ( 2.48015872894767294178e-5
                  + r2 * (-2.75573143513906633035e-7
                  + r2 * ( 2.08757232129817482790e-9))))));
    switch ((uint32_t)k & 3u) {
        case 0u: *out_sin = (float)s;  *out_cos = (float)c;  break;
        case 1u: *out_sin = (float)c;  *out_cos = (float)-s; break;
        case 2u: *out_sin = (float)-s; *out_cos = (float)-c; break;
        default: *out_sin = (float)-c; *out_cos = (float)s;  break;
    }
}
