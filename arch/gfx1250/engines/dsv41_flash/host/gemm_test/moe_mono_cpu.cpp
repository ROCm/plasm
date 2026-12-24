// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// Runs the kernel source on the CPU model and compares with the scalar CPU references of the separate kernels.
// cpu_check M E mode [fault] [slow]   slow: 1 shared groups, 2 one router group, 3 one gate/up group start 0.3 s late
//   mode: 0 random, 1 all tokens equal (duplicate experts), 2 ties, 3 masked experts, 4 push output, 5 push output with an addend that is cleared
//   fault: 1..3 a producer goes missing, 4 unsupported shape, 5 as 2, then a launch on stale sync, then clear sync and run on,
//   6 stale error word with every counter already at its target
#include <sys/mman.h>
#include <pthread.h>
#include <unistd.h>
#include <vector>
#define MM_CPU
#include "dsv41_moe_mono_m16.cpp"
#undef _Static_assert
#define _Static_assert static_assert
#include "dsv41_moe_abi.h"
extern "C" int dsv41_moe_gu_w4a8_sh_cpu_ref(const Dsv41MoeGuSharedArgs*);
extern "C" int dsv41_moe_dn_w4a8_sh_cpu_ref(const Dsv41MoeDnSharedArgs*, int);
extern "C" uint16_t dsv41_bf16_canon_u16(float);
#define CHECK(x) do { if (!(x)) { fprintf(stderr, "CHECK line %d: %s\n", __LINE__, #x); exit(3); } } while (0)
static Dsv41MoeMonoArgs A;
static u32 g_seed, g_slow;
static u64 rs;
static u32 rnd() { rs ^= rs << 13; rs ^= rs >> 7; rs ^= rs << 17; return (u32)(rs >> 16); }
struct Buf { u8* p; size_t n; };
static std::vector<Buf> bufs;
static u8* mem(size_t n, int fill = -1) {
    u8* p = (u8*)mmap(nullptr, n + 8192, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
    CHECK(p != MAP_FAILED);
    memset(p, 0xA5, 4096); memset(p + 4096 + n, 0xA5, 4096);
    if (fill >= 0) memset(p + 4096, fill, n);
    bufs.push_back({p, n});
    return p + 4096;
}
static void guards() { for (auto& b : bufs) for (int i = 0; i < 4096; i++) CHECK(b.p[i] == 0xA5 && b.p[4096 + b.n + i] == 0xA5); }
static void fp8_fill(u8* p, size_t n) { static const u8 t[16] = {0x28, 0x30, 0x34, 0x38, 0x3C, 0x40, 0x44, 0x20, 0xA8, 0xB0, 0xB4, 0xB8, 0xBC, 0xC0, 0xC4, 0xA0}; for (size_t i = 0; i < n; i++) p[i] = t[rnd() & 15]; }
static void sc_fill(u8* p, size_t n, int lo) { for (size_t i = 0; i < n; i++) p[i] = (u8)(lo + rnd() % 3); }
// row-major fp4 rows of kb bytes and scales -> 16 x K128 tiles
static void tile(const u8* w, const u8* s, u32 rows, u32 kb, u8* o, u8* os) {
    for (u32 r = 0; r < rows; r++) for (u32 k = 0; k < kb / 64; k++) {
        const u8* p = w + (size_t)r * kb + k * 64;
        u8* d = o + (size_t)(r / 16) * 16 * kb + k * 1024 + (r & 15) * 16;
        memcpy(d, p, 16); memcpy(d + 512, p + 16, 16); memcpy(d + 256, p + 32, 16); memcpy(d + 768, p + 48, 16);
        memcpy(os + (size_t)(r / 16) * 16 * (kb / 16) + k * 64 + (r & 15) * 4, s + (size_t)r * (kb / 16) + k * 4, 4);
    }
}
static thread_local u32 t_wg;
static thread_local Lds* t_lds;
static void body(int tid) { mm_entry(A, t_wg, (u32)tid, *t_lds); sim::block(sim::DONE); }
static void* worker(void* v) {
    t_wg = (u32)(size_t)v;
    u32 s = (t_wg + 1) * 2654435761u ^ g_seed;
    usleep(s >> 21);
    if ((g_slow == 1 && t_wg < 16) || (g_slow == 2 && t_wg == 21) || (g_slow == 3 && t_wg == 40 + 36 + 9)) usleep(300000);
    t_lds = (Lds*)aligned_alloc(64, (sizeof(Lds) + 63) & ~63ull);
    memset((void*)t_lds, 0xEE, sizeof(Lds));
    sim::run_group((void (*)(int))body, s);
    free(t_lds);
    return nullptr;
}
static void launch() {
    pthread_t th[256];
    for (size_t i = 0; i < 256; i++) CHECK(!pthread_create(&th[i], nullptr, worker, (void*)i));
    for (auto& t : th) pthread_join(t, nullptr);
}
int main(int argc, char** argv) {
    const u32 M = atoi(argv[1]), E = atoi(argv[2]), mode = argc > 3 ? atoi(argv[3]) : 0, fault = argc > 4 ? atoi(argv[4]) : 0, K = E == 384 ? 6 : 3;
    g_slow = argc > 5 ? atoi(argv[5]) : 0;
    rs = 0x9E3779B97F4A7C15ull ^ (M * 131 + E * 7 + mode);
    const u32 H = MM_H, I = MM_I;
    const size_t gw = (size_t)I * H / 2, gs = (size_t)I * H / 32, dw = (size_t)H * 320, ds = (size_t)H * 20;
    auto bf = [&](float f) { u32 b = f2u(f); return (uint16_t)(b >> 16); };
    auto* xn = (uint16_t*)mem(M * H * 2); auto* rw = (uint16_t*)mem((size_t)E * H * 2);
    for (u32 t = 0; t < M; t++) for (u32 h = 0; h < H; h++) xn[t * H + h] = mode == 1 && t ? xn[h] : bf(((int)(rnd() % 2001) - 1000) / 1000.f);
    for (size_t i = 0; i < (size_t)E * H; i++) rw[i] = mode == 2 ? 0 : bf(((int)(rnd() % 2001) - 1000) / 20000.f);
    auto* bias = (float*)mem(E * 4);
    for (u32 e = 0; e < E; e++) bias[e] = mode == 3 && e % 5 ? -INFINITY : mode == 2 ? 0.f : (rnd() % 100) * 1e-3f;
    A = {};
    A.xn = xn; A.rw = rw; A.bias = bias; A.part = (float*)mem(M * E * 4, 0xFF);
    u8 *x = mem(M * H), *xs = mem(M * H / 32); fp8_fill(x, M * H); sc_fill(xs, M * H / 32, 120); A.x = x; A.xs = xs;
    u8 *sw1 = mem(I * H), *sw3 = mem(I * H), *sw1s = mem(18 * 160), *sw3s = mem(18 * 160), *sw2 = mem(H * 640), *sw2s = mem(160 * 20);
    fp8_fill(sw1, I * H); fp8_fill(sw3, I * H); fp8_fill(sw2, H * 640); sc_fill(sw1s, 2880, 119); sc_fill(sw3s, 2880, 119); sc_fill(sw2s, 3200, 119);
    for (u32 r = 0; r < H; r++) memset(sw2 + r * 640 + 576, 0, 64);
    for (u32 r = 0; r < 160; r++) sw2s[r * 20 + 18] = sw2s[r * 20 + 19] = 127;
    A.sw1 = sw1; A.sw3 = sw3; A.sw1s = sw1s; A.sw3s = sw3s; A.sw2 = sw2; A.sw2s = sw2s;
    u8 *w1 = mem(E * gw), *w1s = mem(E * gs), *w3 = mem(E * gw), *w3s = mem(E * gs), *w2 = mem(E * dw), *w2s = mem(E * ds);
    A.w1 = w1; A.w1s = w1s; A.w3 = w3; A.w3s = w3s; A.w2 = w2; A.w2s = w2s;
    A.mid = mem(112 * 640, 0xFF); A.mids = mem(112 * 20, 0xFF); A.sync = (u32*)mem(MM_SYNC_BYTES, 0);
    A.out = (float*)mem(M * H * 4, 0xFF); A.topk_ids = (int*)mem(M * K * 4, 0xFF); A.topk_w = (float*)mem(M * K * 4, 0xFF);
    for (int d = 0; d < 4; d++) A.dst[d] = (u64)mem(M * H * 2, 0xFF);
    A.M = M; A.E = E; A.top_k = K; A.gate_temp = mode == 3 ? 0.7f : 1.f; A.route_scale = 1.5f; A.n_dst = 3; A.dst_ld = H;
    A.out_mode = mode >= 4 ? MM_OUT_PUSH : MM_OUT_F32; A.timeout_ticks = 4000000000u; if (mode == 5) { A.add2 = (float*)mem(M * H * 4); A.flags = MM_FLAG_ZERO_ADD2; A.dst_ld = 0; }
    // router reference
    std::vector<int> ids(M * K); std::vector<float> wt(M * K);
    for (u32 t = 0; t < M; t++) {
        std::vector<float> p(E);
        for (u32 e = 0; e < E; e++) {
            float s = 0;
            for (int w = 0; w < 8; w++) { float c = 0; for (int k = 0; k < 20; k++) { double d = 0; for (int q = 0; q < 32; q++) { size_t i = w * 640 + k * 32 + q; d += (double)u2f((u32)xn[t * H + i] << 16) * u2f((u32)rw[(size_t)e * H + i] << 16); } c = (float)(d + c); } s += c; }
            p[e] = sqrtf(log1pf(expf(-fabsf(s / A.gate_temp))) + fmaxf(s / A.gate_temp, 0));
        }
        std::vector<char> used(E); float sum = 0;
        for (u32 k = 0; k < K; k++) { int b = -1; for (u32 e = 0; e < E; e++) if (!used[e] && (b < 0 || p[e] + bias[e] > p[b] + bias[b])) b = e; used[b] = 1; ids[t * K + k] = b; wt[t * K + k] = p[b]; sum += p[b]; }
        for (u32 k = 0; k < K; k++) wt[t * K + k] = wt[t * K + k] / sum * A.route_scale;
    }
    // experts in use: row-major copies for the reference, tiles for the kernel
    std::vector<u8> r1(M * K * gw), r1s(M * K * gs), r3(M * K * gw), r3s(M * K * gs), r2(M * K * dw), r2s(M * K * ds);
    for (u32 p = 0; p < M * K; p++) {
        const int e = ids[p]; const u64 keep = rs; rs = 0x1234567ull * (e + 1) + 99;
        auto f4 = [&](u8* q, size_t n) { for (size_t i = 0; i < n; i++) q[i] = (u8)rnd(); };
        f4(&r1[p * gw], gw); f4(&r3[p * gw], gw); f4(&r2[p * dw], dw); sc_fill(&r1s[p * gs], gs, 119); sc_fill(&r3s[p * gs], gs, 119); sc_fill(&r2s[p * ds], ds, 119);
        for (u32 r = 0; r < H; r++) { memset(&r2[p * dw + r * 320 + 288], 0, 32); memset(&r2s[p * ds + r * 20 + 18], 127, 2); }
        tile(&r1[p * gw], &r1s[p * gs], I, H / 2, w1 + e * gw, w1s + e * gs); tile(&r3[p * gw], &r3s[p * gs], I, H / 2, w3 + e * gw, w3s + e * gs);
        tile(&r2[p * dw], &r2s[p * ds], H, 320, w2 + e * dw, w2s + e * ds);
        rs = keep;
    }
    if (fault) {                                       // a producer goes missing: every group must leave, with the error word set
        A.timeout_ticks = 100000000u;                  // 1 s
        if (fault == 1) A.sync[LINE * 0] = 0xFFFFFF00u; else if (fault == 2) A.sync[LINE * 16] = 0x1000u; else A.sync[LINE * 48] = fault == 3 ? 0x1000u : 0u;
        if (fault == 4) A.top_k = K + 1;
        if (fault == 6) { A.sync[0] = 0; A.sync[LINE * 48] = 18 * M; A.sync[MM_ERR_WORD] = 1; for (u32 t = 0; t < M; t++) A.sync[LINE * t] = E / 16, A.sync[LINE * (16 + t)] = 18 * K + 40 - 6 * K; }
        if (fault == 5) A.sync[LINE * 0] = 0, A.sync[LINE * 16] = 0x1000u, A.sync[LINE * 48] = 0;
        launch(); guards();
        CHECK(A.sync[MM_ERR_WORD] & (fault == 4 ? 2 : 1));
        if (fault == 4 && mode >= 4) for (u32 i = 0; i < M * H; i++) CHECK(!((uint16_t*)A.dst[0])[i] && !((uint16_t*)A.dst[2])[i] && ((uint16_t*)A.dst[3])[i] == 0xFFFF);
        if (fault == 6 && mode >= 4) for (u32 i = 0; i < M * H; i++) CHECK(!((uint16_t*)A.dst[0])[i]);
        size_t un = 0; if (mode >= 4) for (u32 i = 0; i < M * H / 2; i++) un += ((u32*)A.dst[0])[i] == 0xFFFFFFFFu;
        CHECK(!un);
        printf("PASS fault=%u M=%u E=%u mode=%u err=%u unwritten=%zu\n", fault, M, E, mode, A.sync[MM_ERR_WORD], un);
        if (fault != 5) return 0;
        if (mode >= 4) memset((void*)A.dst[0], 0xFF, M * H * 2);
        launch(); guards(); CHECK(A.sync[MM_ERR_WORD] & 1);          // stale sync: still an error, and only zero words
        if (mode >= 4) for (u32 i = 0; i < M * H; i++) CHECK(!((uint16_t*)A.dst[0])[i]);
        memset(A.sync, 0, MM_SYNC_BYTES); A.timeout_ticks = 4000000000u;
    }
    std::vector<Dsv41MoeTask> tk(M * K); memset(tk.data(), 0, tk.size() * sizeof tk[0]);
    for (u32 p = 0; p < M * K; p++) { tk[p].expert_id = tk[p].slot_id = p; tk[p].n_toks = 1; tk[p].tok_indices[0] = p / K; tk[p].tok_weights[0] = wt[p]; tk[p].pick_indices[0] = p; }
    std::vector<u8> mid((M * K + 1) * 16 * 640), mids((M * K + 1) * 16 * 20); std::vector<float> ref(M * H);
    Dsv41MoeGuSharedArgs g{}; auto& b = g.base;
    b.x_fp8 = (u64)x; b.x_scale = (u64)xs; b.w1_fp4 = (u64)r1.data(); b.w1_scale = (u64)r1s.data(); b.w3_fp4 = (u64)r3.data(); b.w3_scale = (u64)r3s.data(); b.task_list = (u64)tk.data();
    b.out_mid_fp8 = (u64)mid.data(); b.out_mid_scale = (u64)mids.data(); b.n_tasks = M * K; b.H = H; b.I_local = I; b.mid_k_stride = 640; b.mid_s_stride = 20; b.exp_w_stride = gw; b.exp_s_stride = gs; b.flags = DSV41_MOE_GU_FLAG_PAD_K640;
    g.sh_w1_ptr = (u64)sw1; g.sh_w1s_ptr = (u64)sw1s; g.sh_w3_ptr = (u64)sw3; g.sh_w3s_ptr = (u64)sw3s; g.sh_M = M;
    CHECK(!dsv41_moe_gu_w4a8_sh_cpu_ref(&g));
    Dsv41MoeDnSharedArgs d{}; auto& c = d.base;
    c.mid_fp8 = b.out_mid_fp8; c.mid_scale = b.out_mid_scale; c.w2_fp4 = (u64)r2.data(); c.w2_scale = (u64)r2s.data(); c.task_list = b.task_list; c.out_ptr = (u64)ref.data(); c.n_tasks = M * K; c.H = H; c.I_local = I;
    c.mid_k_stride = 640; c.mid_s_stride = 20; c.exp_w_stride = dw; c.exp_s_stride = ds; c.out_mode = DSV41_MOE_DN_OUT_ATOMIC_F32; c.w2_row_bytes = 320; c.w2_s_row_bytes = 20; d.sh_w2_ptr = (u64)sw2; d.sh_w2s_ptr = (u64)sw2s; d.sh_M = M;
    CHECK(!dsv41_moe_dn_w4a8_sh_cpu_ref(&d, 1));
    std::vector<float> prev; double worst = 0, midbad = 0;
    for (int rep = 0; rep < 2; rep++) {                // the second launch runs on the sync words the first one left
        g_seed = rnd();
        memset(A.part, 0xFF, M * E * 4); memset(A.mid, 0xFF, 112 * 640); memset(A.mids, 0xFF, 112 * 20); memset(A.out, 0xFF, M * H * 4);
        std::vector<float> ad(M * H); if (A.add2) for (auto& v : ad) v = ((int)(rnd() % 2001) - 1000) / 50.f; if (A.add2) memcpy(A.add2, ad.data(), M * H * 4);
        launch(); guards();
        if (A.add2) for (u32 i = 0; i < M * H; i++) CHECK(A.add2[i] == 0.f);
        for (u32 i = 0; i < MM_SYNC_BYTES / 4; i++) CHECK(A.sync[i] == 0);
        for (u32 p = 0; p < M * K; p++) CHECK(A.topk_ids[p] == ids[p] && fabsf(A.topk_w[p] - wt[p]) < 2e-5f);
        size_t diff = 0, tot = 0;
        for (u32 t = 0; t < M; t++) for (u32 k = 0; k <= K; k++) {
            const u8 *m0 = &mid[(k < K ? (t * K + k) * 16 : M * K * 16 + t) * 640], *m1 = A.mid + (k < K ? t * 6 + k : 96 + t) * 640;
            for (int i = 0; i < 576; i++, tot++) diff += m0[i] != m1[i];
        }
        midbad = (double)diff / tot;
        if (mode >= 4) {
            size_t bad = 0;
            for (int q = 0; q < 3; q++) for (u32 i = 0; i < M * H; i++) { const float v = u2f((u32)((uint16_t*)A.dst[q])[i] << 16), r = ref[i] + ad[i]; bad += !(fabsf(v - r) <= 0.02f * fabsf(r) + 2e-2f); }
            for (u32 i = 0; i < M * H / 2; i++) CHECK(((u32*)A.dst[0])[i] != 0xFFFFFFFFu && ((u32*)A.dst[3])[i] == 0xFFFFFFFFu);
            CHECK(bad < M * H / 100);
            continue;
        }
        std::vector<float> o(A.out, A.out + M * H);
        for (u32 t = 0; t < M; t++) { double e2 = 0, r2 = 0; for (u32 h = 0; h < H; h++) { const double q = o[t * H + h] - (double)ref[t * H + h]; e2 += q * q; r2 += (double)ref[t * H + h] * ref[t * H + h]; } CHECK(r2 > 0); worst = fmax(worst, sqrt(e2 / r2)); }
        if (rep) CHECK(!memcmp(o.data(), prev.data(), M * H * 4));     // deterministic
        prev = o;
    }
    CHECK(worst < 5e-3 && midbad < 5e-3);
    printf("PASS M=%u E=%u K=%u mode=%u rel_l2=%.2e mid_bytes_differ=%.4f%%\n", M, E, K, mode, worst, 100 * midbad);
}
