#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>

extern int64_t kfd_mgpu_init(int n_gpus);
extern void   *kfd_mgpu_alloc_vram(int gpu, uint64_t size, uint32_t flags);
extern void   *kfd_mgpu_alloc_vram_p2p(int gpu, uint64_t size);
extern void   *kfd_mgpu_alloc_shared(uint64_t size);
extern int64_t kfd_mgpu_enqueue(int gpu, void *kern_va, void *ka_va, uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern int64_t kfd_mgpu_enqueue_norel(int gpu, void *kern_va, void *ka_va, uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern int64_t kfd_mgpu_enqueue_sys(int gpu, void *kern_va, void *ka_va, uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern int64_t kfd_mgpu_sync_all(void);
extern void    kfd_mgpu_fini(void);

#define KFD_ALLOC_VRAM_PUBLIC 0xB0000001u
#define KFD_ALLOC_VRAM_EXEC   0xF0000001u
#define NG 4
#ifndef KDIR
#define KDIR "build"
#endif
#ifndef SDIR
#define SDIR "../build"
#endif

static uint16_t f32_to_bf16_rne(float x) {
    uint32_t u;
    memcpy(&u, &x, 4);
    uint32_t lsb = (u >> 16) & 1u;
    u += 0x7FFFu + lsb;
    return (uint16_t)(u >> 16);
}
static uint16_t bf16_san(uint16_t h) { return (h == 0x8000u) ? 0x0000u : h; }
static float bf16_to_f32(uint16_t h) {
    uint32_t u = ((uint32_t)h) << 16;
    float f;
    memcpy(&f, &u, 4);
    return f;
}

static void load_kern_dir_4(const char *dir, const char *name, void *va[NG]) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    int fd = open(path, O_RDONLY);
    if (fd < 0) { perror(path); exit(1); }
    struct stat st;
    if (fstat(fd, &st) < 0) { perror("fstat"); exit(1); }
    size_t fsz = (size_t)st.st_size;
    size_t asz = ((fsz + 4096 + 4095) & ~4095ULL);
    for (int g = 0; g < NG; g++) {
        va[g] = kfd_mgpu_alloc_vram(g, asz, KFD_ALLOC_VRAM_EXEC);
        if (!va[g]) { fprintf(stderr, "OOM loading %s on GPU %d\n", name, g); exit(1); }
        memset(va[g], 0, asz);
    }
    size_t got = 0;
    while (got < fsz) {
        ssize_t r = read(fd, (uint8_t *)va[0] + got, fsz - got);
        if (r <= 0) { perror("read"); exit(1); }
        got += (size_t)r;
    }
    close(fd);
    for (int g = 1; g < NG; g++) memcpy(va[g], va[0], fsz);
    __sync_synchronize();
}
static void load_kern_4(const char *name, void *va[NG]) { load_kern_dir_4(KDIR, name, va); }

static void *ka_buf[NG];
static size_t ka_off[NG];
static void reset_ka(void) { for (int g = 0; g < NG; g++) ka_off[g] = 0; }
static void *alloc_ka(int g, size_t sz) {
    sz = (sz + 63) & ~63ULL;
    void *p = (uint8_t *)ka_buf[g] + ka_off[g];
    ka_off[g] += sz;
    memset(p, 0, sz);
    return p;
}

static int check_inbox_cleared(void *inboxes[NG], uint32_t slot_off, uint32_t M, uint32_t chunks_per_row, const char *tag) {
    int errs = 0;
    for (int g = 0; g < NG; g++) {
        uint8_t *base = (uint8_t *)inboxes[g] + slot_off;
        for (int p = 0; p < NG; p++) {
            if (p == g) continue;
            for (uint32_t m = 0; m < M; m++) {
                uint32_t *row = (uint32_t *)(base + ((size_t)p << 22) + ((size_t)m << 12));
                for (uint32_t i = 0; i < chunks_per_row * 256; i++) {
                    if (row[i] != 0x80008000u) {
                        if (errs < 3) fprintf(stderr, "  [%s] inbox NOT cleared g=%d p=%d m=%u i=%u val=0x%08x\n", tag, g, p, m, i, row[i]);
                        errs++;
                    }
                }
            }
        }
    }
    return errs;
}

/* --- Test 1 & 2: MoE Bucketing (M32 & M16, 64 local experts) --- */
static int test_moe_bucket(int is_m32) {
    const char *name = is_m32 ? "k_cb_moe_bucket_m32.bin" : "k_cb_moe_bucket_fast.bin";
    void *k[NG]; load_kern_4(name, k);
    uint32_t M = 64, max_tiles = 256, mt = is_m32 ? 32 : 16;
    int32_t *topk = kfd_mgpu_alloc_vram(0, M * 8 * 4, KFD_ALLOC_VRAM_PUBLIC);
    int32_t *tile_e = kfd_mgpu_alloc_vram(0, max_tiles * 4, KFD_ALLOC_VRAM_PUBLIC);
    int32_t *tile_tok = kfd_mgpu_alloc_vram(0, max_tiles * mt * 4, KFD_ALLOC_VRAM_PUBLIC);
    int32_t *tok_slot = kfd_mgpu_alloc_vram(0, M * 8 * 4, KFD_ALLOC_VRAM_PUBLIC);
    uint32_t *meta = kfd_mgpu_alloc_vram(0, 64, KFD_ALLOC_VRAM_PUBLIC);

    /* Deterministic topk: 8 distinct IDs per token mixing local [0..63] and non-local [64..255] */
    int32_t host_topk[64 * 8];
    uint32_t rng = 0x12345678u;
    for (uint32_t m = 0; m < M; m++) {
        int used[256] = {0};
        for (int j = 0; j < 8; j++) {
            int e;
            do {
                rng = rng * 1664525u + 1013904223u;
                /* Heavy concentration on local 0..63 including edge experts 0, 31, 32, 63 */
                if (j == 0 && (m & 1)) e = (m & 2) ? 63 : 32;
                else if (j == 1 && (m & 3) == 0) e = 31;
                else if (j < 5) e = (int)((rng >> 16) % 64u);
                else e = 64 + (int)((rng >> 16) % 192u);
            } while (used[e]);
            used[e] = 1;
            host_topk[m * 8 + j] = e;
        }
    }
    memcpy(topk, host_topk, sizeof(host_topk));
    memset(tile_e, 0x55, max_tiles * 4);
    memset(tile_tok, 0x55, max_tiles * mt * 4);
    memset(tok_slot, 0x55, M * 8 * 4);
    memset(meta, 0, 64);

    /* CPU golden */
    int cnt[64] = {0}, tile_off[64], n_tiles[64], total_tiles = 0;
    for (uint32_t m = 0; m < M; m++)
        for (int j = 0; j < 8; j++)
            if (host_topk[m * 8 + j] >= 0 && host_topk[m * 8 + j] < 64) cnt[host_topk[m * 8 + j]]++;
    for (int e = 0; e < 64; e++) {
        tile_off[e] = total_tiles;
        n_tiles[e] = (cnt[e] + (int)mt - 1) / (int)mt;
        total_tiles += n_tiles[e];
    }
    int32_t ref_te[256], ref_tt[256 * 32], ref_ts[64 * 8];
    for (uint32_t t = 0; t < max_tiles; t++) ref_te[t] = -1;
    for (int t = 0; t < total_tiles * (int)mt; t++) ref_tt[t] = -1;
    for (uint32_t i = 0; i < M * 8; i++) ref_ts[i] = -1;
    for (int e = 0; e < 64; e++) {
        for (int t = 0; t < n_tiles[e]; t++) {
            int rem = cnt[e] - t * (int)mt;
            int vr = rem > (int)mt ? (int)mt : rem;
            ref_te[tile_off[e] + t] = is_m32 ? (e | (vr << 8)) : e;
        }
    }
    int cur[64];
    for (int e = 0; e < 64; e++) cur[e] = tile_off[e] * (int)mt;
    for (uint32_t m = 0; m < M; m++) {
        for (int j = 0; j < 8; j++) {
            int e = host_topk[m * 8 + j];
            if (e >= 0 && e < 64) {
                int sl = cur[e]++;
                ref_tt[sl] = (int32_t)m;
                ref_ts[m * 8 + j] = sl;
            }
        }
    }

    reset_ka();
    uint64_t *ka = alloc_ka(0, 64);
    ka[0] = (uint64_t)topk;
    ka[1] = (uint64_t)tile_e;
    ka[2] = (uint64_t)tile_tok;
    ka[3] = (uint64_t)tok_slot;
    ka[4] = (uint64_t)meta;
    ((uint32_t *)ka)[10] = M;
    ((uint32_t *)ka)[11] = max_tiles;
    kfd_mgpu_enqueue(0, k[0], ka, 64 * 256, 256, 2048);
    if (kfd_mgpu_sync_all() < 0) { fprintf(stderr, "FAIL %s sync\n", name); return 1; }

    int errs = 0;
    if ((int)meta[0] != total_tiles) { fprintf(stderr, "  [%s] meta[0]=%u ref=%d\n", name, meta[0], total_tiles); errs++; }
    for (uint32_t t = 0; t < max_tiles; t++)
        if (tile_e[t] != ref_te[t]) { if (errs < 5) fprintf(stderr, "  [%s] tile_e[%u]=%d ref=%d\n", name, t, tile_e[t], ref_te[t]); errs++; }
    for (int s = 0; s < total_tiles * (int)mt; s++)
        if (tile_tok[s] != ref_tt[s]) { if (errs < 5) fprintf(stderr, "  [%s] tile_tok[%d]=%d ref=%d\n", name, s, tile_tok[s], ref_tt[s]); errs++; }
    for (uint32_t i = 0; i < M * 8; i++)
        if (tok_slot[i] != ref_ts[i]) { if (errs < 5) fprintf(stderr, "  [%s] tok_slot[%u]=%d ref=%d\n", name, i, tok_slot[i], ref_ts[i]); errs++; }
    printf("[%s] %s (total_tiles=%d, errs=%d)\n", errs ? "FAIL" : "PASS", name, total_tiles, errs);
    return errs;
}

/* --- Test 3: k_cb_df_taps_pack Mode 2 (TP4 10240-BF16 slice) --- */
static int test_df_taps_pack(void) {
    void *k[NG]; load_kern_4("k_cb_df_taps_pack.bin", k);
    uint32_t M = 8, n_ctx = 4;
    uint16_t *taps = kfd_mgpu_alloc_vram(0, M * 40960 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *out  = kfd_mgpu_alloc_vram(0, n_ctx * 10240 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint32_t *idx  = kfd_mgpu_alloc_shared(64);
    for (uint32_t i = 0; i < M * 40960; i++) taps[i] = (uint16_t)((i * 73u + 19u) & 0xFFFFu);
    idx[0] = 7; idx[1] = 2; idx[2] = 5; idx[3] = 0;
    int errs = 0;
    for (uint32_t rank = 0; rank < 4; rank++) {
        reset_ka();
        uint64_t *ka = alloc_ka(0, 64);
        ka[0] = (uint64_t)out;
        ka[1] = (uint64_t)taps;
        ka[2] = (uint64_t)idx;
        ((uint32_t *)ka)[6] = n_ctx;
        ((uint32_t *)ka)[7] = rank;
        ((uint32_t *)ka)[8] = 2; /* mode 2 */
        kfd_mgpu_enqueue(0, k[0], ka, n_ctx * 20 * 64, 64, 0);
        if (kfd_mgpu_sync_all() < 0) return 1;
        for (uint32_t t = 0; t < n_ctx; t++) {
            uint16_t *ref = taps + (size_t)idx[t] * 40960 + rank * 10240;
            uint16_t *got = out + (size_t)t * 10240;
            if (memcmp(ref, got, 10240 * 2) != 0) errs++;
        }
    }
    printf("[%s] k_cb_df_taps_pack.bin Mode 2 TP4 (errs=%d)\n", errs ? "FAIL" : "PASS", errs);
    return errs;
}

/* --- Test 4: k_cb_df_swiglu_fp8 (block_x=512, lds=64, 7168 inter) --- */
static int test_df_swiglu_fp8(void) {
    void *k[NG]; load_kern_4("k_cb_df_swiglu_fp8.bin", k);
    uint32_t M = 8, inter = 7168;
    float *in_gu = kfd_mgpu_alloc_vram(0, M * 2 * inter * 4, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t *out_fp8 = kfd_mgpu_alloc_vram(0, M * inter, KFD_ALLOC_VRAM_PUBLIC);
    float *out_sc = kfd_mgpu_alloc_vram(0, M * 4, KFD_ALLOC_VRAM_PUBLIC);
    for (uint32_t m = 0; m < M; m++) {
        for (uint32_t i = 0; i < 2 * inter; i++) {
            in_gu[m * 2 * inter + i] = sinf((float)(m * 131 + i) * 0.013f) * (1.0f + 0.5f * (float)m);
        }
    }
    reset_ka();
    uint64_t *ka = alloc_ka(0, 64);
    ka[0] = (uint64_t)out_fp8;
    ka[1] = (uint64_t)out_sc;
    ka[2] = (uint64_t)in_gu;
    ((uint32_t *)ka)[6] = M;
    ((uint32_t *)ka)[7] = inter;
    kfd_mgpu_enqueue(0, k[0], ka, M * 512, 512, 64);
    if (kfd_mgpu_sync_all() < 0) return 1;

    float max_rel = 0.0f;
    for (uint32_t m = 0; m < M; m++) {
        float amax = 0.0f;
        for (uint32_t i = 0; i < inter; i++) {
            float g = in_gu[m * 2 * inter + i];
            float u = in_gu[m * 2 * inter + inter + i];
            float y = (g / (1.0f + expf(-g))) * u;
            if (fabsf(y) > amax) amax = fabsf(y);
        }
        float ref_sc = (amax == 0.0f) ? 1.0f : (amax / 440.0f);
        float rel = fabsf(out_sc[m] - ref_sc) / (ref_sc + 1e-6f);
        if (rel > max_rel) max_rel = rel;
    }
    int errs = (max_rel > 1e-2f) ? 1 : 0;
    printf("[%s] k_cb_df_swiglu_fp8.bin TP4 (max_sc_rel=%.5f)\n", errs ? "FAIL" : "PASS", max_rel);
    return errs;
}

/* --- Test 5 & 6: DFlash2 GQA small (k_cb_df_gqa_128) & WMMA Split-KV + Merge --- */
static int test_df_gqa(void) {
    void *k_small[NG], *k_sk[NG], *k_mrg[NG];
    load_kern_4("k_cb_df_gqa_128.bin", k_small);
    load_kern_4("k_cb_df_gqa_128_wmma_splitkv.bin", k_sk);
    load_kern_4("k_cb_df_gqa_splitkv_merge_fp8.bin", k_mrg);

    uint32_t c_act = 4, M_df = c_act * 8, n_q = 16, n_kv = 2;
    uint32_t ring_stride = 0x100000; /* 1 MiB BF16 TP4: 2048 * 2 * 128 * 2 */
    float *Q = kfd_mgpu_alloc_vram(0, M_df * n_q * 128 * 4, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *Kb = kfd_mgpu_alloc_vram(0, M_df * n_kv * 128 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *Vb = kfd_mgpu_alloc_vram(0, M_df * n_kv * 128 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *Kr = kfd_mgpu_alloc_vram(0, c_act * ring_stride, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *Vr = kfd_mgpu_alloc_vram(0, c_act * ring_stride, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *out_small = kfd_mgpu_alloc_vram(0, M_df * n_q * 128 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *out_wmma  = kfd_mgpu_alloc_vram(0, M_df * n_q * 128 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t  *out_fp8   = kfd_mgpu_alloc_vram(0, M_df * n_q * 128, KFD_ALLOC_VRAM_PUBLIC);
    float    *out_sc    = kfd_mgpu_alloc_vram(0, M_df * 4, KFD_ALLOC_VRAM_PUBLIC);
    float *O_part = kfd_mgpu_alloc_vram(0, (size_t)M_df * n_q * 128 * 32 * 4, KFD_ALLOC_VRAM_PUBLIC);
    float *ml_part = kfd_mgpu_alloc_vram(0, (size_t)M_df * n_q * 32 * 8, KFD_ALLOC_VRAM_PUBLIC);
    uint64_t *req_slots = kfd_mgpu_alloc_shared(64);
    uint64_t *req_bpos  = kfd_mgpu_alloc_shared(64);

    for (uint32_t i = 0; i < M_df * n_q * 128; i++) Q[i] = sinf((float)i * 0.031f) * 0.5f;
    for (uint32_t i = 0; i < M_df * n_kv * 128; i++) {
        Kb[i] = f32_to_bf16_rne(cosf((float)i * 0.023f) * 0.5f);
        Vb[i] = f32_to_bf16_rne(sinf((float)i * 0.017f) * 0.5f);
    }
    /* Include >65535 seq_pos (123456) to verify 64-bit req_base_pos ring wrapping! */
    uint32_t rbegin[4] = {0, 0, 0, 123456 - 65};
    uint32_t rend[4]   = {20, 48, 0, 123456};
    for (uint32_t r = 0; r < c_act; r++) {
        req_slots[r] = (uint64_t)r;
        req_bpos[r]  = ((uint64_t)rbegin[r] << 32) | (uint64_t)rend[r];
        uint16_t *kr = (uint16_t *)((uint8_t *)Kr + r * ring_stride);
        uint16_t *vr = (uint16_t *)((uint8_t *)Vr + r * ring_stride);
        for (uint32_t pos = rbegin[r]; pos < rend[r]; pos++) {
            uint32_t slot_p = pos & 2047;
            for (uint32_t h = 0; h < n_kv; h++) {
                for (uint32_t d = 0; d < 128; d++) {
                    size_t idx = ((size_t)slot_p * n_kv + h) * 128 + d;
                    kr[idx] = f32_to_bf16_rne(sinf((float)(r * 997 + (pos - rbegin[r]) * 37 + h * 13 + d) * 0.019f) * 0.4f);
                    vr[idx] = f32_to_bf16_rne(cosf((float)(r * 733 + (pos - rbegin[r]) * 29 + h * 17 + d) * 0.021f) * 0.4f);
                }
            }
        }
    }

    float *ref_all = malloc((size_t)M_df * n_q * 128 * sizeof(float));
    float scale = 1.0f / sqrtf(128.0f);
    for (uint32_t r = 0; r < c_act; r++) {
        uint16_t *kr = (uint16_t *)((uint8_t *)Kr + r * ring_stride);
        uint16_t *vr = (uint16_t *)((uint8_t *)Vr + r * ring_stride);
        uint32_t rlen = rend[r] - rbegin[r];
        for (uint32_t t = 0; t < 8; t++) {
            uint32_t tok = r * 8 + t;
            for (uint32_t qh = 0; qh < n_q; qh++) {
                uint32_t kvh = qh >> 3;
                float *qv = Q + (tok * n_q + qh) * 128;
                float m_val = -1e30f, l_val = 0.0f;
                float acc[128] = {0};
                for (uint32_t k = 0; k < rlen + 8; k++) {
                    uint16_t *kv, *vv;
                    if (k < rlen) {
                        uint32_t slot_p = (rbegin[r] + k) & 2047;
                        kv = kr + ((size_t)slot_p * n_kv + kvh) * 128;
                        vv = vr + ((size_t)slot_p * n_kv + kvh) * 128;
                    } else {
                        uint32_t bk = r * 8 + (k - rlen);
                        kv = Kb + ((size_t)bk * n_kv + kvh) * 128;
                        vv = Vb + ((size_t)bk * n_kv + kvh) * 128;
                    }
                    float dot = 0.0f;
                    for (int d = 0; d < 128; d++) dot += qv[d] * bf16_to_f32(kv[d]);
                    dot *= scale;
                    float m_new = fmaxf(m_val, dot);
                    float a = expf(m_val - m_new), p = expf(dot - m_new);
                    l_val = l_val * a + p;
                    for (int d = 0; d < 128; d++) acc[d] = acc[d] * a + p * bf16_to_f32(vv[d]);
                    m_val = m_new;
                }
                for (int d = 0; d < 128; d++) ref_all[(tok * n_q + qh) * 128 + d] = acc[d] / l_val;
            }
        }
    }

    reset_ka();
    uint64_t *ka = alloc_ka(0, 80);
    ka[0] = (uint64_t)out_small; ka[1] = (uint64_t)Q; ka[2] = (uint64_t)Kb; ka[3] = (uint64_t)Vb;
    ka[4] = (uint64_t)Kr; ka[5] = (uint64_t)Vr; ka[6] = (uint64_t)req_slots; ka[7] = (uint64_t)req_bpos;
    ((uint32_t *)ka)[16] = c_act; ((uint32_t *)ka)[17] = n_q; ((uint32_t *)ka)[18] = ring_stride;
    kfd_mgpu_enqueue(0, k_small[0], ka, c_act << 12, 32, 0);
    if (kfd_mgpu_sync_all() < 0) return 1;

    float max_err_sm = 0.0f;
    for (uint32_t i = 0; i < M_df * n_q * 128; i++) {
        float e1 = fabsf(bf16_to_f32(out_small[i]) - ref_all[i]);
        if (e1 > max_err_sm) max_err_sm = e1;
    }

    float max_err_wm = 0.0f, max_sc_rel = 0.0f;
    const uint32_t sp_list[6] = {2, 3, 4, 8, 16, 32};
    for (uint32_t si = 0; si < 6; si++) {
        uint32_t n_splits = sp_list[si];
        reset_ka();
        uint64_t *ka2 = alloc_ka(0, 96);
        ka2[0] = (uint64_t)O_part; ka2[1] = (uint64_t)Q; ka2[2] = (uint64_t)Kb; ka2[3] = (uint64_t)Vb;
        ka2[4] = (uint64_t)Kr; ka2[5] = (uint64_t)Vr; ka2[6] = (uint64_t)req_slots; ka2[7] = (uint64_t)req_bpos;
        ((uint32_t *)ka2)[16] = c_act; ((uint32_t *)ka2)[17] = n_q; ((uint32_t *)ka2)[18] = ring_stride;
        ((uint32_t *)ka2)[19] = n_splits; ka2[10] = (uint64_t)ml_part;
        kfd_mgpu_enqueue(0, k_sk[0], ka2, c_act * n_kv * n_splits * 256, 256, 12800);

        uint64_t *ka3 = alloc_ka(0, 48);
        ka3[0] = (uint64_t)out_wmma; ka3[1] = 0;
        ka3[2] = (uint64_t)O_part; ka3[3] = (uint64_t)ml_part;
        ((uint32_t *)ka3)[8] = M_df; ((uint32_t *)ka3)[9] = n_splits;
        kfd_mgpu_enqueue(0, k_mrg[0], ka3, M_df * 512, 512, 64);

        uint64_t *ka4 = alloc_ka(0, 48);
        ka4[0] = (uint64_t)out_fp8; ka4[1] = (uint64_t)out_sc;
        ka4[2] = (uint64_t)O_part; ka4[3] = (uint64_t)ml_part;
        ((uint32_t *)ka4)[8] = M_df; ((uint32_t *)ka4)[9] = n_splits;
        kfd_mgpu_enqueue(0, k_mrg[0], ka4, M_df * 512, 512, 64);

        if (kfd_mgpu_sync_all() < 0) return 1;
        for (uint32_t i = 0; i < M_df * n_q * 128; i++) {
            float e2 = fabsf(bf16_to_f32(out_wmma[i]) - ref_all[i]);
            if (e2 > max_err_wm) max_err_wm = e2;
        }
        for (uint32_t tok = 0; tok < M_df; tok++) {
            float amax = 0.0f;
            for (uint32_t c = 0; c < n_q * 128; c++) {
                float v = fabsf(ref_all[tok * n_q * 128 + c]);
                if (v > amax) amax = v;
            }
            float ref_sc = (amax == 0.0f) ? 1.0f : (amax / 440.0f);
            float rel = fabsf(out_sc[tok] - ref_sc) / (ref_sc + 1e-6f);
            if (rel > max_sc_rel) max_sc_rel = rel;
        }
    }
    free(ref_all);
    int errs = (max_err_sm > 0.01f || max_err_wm > 0.01f || max_sc_rel > 0.02f) ? 1 : 0;
    printf("[%s] DFlash2 GQA TP4 (small_max_err=%.5f, wmma_splitkv_2..32_max_err=%.5f, fp8_sc_rel=%.5f)\n",
           errs ? "FAIL" : "PASS", max_err_sm, max_err_wm, max_sc_rel);
    return errs;
}

/* --- Tests 7..15: All 4-GPU Lamport Collectives & Fused Epilogues --- */
static int test_lamport_all(void) {
    void *k_push_rs[NG], *k_rs_ag[NG], *k_push_ag[NG], *k_ag_4k[NG], *k_ag_8k[NG];
    void *k_attn_tail[NG], *k_preexp[NG], *k_postffn[NG];
    void *k_rtr_ag[NG], *k_moe_rs[NG], *k_red_ag[NG], *k_gemm64[NG];
    load_kern_4("k_cb_lamp_push_rs_bf16.bin", k_push_rs);
    load_kern_4("k_cb_lamp_rs_push_ag_bf16.bin", k_rs_ag);
    load_kern_4("k_cb_lamp_push_ag_bf16.bin", k_push_ag);
    load_kern_4("k_cb_lamp_ag_bf16_8gpu.bin", k_ag_4k);
    load_kern_4("k_cb_lamp_ag_8k_f32.bin", k_ag_8k);
    load_kern_4("k_cb_lamp_ag_attn_tail_bf16.bin", k_attn_tail);
    load_kern_4("k_cb_lamp_ag_preexp_norm_q4.bin", k_preexp);
    load_kern_4("k_cb_lamp_ag_postffn_tail_bf16.bin", k_postffn);
    load_kern_4("k_cb_split_rtr_router_push_ag_bf16.bin", k_rtr_ag);
    load_kern_4("k_cb_moe_norm_scatter_push_rs_bf16.bin", k_moe_rs);
    load_kern_4("k_cb_reduce_splitk_push_ag_bf16.bin", k_red_ag);
    load_kern_4("k_cb_gemm_bf16_m64_n64_tdm.bin", k_gemm64);

    void *rs_in[NG], *ag_in[NG], *p2p_a[NG], *p2p_b[NG], *dst[NG], *xhid[NG], *xbf16[NG];
    void *w1[NG], *w2[NG], *w3[NG], *extra1[NG], *extra2[NG], *extra3[NG];
    for (int g = 0; g < NG; g++) {
        rs_in[g] = kfd_mgpu_alloc_vram_p2p(g, 192ULL * 1024 * 1024);
        ag_in[g] = kfd_mgpu_alloc_vram_p2p(g, 192ULL * 1024 * 1024);
        p2p_a[g] = kfd_mgpu_alloc_vram_p2p(g, 8ULL * 1024 * 1024);
        p2p_b[g] = kfd_mgpu_alloc_vram_p2p(g, 8ULL * 1024 * 1024);
        dst[g]   = kfd_mgpu_alloc_vram(g, 8ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        xhid[g]  = kfd_mgpu_alloc_vram(g, 4ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        xbf16[g] = kfd_mgpu_alloc_vram(g, 4ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        w1[g]    = kfd_mgpu_alloc_vram(g, 1ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        w2[g]    = kfd_mgpu_alloc_vram(g, 1ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        w3[g]    = kfd_mgpu_alloc_vram(g, 1ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        extra1[g]= kfd_mgpu_alloc_vram(g, 8ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        extra2[g]= kfd_mgpu_alloc_vram(g, 8ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        extra3[g]= kfd_mgpu_alloc_vram(g, 4ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *r32 = rs_in[g], *a32 = ag_in[g];
        for (size_t i = 0; i < (192ULL * 1024 * 1024) / 4; i++) { r32[i] = 0x80008000u; a32[i] = 0x80008000u; }
    }
    __sync_synchronize();

    int total_errs = 0;
    uint32_t M = 16;

    /* === Test 7: 4K RS + AG (col_shift=0) === */
    {
        for (int g = 0; g < NG; g++) {
            uint16_t *in = p2p_a[g];
            for (uint32_t m = 0; m < M; m++)
                for (uint32_t c = 0; c < 4096; c++)
                    in[m * 4096 + c] = f32_to_bf16_rne(0.25f * (float)(g + 1) + 0.001f * (float)((m * 17 + c) & 255));
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 96);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)rs_in[p];
            ka[8] = (uint64_t)p2p_a[g];
            ((uint32_t *)ka)[18] = g; ((uint32_t *)ka)[19] = M;
            ((uint32_t *)ka)[20] = 0; ((uint32_t *)ka)[21] = 0;
            kfd_mgpu_enqueue_norel(g, k_push_rs[g], ka, (M << 1) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 112);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)rs_in[g]; ka[9] = (uint64_t)p2p_a[g]; ka[10] = (uint64_t)p2p_b[g];
            ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = M;
            ((uint32_t *)ka)[24] = 0; ((uint32_t *)ka)[25] = 0; ((uint32_t *)ka)[26] = 0;
            kfd_mgpu_enqueue(g, k_rs_ag[g], ka, (M << 1) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 48);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_b[g]; ka[2] = (uint64_t)dst[g];
            ((uint32_t *)ka)[6] = g; ((uint32_t *)ka)[7] = M; ((uint32_t *)ka)[8] = 0;
            kfd_mgpu_enqueue(g, k_ag_4k[g], ka, M * 8 * 64, 64, 0);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 0; g < NG; g++) {
            uint16_t *out = dst[g];
            for (uint32_t m = 0; m < M; m++) {
                for (uint32_t c = 0; c < 4096; c++) {
                    float s = 0.0f;
                    for (int p = 0; p < NG; p++) s += bf16_to_f32(bf16_san(((uint16_t *)p2p_a[p])[m * 4096 + c]));
                    uint16_t ref = bf16_san(f32_to_bf16_rne(s));
                    if (out[m * 4096 + c] != ref) {
                        if (errs < 3) fprintf(stderr, "  [AR4K] g=%d m=%u c=%u got=0x%04x ref=0x%04x\n", g, m, c, out[m*4096+c], ref);
                        errs++;
                    }
                }
            }
        }
        errs += check_inbox_cleared(rs_in, 0, M, 2, "AR4K-RS");
        errs += check_inbox_cleared(ag_in, 0, M, 2, "AR4K-AG");
        printf("[%s] Lamport 4K RS+AG TP4 (errs=%d)\n", errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 8: 8K RS + AG -> F32 (col_shift=1) === */
    {
        uint32_t slot = 0x04000000u;
        for (int g = 0; g < NG; g++) {
            uint16_t *in = p2p_a[g];
            for (uint32_t m = 0; m < M; m++)
                for (uint32_t c = 0; c < 8192; c++)
                    in[m * 8192 + c] = f32_to_bf16_rne(-0.5f + 0.3f * (float)g + 0.002f * (float)((m * 31 + c) & 127));
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 96);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)rs_in[p];
            ka[8] = (uint64_t)p2p_a[g];
            ((uint32_t *)ka)[18] = g; ((uint32_t *)ka)[19] = M;
            ((uint32_t *)ka)[20] = 1; ((uint32_t *)ka)[21] = slot;
            kfd_mgpu_enqueue_norel(g, k_push_rs[g], ka, (M << 2) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 112);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)rs_in[g]; ka[9] = (uint64_t)p2p_a[g]; ka[10] = (uint64_t)p2p_b[g];
            ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = M;
            ((uint32_t *)ka)[24] = 1; ((uint32_t *)ka)[25] = slot; ((uint32_t *)ka)[26] = slot;
            kfd_mgpu_enqueue(g, k_rs_ag[g], ka, (M << 2) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 48);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_b[g]; ka[2] = (uint64_t)dst[g];
            ((uint32_t *)ka)[6] = g; ((uint32_t *)ka)[7] = M; ((uint32_t *)ka)[8] = slot;
            kfd_mgpu_enqueue(g, k_ag_8k[g], ka, M * 8 * 128, 128, 0);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 0; g < NG; g++) {
            float *out = dst[g];
            for (uint32_t m = 0; m < M; m++) {
                for (uint32_t c = 0; c < 8192; c++) {
                    float s = 0.0f;
                    for (int p = 0; p < NG; p++) s += bf16_to_f32(bf16_san(((uint16_t *)p2p_a[p])[m * 8192 + c]));
                    float ref = bf16_to_f32(bf16_san(f32_to_bf16_rne(s)));
                    if (out[m * 8192 + c] != ref) {
                        if (errs < 3) fprintf(stderr, "  [AR8K] g=%d m=%u c=%u got=%g ref=%g\n", g, m, c, out[m*8192+c], ref);
                        errs++;
                    }
                }
            }
        }
        errs += check_inbox_cleared(rs_in, slot, M, 4, "AR8K-RS");
        errs += check_inbox_cleared(ag_in, slot, M, 4, "AR8K-AG");
        printf("[%s] Lamport 8K RS+AG->F32 TP4 (errs=%d)\n", errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 9: 8K RS+AG+AttnTail === */
    {
        uint32_t slot = 0x08000000u;
        for (int g = 0; g < NG; g++) {
            uint16_t *in = p2p_a[g], *rg = w1[g], *pn = w2[g];
            float *xh = xhid[g];
            for (uint32_t c = 0; c < 8192; c++) {
                rg[c] = f32_to_bf16_rne(0.1f * sinf((float)c * 0.01f));
                pn[c] = f32_to_bf16_rne(0.05f * cosf((float)c * 0.02f));
            }
            for (uint32_t m = 0; m < M; m++)
                for (uint32_t c = 0; c < 8192; c++) {
                    in[m * 8192 + c] = f32_to_bf16_rne(0.2f * (float)(g + 1) * sinf((float)(m * 13 + c) * 0.01f));
                    xh[m * 8192 + c] = 0.5f * cosf((float)(m * 7 + c) * 0.01f);
                }
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 96);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)rs_in[p];
            ka[8] = (uint64_t)p2p_a[g];
            ((uint32_t *)ka)[18] = g; ((uint32_t *)ka)[19] = M;
            ((uint32_t *)ka)[20] = 1; ((uint32_t *)ka)[21] = slot;
            kfd_mgpu_enqueue_norel(g, k_push_rs[g], ka, (M << 2) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 112);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)rs_in[g]; ka[9] = (uint64_t)p2p_a[g]; ka[10] = (uint64_t)p2p_b[g];
            ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = M;
            ((uint32_t *)ka)[24] = 1; ((uint32_t *)ka)[25] = slot; ((uint32_t *)ka)[26] = slot;
            kfd_mgpu_enqueue(g, k_rs_ag[g], ka, (M << 2) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 80);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_b[g];
            ka[2] = (uint64_t)xhid[g]; ka[3] = (uint64_t)xbf16[g];
            ka[4] = (uint64_t)w1[g]; ka[5] = (uint64_t)w2[g];
            ((uint32_t *)ka)[12] = M;
            ((uint32_t *)ka)[13] = 0x322BCC77u; /* 1e-8 */
            ((uint32_t *)ka)[14] = 0x3727C5ACu; /* 1e-5 */
            ((uint32_t *)ka)[15] = 0x40555555u; /* 1/0.3 */
            ((uint32_t *)ka)[16] = g; ((uint32_t *)ka)[17] = slot;
            kfd_mgpu_enqueue(g, k_attn_tail[g], ka, M * 256, 256, 32);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        /* Verify all 4 GPUs produced bit-identical x_hidden & x_bf16 AND match CPU reference */
        int errs = 0;
        for (int g = 1; g < NG; g++) {
            if (memcmp(xhid[0], xhid[g], M * 8192 * 4) != 0) errs++;
            if (memcmp(xbf16[0], xbf16[g], M * 8192 * 2) != 0) errs++;
        }
        float max_e = 0.0f;
        for (uint32_t m = 0; m < M; m++) {
            float y[8192], ssq = 0.0f;
            for (uint32_t c = 0; c < 8192; c++) {
                float s = 0.0f;
                for (int p = 0; p < NG; p++) s += bf16_to_f32(bf16_san(((uint16_t *)p2p_a[p])[m * 8192 + c]));
                y[c] = bf16_to_f32(bf16_san(f32_to_bf16_rne(s)));
                ssq += y[c] * y[c];
            }
            float irms = 1.0f / sqrtf(ssq / 8192.0f + 1e-8f);
            for (uint32_t c = 0; c < 8192; c++) {
                float x0 = 0.5f * cosf((float)(m * 7 + c) * 0.01f);
                float gt = bf16_to_f32(((uint16_t *)w1[0])[c]);
                float sig = 1.0f / (1.0f + expf(-gt * (1.0f / 0.3f)));
                float c0 = sqrtf(fmaxf(1e-12f, 1.0f - sig * sig));
                float ref = c0 * x0 + sig * (y[c] * irms);
                float e = fabsf(((float *)xhid[0])[m * 8192 + c] - ref);
                if (e > max_e) max_e = e;
            }
        }
        if (max_e > 1e-3f) errs++;
        errs += check_inbox_cleared(rs_in, slot, M, 4, "AttnTail-RS");
        errs += check_inbox_cleared(ag_in, slot, M, 4, "AttnTail-AG");
        printf("[%s] Lamport 8K AttnTail TP4 (max_err=%.6f, errs=%d)\n", errs ? "FAIL" : "PASS", max_e, errs);
        total_errs += errs;
    }

    /* === Test 10: 4K PushAG + AG_PreExp_Norm_Q4 (mode=1 BF16) === */
    {
        uint32_t slot = 0;
        for (int g = 0; g < NG; g++) {
            uint16_t *in = p2p_a[g], *wn = w1[g];
            for (uint32_t c = 0; c < 4096; c++) wn[c] = f32_to_bf16_rne(0.1f * sinf((float)c * 0.03f));
            for (uint32_t m = 0; m < M; m++)
                for (uint32_t c = 0; c < 1024; c++)
                    in[m * 1024 + c] = f32_to_bf16_rne(0.3f * (float)(g + 1) + 0.01f * sinf((float)(m * 19 + c)));
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 96);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)p2p_a[g];
            ((uint32_t *)ka)[18] = g; ((uint32_t *)ka)[19] = M;
            ((uint32_t *)ka)[20] = 0; ((uint32_t *)ka)[21] = slot;
            kfd_mgpu_enqueue_norel(g, k_push_ag[g], ka, (M << 1) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 64);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_a[g];
            ka[2] = (uint64_t)dst[g]; ka[3] = 0; ka[4] = (uint64_t)w1[g];
            ((uint32_t *)ka)[10] = M; ((uint32_t *)ka)[11] = 0x3727C5ACu;
            ((uint32_t *)ka)[12] = 1; /* mode=1 BF16 */
            ((uint32_t *)ka)[13] = g; ((uint32_t *)ka)[14] = slot;
            kfd_mgpu_enqueue(g, k_preexp[g], ka, M * 256, 256, 32);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 1; g < NG; g++)
            if (memcmp(dst[0], dst[g], M * 4096 * 2) != 0) errs++;
        float max_e = 0.0f;
        for (uint32_t m = 0; m < M; m++) {
            float x[4096], ssq = 0.0f;
            for (int p = 0; p < NG; p++)
                for (uint32_t c = 0; c < 1024; c++) {
                    float v = bf16_to_f32(bf16_san(((uint16_t *)p2p_a[p])[m * 1024 + c]));
                    x[p * 1024 + c] = v;
                    ssq += v * v;
                }
            float irms = 1.0f / sqrtf(ssq / 4096.0f + 1e-5f);
            for (uint32_t c = 0; c < 4096; c++) {
                float ref = x[c] * irms * (1.0f + bf16_to_f32(((uint16_t *)w1[0])[c]));
                float e = fabsf(bf16_to_f32(((uint16_t *)dst[0])[m * 4096 + c]) - ref);
                if (e > max_e) max_e = e;
            }
        }
        if (max_e > 0.02f) errs++;
        errs += check_inbox_cleared(ag_in, slot, M, 2, "PreExp-AG");
        printf("[%s] Lamport 4K PreExpNormQ4 TP4 (max_err=%.5f, errs=%d)\n", errs ? "FAIL" : "PASS", max_e, errs);
        total_errs += errs;
    }

    /* === Test 11: 8K PushAG + AG_PostFFN_Tail === */
    {
        uint32_t slot = 0x04000000u;
        for (int g = 0; g < NG; g++) {
            uint16_t *in = p2p_a[g], *pfn = w1[g], *rg = w2[g], *nin = w3[g];
            float *xh = xhid[g];
            for (uint32_t c = 0; c < 8192; c++) {
                pfn[c] = f32_to_bf16_rne(0.05f * sinf((float)c * 0.02f));
                rg[c]  = f32_to_bf16_rne(0.2f * cosf((float)c * 0.01f));
                nin[c] = f32_to_bf16_rne(0.03f * sinf((float)c * 0.03f));
            }
            for (uint32_t m = 0; m < M; m++) {
                for (uint32_t c = 0; c < 2048; c++)
                    in[m * 2048 + c] = f32_to_bf16_rne(0.15f * (float)(g + 1) * cosf((float)(m * 11 + c) * 0.02f));
                for (uint32_t c = 0; c < 8192; c++)
                    xh[m * 8192 + c] = 0.4f * sinf((float)(m * 5 + c) * 0.01f);
            }
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 96);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)p2p_a[g];
            ((uint32_t *)ka)[18] = g; ((uint32_t *)ka)[19] = M;
            ((uint32_t *)ka)[20] = 1; ((uint32_t *)ka)[21] = slot;
            kfd_mgpu_enqueue_norel(g, k_push_ag[g], ka, (M << 2) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 96);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_a[g];
            ka[2] = (uint64_t)xhid[g]; ka[3] = (uint64_t)xbf16[g];
            ka[4] = (uint64_t)w1[g]; ka[5] = (uint64_t)w2[g]; ka[6] = (uint64_t)w3[g];
            ((uint32_t *)ka)[14] = M;
            ((uint32_t *)ka)[15] = 0x322BCC77u;
            ((uint32_t *)ka)[16] = 0x3727C5ACu;
            ((uint32_t *)ka)[17] = 0x40555555u;
            ((uint32_t *)ka)[18] = g; ((uint32_t *)ka)[19] = slot;
            kfd_mgpu_enqueue(g, k_postffn[g], ka, M * 256, 256, 32);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 1; g < NG; g++) {
            if (memcmp(xhid[0], xhid[g], M * 8192 * 4) != 0) errs++;
            if (memcmp(xbf16[0], xbf16[g], M * 8192 * 2) != 0) errs++;
        }
        errs += check_inbox_cleared(ag_in, slot, M, 4, "PostFFN-AG");
        printf("[%s] Lamport 8K PostFFNTail TP4 (errs=%d)\n", errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 12: Fused k_cb_split_rtr_router_push_ag_bf16 + k_cb_lamp_ag_preexp_norm_q4 === */
    {
        uint32_t slot = 0x08000000u;
        for (int g = 0; g < NG; g++) {
            float *rp = extra1[g], *rb = w2[g];
            uint16_t *wn = w1[g];
            for (uint32_t c = 0; c < 4096; c++) wn[c] = 0; /* zero-center => scale=1.0 */
            for (uint32_t e = 0; e < 256; e++) rb[e] = 0.01f * (float)e;
            for (uint32_t m = 0; m < M; m++) {
                /* rp_in[m, 0..1279]: 0..255 router logits, 256..1279 preexp slice */
                for (uint32_t e = 0; e < 256; e++) rp[m * 1280 + e] = sinf((float)(m * 257 + e) * 0.1f);
                for (uint32_t c = 0; c < 1024; c++) rp[m * 1280 + 256 + c] = 0.5f * (float)(g + 1) + 0.01f * (float)(c & 63);
            }
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 144);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8]  = (uint64_t)p2p_a[g];
            ka[9]  = (uint64_t)extra1[g]; /* rp_in */
            ka[10] = (uint64_t)extra2[g]; /* local_ids */
            ka[11] = (uint64_t)extra3[g]; /* local_w */
            ka[12] = (uint64_t)w2[g];     /* router_bias */
            ka[13] = 0;                   /* ep_remap = NULL */
            ((uint32_t *)ka)[28] = g; ((uint32_t *)ka)[29] = M;
            ((uint32_t *)ka)[30] = slot; ((uint32_t *)ka)[31] = 0x3E3504F3u;
            ((uint32_t *)ka)[32] = 64;    /* epg = 64 */
            kfd_mgpu_enqueue(g, k_rtr_ag[g], ka, M * 96, 96, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 64);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_a[g];
            ka[2] = (uint64_t)dst[g]; ka[3] = 0; ka[4] = (uint64_t)w1[g];
            ((uint32_t *)ka)[10] = M; ((uint32_t *)ka)[11] = 0x3727C5ACu;
            ((uint32_t *)ka)[12] = 1; ((uint32_t *)ka)[13] = g; ((uint32_t *)ka)[14] = slot;
            kfd_mgpu_enqueue(g, k_preexp[g], ka, M * 256, 256, 32);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 1; g < NG; g++)
            if (memcmp(dst[0], dst[g], M * 4096 * 2) != 0) errs++;
        /* Check across 4 GPUs: each token has exactly 8 local hits total across g=0..3! */
        for (uint32_t m = 0; m < M; m++) {
            int loc_cnt = 0;
            for (int g = 0; g < NG; g++) {
                int32_t *ids = (int32_t *)extra2[g] + m * 8;
                for (int k = 0; k < 8; k++) if (ids[k] >= 0 && ids[k] < 64) loc_cnt++;
            }
            if (loc_cnt != 8) { fprintf(stderr, "  [RtrAG] m=%u loc_cnt=%d != 8\n", m, loc_cnt); errs++; }
        }
        errs += check_inbox_cleared(ag_in, slot, M, 2, "RtrAG");
        printf("[%s] Fused SplitRtr+Router+PushAG TP4 (errs=%d)\n", errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 13: Fused k_cb_moe_norm_scatter_push_rs_bf16 + RS_AG + AG4K === */
    {
        uint32_t slot = 0;
        for (int g = 0; g < NG; g++) {
            float *dn = extra1[g], *tw = extra3[g];
            int32_t *ts = extra2[g];
            uint16_t *pn = w1[g];
            for (uint32_t c = 0; c < 4096; c++) pn[c] = 0; /* zero-center => scale=1.0 */
            for (uint32_t m = 0; m < M; m++) {
                for (int k = 0; k < 8; k++) {
                    if (k == 0) {
                        ts[m * 8 + k] = (int32_t)m;
                        tw[m * 8 + k] = 0.25f * (float)(g + 1);
                    } else {
                        ts[m * 8 + k] = -1;
                        tw[m * 8 + k] = 0.0f;
                    }
                }
                for (uint32_t c = 0; c < 4096; c++)
                    dn[m * 4096 + c] = 0.5f * sinf((float)(m * 17 + g * 31 + c) * 0.01f);
            }
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 128);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)rs_in[p];
            ka[8] = (uint64_t)p2p_a[g]; ka[9] = (uint64_t)extra1[g];
            ka[10] = (uint64_t)extra2[g]; ka[11] = (uint64_t)extra3[g];
            ka[12] = (uint64_t)w1[g];
            ((uint32_t *)ka)[26] = M; ((uint32_t *)ka)[27] = 0x322BCC77u;
            ((uint32_t *)ka)[28] = g; ((uint32_t *)ka)[29] = slot;
            kfd_mgpu_enqueue(g, k_moe_rs[g], ka, M * 256, 256, 256);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 112);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)rs_in[g]; ka[9] = (uint64_t)p2p_a[g]; ka[10] = (uint64_t)p2p_b[g];
            ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = M;
            ((uint32_t *)ka)[24] = 0; ((uint32_t *)ka)[25] = slot; ((uint32_t *)ka)[26] = slot;
            kfd_mgpu_enqueue(g, k_rs_ag[g], ka, (M << 1) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 48);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_b[g]; ka[2] = (uint64_t)dst[g];
            ((uint32_t *)ka)[6] = g; ((uint32_t *)ka)[7] = M; ((uint32_t *)ka)[8] = slot;
            kfd_mgpu_enqueue(g, k_ag_4k[g], ka, M * 8 * 64, 64, 0);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 1; g < NG; g++)
            if (memcmp(dst[0], dst[g], M * 4096 * 2) != 0) errs++;
        errs += check_inbox_cleared(rs_in, slot, M, 2, "MoE-RS");
        errs += check_inbox_cleared(ag_in, slot, M, 2, "MoE-AG");
        printf("[%s] Fused MoE NormScatter+PushRS TP4 (errs=%d)\n", errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 14: Fused k_cb_reduce_splitk_push_ag_bf16 (M=64, sk=2) + PostFFN === */
    {
        uint32_t M64 = 64, sk = 2, slot = 0x04000000u;
        for (int g = 0; g < NG; g++) {
            float *part = extra1[g];
            for (uint32_t s = 0; s < sk; s++)
                for (uint32_t m = 0; m < M64; m++)
                    for (uint32_t c = 0; c < 2048; c++)
                        part[(s * M64 + m) * 2048 + c] = 0.25f * (float)(g + 1) + 0.1f * (float)s + 0.001f * (float)(c & 63);
            uint16_t *pfn = w1[g], *rg = w2[g];
            float *xh = xhid[g];
            for (uint32_t c = 0; c < 8192; c++) { pfn[c] = 0; rg[c] = 0; }
            memset(xh, 0, M64 * 8192 * 4);
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 112);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)p2p_a[g]; ka[9] = (uint64_t)extra1[g];
            ((uint32_t *)ka)[20] = M64; ((uint32_t *)ka)[21] = sk;
            ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = slot;
            kfd_mgpu_enqueue(g, k_red_ag[g], ka, (M64 << 2) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 96);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_a[g];
            ka[2] = (uint64_t)xhid[g]; ka[3] = (uint64_t)xbf16[g];
            ka[4] = (uint64_t)w1[g]; ka[5] = (uint64_t)w2[g]; ka[6] = 0;
            ((uint32_t *)ka)[14] = M64;
            ((uint32_t *)ka)[15] = 0x322BCC77u; ((uint32_t *)ka)[16] = 0x3727C5ACu;
            ((uint32_t *)ka)[17] = 0x40555555u; ((uint32_t *)ka)[18] = g; ((uint32_t *)ka)[19] = slot;
            kfd_mgpu_enqueue(g, k_postffn[g], ka, M64 * 256, 256, 32);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 1; g < NG; g++)
            if (memcmp(xhid[0], xhid[g], M64 * 8192 * 4) != 0) errs++;
        errs += check_inbox_cleared(ag_in, slot, M64, 4, "RedSK-AG");
        printf("[%s] Fused ReduceSplitK+PushAG TP4 (M=64, sk=2, errs=%d)\n", errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 15: Fused k_cb_gemm_bf16_m64_n64_tdm (flags=2 RS push) + RS_AG + AG8K === */
    {
        uint32_t M64 = 64, N8K = 8192, K = 128, slot = 0x08000000u;
        for (int g = 0; g < NG; g++) {
            uint16_t *A = extra1[g], *B = extra2[g];
            for (uint32_t m = 0; m < M64; m++)
                for (uint32_t k = 0; k < K; k++)
                    A[m * K + k] = f32_to_bf16_rne(0.1f * (float)(g + 1) * ((k & 3) == 0 ? 1.0f : -0.5f));
            for (uint32_t n = 0; n < N8K; n++)
                for (uint32_t k = 0; k < K; k++)
                    B[n * K + k] = f32_to_bf16_rne(0.05f * (float)((n + k) & 7));
        }
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 128);
            ka[0] = (uint64_t)p2p_a[g]; ka[1] = (uint64_t)extra1[g]; ka[2] = (uint64_t)extra2[g];
            ((uint32_t *)ka)[6] = M64; ((uint32_t *)ka)[7] = N8K; ((uint32_t *)ka)[8] = K;
            ((uint32_t *)ka)[9] = 1; ((uint32_t *)ka)[10] = 2; /* flags=2 fused RS push! */
            for (int p = 0; p < NG; p++) ka[6 + p] = (uint64_t)rs_in[p];
            ((uint32_t *)ka)[28] = g; ((uint32_t *)ka)[29] = slot;
            kfd_mgpu_enqueue(g, k_gemm64[g], ka, (1u << 13), 64, 27648);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 112);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
            ka[8] = (uint64_t)rs_in[g]; ka[9] = (uint64_t)p2p_a[g]; ka[10] = (uint64_t)p2p_b[g];
            ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = M64;
            ((uint32_t *)ka)[24] = 1; ((uint32_t *)ka)[25] = slot; ((uint32_t *)ka)[26] = slot;
            kfd_mgpu_enqueue(g, k_rs_ag[g], ka, (M64 << 2) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = alloc_ka(g, 48);
            ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_b[g]; ka[2] = (uint64_t)dst[g];
            ((uint32_t *)ka)[6] = g; ((uint32_t *)ka)[7] = M64; ((uint32_t *)ka)[8] = slot;
            kfd_mgpu_enqueue(g, k_ag_8k[g], ka, M64 * 8 * 128, 128, 0);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (int g = 1; g < NG; g++)
            if (memcmp(dst[0], dst[g], M64 * N8K * 4) != 0) errs++;
        /* Spot-check 16 rows x 64 cols across all 4 peer slices against CPU GEMM sum */
        float max_e = 0.0f;
        for (uint32_t m = 0; m < M64; m += 13) {
            for (uint32_t n = 0; n < N8K; n += 137) {
                float sum = 0.0f;
                for (int p = 0; p < NG; p++) {
                    float dot = 0.0f;
                    uint16_t *A = extra1[p], *B = extra2[p];
                    for (uint32_t k = 0; k < K; k++) dot += bf16_to_f32(A[m * K + k]) * bf16_to_f32(B[n * K + k]);
                    sum += bf16_to_f32(bf16_san(f32_to_bf16_rne(dot)));
                }
                float ref = bf16_to_f32(bf16_san(f32_to_bf16_rne(sum)));
                float e = fabsf(((float *)dst[0])[m * N8K + n] - ref);
                if (e > max_e) max_e = e;
            }
        }
        if (max_e > 0.05f) errs++;
        errs += check_inbox_cleared(rs_in, slot, M64, 4, "GEMM64-RS");
        errs += check_inbox_cleared(ag_in, slot, M64, 4, "GEMM64-AG");
        printf("[%s] Fused GEMM_M64_N64(flags=2 RS)+AR8K TP4 (max_err=%.5f, errs=%d)\n", errs ? "FAIL" : "PASS", max_e, errs);
        total_errs += errs;
    }

    return total_errs;
}

static int test_fp8_gqa_fused(void) {
    void *k_gqa[NG], *k_mrg[NG];
    load_kern_4("k_cb_gqa_mixed_splitkv_fp8.bin", k_gqa);
    load_kern_4("k_cb_gqa_splitkv_merge_bf16.bin", k_mrg);

    const uint32_t M = 16, n_tiles = 2, q_h = 32, kv_h = 4, max_pages_req = 32, n_pages = 64;
    const uint32_t seq_len = 96; // 6 pages
    float    *q_rot   = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * q_h * 64 * 4, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t  *k_pool  = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)n_pages * 16 * kv_h * 64, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t  *v_pool  = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)n_pages * 16 * kv_h * 64, KFD_ALLOC_VRAM_PUBLIC);
    float    *k_sc    = (float *)kfd_mgpu_alloc_vram(0, (size_t)n_pages * kv_h * 16 * 4, KFD_ALLOC_VRAM_PUBLIC);
    float    *v_sc    = (float *)kfd_mgpu_alloc_vram(0, (size_t)n_pages * kv_h * 16 * 4, KFD_ALLOC_VRAM_PUBLIC);
    float    *gate    = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * q_h * 64 * 4, KFD_ALLOC_VRAM_PUBLIC);
    float    *o_part  = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * q_h * 64 * 4, KFD_ALLOC_VRAM_PUBLIC);
    float    *ml_part = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * q_h * 2 * 4, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *out_ref = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)M * q_h * 64 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint16_t *out_fus = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)M * q_h * 64 * 2, KFD_ALLOC_VRAM_PUBLIC);
    uint32_t *bt      = (uint32_t *)kfd_mgpu_alloc_shared((size_t)2 * max_pages_req * 4);
    uint32_t *tiles   = (uint32_t *)kfd_mgpu_alloc_shared((size_t)n_tiles * 16);

    for (uint32_t i = 0; i < M * q_h * 64; i++) {
        q_rot[i] = ((float)((int)(i * 17 % 29) - 14)) * 0.1f;
        gate[i]  = ((float)((int)(i * 13 % 23) - 11)) * 0.15f;
    }
    // Fill FP8 E4M3 with small valid finite byte encodings (0x30..0x47 -> 0.25..3.5, sign bit alternating)
    for (size_t i = 0; i < (size_t)n_pages * 16 * kv_h * 64; i++) {
        uint8_t mag = (uint8_t)(0x30 + (i * 7 % 20));
        k_pool[i] = mag | ((i & 1) ? 0x80 : 0);
        v_pool[i] = (uint8_t)(0x30 + (i * 11 % 20)) | ((i & 2) ? 0x80 : 0);
    }
    for (size_t i = 0; i < (size_t)n_pages * kv_h * 16; i++) {
        k_sc[i] = 0.05f + 0.01f * (float)(i % 5);
        v_sc[i] = 0.04f + 0.01f * (float)(i % 7);
    }
    for (uint32_t r = 0; r < 2; r++)
        for (uint32_t p = 0; p < max_pages_req; p++)
            bt[r * max_pages_req + p] = (r * 16 + p) % n_pages;
    // Tile 0: req 0, tok_base=0, seq_pos=seq_len-8, tok_cnt=8; Tile 1: req 1, tok_base=8, seq_pos=seq_len-6, tok_cnt=6
    tiles[0] = 0; tiles[1] = seq_len - 8; tiles[2] = 0; tiles[3] = 8;
    tiles[4] = 8; tiles[5] = seq_len - 6; tiles[6] = 1; tiles[7] = 6;
    memset(out_ref, 0xCC, (size_t)M * q_h * 64 * 2);
    memset(out_fus, 0xDD, (size_t)M * q_h * 64 * 2);
    __sync_synchronize();

    reset_ka();
    // 1. Reference: 2-kernel (n_splits=1 -> O_part/ml_part -> k_cb_gqa_splitkv_merge_bf16)
    uint8_t *ka1 = (uint8_t *)alloc_ka(0, 112);
    *(uint64_t *)(ka1 + 0x00) = (uint64_t)o_part;
    *(uint64_t *)(ka1 + 0x08) = (uint64_t)q_rot;
    *(uint64_t *)(ka1 + 0x10) = (uint64_t)k_pool;
    *(uint64_t *)(ka1 + 0x18) = (uint64_t)v_pool;
    *(uint64_t *)(ka1 + 0x20) = (uint64_t)ml_part;
    *(uint32_t *)(ka1 + 0x28) = max_pages_req;
    *(uint32_t *)(ka1 + 0x2C) = n_tiles;
    *(uint32_t *)(ka1 + 0x30) = 1; // is_full_attn
    *(uint32_t *)(ka1 + 0x34) = q_h;
    *(uint32_t *)(ka1 + 0x38) = kv_h;
    *(uint32_t *)(ka1 + 0x3C) = 0xFFFFFFFFu;
    *(uint32_t *)(ka1 + 0x40) = M;
    *(uint32_t *)(ka1 + 0x44) = 1; // n_splits = 1
    *(uint64_t *)(ka1 + 0x48) = (uint64_t)bt;
    *(uint64_t *)(ka1 + 0x50) = (uint64_t)tiles;
    *(uint64_t *)(ka1 + 0x58) = (uint64_t)k_sc;
    *(uint64_t *)(ka1 + 0x60) = (uint64_t)v_sc;
    kfd_mgpu_enqueue(0, k_gqa[0], ka1, n_tiles * kv_h * 256, 256, 17408);

    uint8_t *kam = (uint8_t *)alloc_ka(0, 48);
    *(uint64_t *)(kam + 0x00) = (uint64_t)out_ref;
    *(uint64_t *)(kam + 0x08) = (uint64_t)o_part;
    *(uint64_t *)(kam + 0x10) = (uint64_t)ml_part;
    *(uint64_t *)(kam + 0x18) = (uint64_t)gate;
    *(uint32_t *)(kam + 0x20) = M * q_h;
    *(uint32_t *)(kam + 0x24) = 1;
    kfd_mgpu_enqueue(0, k_mrg[0], kam, M * q_h * 32, 32, 0);

    // 2. Fused single-split (n_splits=0 -> direct out_bf16 with gate in ml_part slot!)
    uint8_t *ka2 = (uint8_t *)alloc_ka(0, 112);
    memcpy(ka2, ka1, 112);
    *(uint64_t *)(ka2 + 0x00) = (uint64_t)out_fus;
    *(uint64_t *)(ka2 + 0x20) = (uint64_t)gate;
    *(uint32_t *)(ka2 + 0x44) = 0; // fused!
    kfd_mgpu_enqueue(0, k_gqa[0], ka2, n_tiles * kv_h * 256, 256, 17408);
    kfd_mgpu_sync_all();

    int errs = 0;
    float max_e = 0.0f;
    // Compare all valid tokens (tile 0: 0..7, tile 1: 8..13)
    for (uint32_t t = 0; t < 14; t++) {
        for (uint32_t i = 0; i < q_h * 64; i++) {
            uint16_t a = out_ref[t * q_h * 64 + i];
            uint16_t b = out_fus[t * q_h * 64 + i];
            float d = fabsf(bf16_to_f32(a) - bf16_to_f32(b));
            if (d > max_e) max_e = d;
            if (a != b) {
                if (errs < 3) fprintf(stderr, "  [FP8-GQA-FUSED] t=%u i=%u ref=0x%04x fus=0x%04x\n", t, i, a, b);
                errs++;
            }
        }
    }
    printf("[%s] FP8 GQA Fused n_splits=0 vs 2-Kernel Merge (max_err=%.6f, bit_diffs=%d)\n",
           errs ? "FAIL" : "PASS", max_e, errs);
    return errs;
}

static int test_moe_dn_m32_m16spec(void) {
    void *k_dn[NG];
    load_kern_4("k_cb_moe_dn_mxfp4_m32_persist.bin", k_dn);

    // 4 active slots with valid_rows = 7, 16 (M16 fast path!) and 17, 32 (M32 path!)
    const uint32_t n_act = 4, M = 32, N = 4096, K = 4096;
    const uint32_t a_slot_b  = M * (K / 2);
    const uint32_t as_slot_b = M * (K / 32);
    const uint32_t w_exp_b   = N * (K / 2);
    const uint32_t ws_exp_b  = N * (K / 32);

    float    *C_m16 = (float *)kfd_mgpu_alloc_vram(0, (size_t)n_act * M * N * 4, KFD_ALLOC_VRAM_PUBLIC);
    float    *C_ref = (float *)kfd_mgpu_alloc_vram(0, (size_t)n_act * M * N * 4, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t  *A     = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)n_act * a_slot_b, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t  *As    = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)n_act * as_slot_b, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t  *W     = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)2 * w_exp_b, KFD_ALLOC_VRAM_PUBLIC);
    uint8_t  *Ws    = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)2 * ws_exp_b, KFD_ALLOC_VRAM_PUBLIC);
    uint32_t *eloc_var = (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);
    uint32_t *eloc_full= (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);
    uint32_t *nact_v   = (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);

    for (size_t i = 0; i < (size_t)n_act * a_slot_b; i++) A[i] = (uint8_t)(((i * 37) & 0x77) | 0x11);
    for (size_t i = 0; i < (size_t)n_act * as_slot_b; i++) As[i] = 127; // scale = 1.0
    for (size_t i = 0; i < (size_t)2 * w_exp_b; i++) W[i] = (uint8_t)(((i * 53) & 0x77) | 0x22);
    for (size_t i = 0; i < (size_t)2 * ws_exp_b; i++) Ws[i] = 127;

    uint32_t vrs[4] = {7, 16, 17, 32};
    for (uint32_t s = 0; s < 4; s++) {
        uint32_t e = s & 1;
        eloc_var[s]  = e | (vrs[s] << 8);
        eloc_full[s] = e | (32u << 8); // forces M32 path for reference comparison!
    }
    nact_v[0] = n_act;
    memset(C_m16, 0, (size_t)n_act * M * N * 4);
    memset(C_ref, 0, (size_t)n_act * M * N * 4);
    __sync_synchronize();

    reset_ka();
    uint8_t *ka1 = (uint8_t *)alloc_ka(0, 96);
    *(uint64_t *)(ka1 + 0x00) = (uint64_t)C_m16;
    *(uint64_t *)(ka1 + 0x08) = (uint64_t)A;
    *(uint64_t *)(ka1 + 0x10) = (uint64_t)As;
    *(uint64_t *)(ka1 + 0x18) = (uint64_t)W;
    *(uint64_t *)(ka1 + 0x20) = (uint64_t)Ws;
    *(uint64_t *)(ka1 + 0x28) = (uint64_t)eloc_var;
    *(uint32_t *)(ka1 + 0x30) = M;
    *(uint32_t *)(ka1 + 0x34) = N;
    *(uint32_t *)(ka1 + 0x38) = K;
    *(uint32_t *)(ka1 + 0x3C) = a_slot_b;
    *(uint32_t *)(ka1 + 0x40) = as_slot_b;
    *(uint32_t *)(ka1 + 0x44) = w_exp_b;
    *(uint32_t *)(ka1 + 0x48) = ws_exp_b;
    *(uint64_t *)(ka1 + 0x50) = (uint64_t)nact_v;
    kfd_mgpu_enqueue(0, k_dn[0], ka1, 1024 * 128, 128, 73728);

    uint8_t *ka2 = (uint8_t *)alloc_ka(0, 96);
    memcpy(ka2, ka1, 96);
    *(uint64_t *)(ka2 + 0x00) = (uint64_t)C_ref;
    *(uint64_t *)(ka2 + 0x28) = (uint64_t)eloc_full;
    kfd_mgpu_enqueue(0, k_dn[0], ka2, 1024 * 128, 128, 73728);
    kfd_mgpu_sync_all();

    int errs = 0;
    float max_e = 0.0f;
    for (uint32_t s = 0; s < 4; s++) {
        for (uint32_t r = 0; r < vrs[s]; r++) {
            for (uint32_t c = 0; c < N; c++) {
                size_t idx = ((size_t)s * M + r) * N + c;
                float d = fabsf(C_m16[idx] - C_ref[idx]);
                if (d > max_e) max_e = d;
                if (d > 1e-4f) {
                    if (errs < 3) fprintf(stderr, "  [MOE-DN-M16] s=%u vr=%u r=%u c=%u got=%.5f ref=%.5f\n",
                                          s, vrs[s], r, c, C_m16[idx], C_ref[idx]);
                    errs++;
                }
            }
        }
    }
    printf("[%s] MoE DN M32 valid_rows<=16 M16-Spec (vr=7,16,17,32, max_err=%.6f, errs=%d)\n",
           errs ? "FAIL" : "PASS", max_e, errs);
    return errs;
}

static int test_lamp_ar1hop(void) {
    void *k_bcast[NG], *k_ar_f32[NG], *k_ar_tail[NG];
    load_kern_4("k_cb_lamp_bcast8k_bf16.bin", k_bcast);
    load_kern_4("k_cb_lamp_ar1hop_8k_f32.bin", k_ar_f32);
    load_kern_4("k_cb_lamp_ar1hop_attn_tail_bf16.bin", k_ar_tail);

    const uint32_t M = 64; // max 1-hop M!
    void *rs_in[NG], *p2p_a[NG], *out_f32[NG], *xhid[NG], *xbf16[NG], *w1[NG], *w2[NG];
    for (int g = 0; g < NG; g++) {
        rs_in[g]   = kfd_mgpu_alloc_vram_p2p(g, 192ULL << 20);
        p2p_a[g]   = kfd_mgpu_alloc_vram_p2p(g, 4ULL << 20);
        out_f32[g] = kfd_mgpu_alloc_vram(g, (size_t)M * 8192 * 4, KFD_ALLOC_VRAM_PUBLIC);
        xhid[g]    = kfd_mgpu_alloc_vram(g, (size_t)M * 8192 * 4, KFD_ALLOC_VRAM_PUBLIC);
        xbf16[g]   = kfd_mgpu_alloc_vram(g, (size_t)M * 8192 * 2, KFD_ALLOC_VRAM_PUBLIC);
        w1[g]      = kfd_mgpu_alloc_vram(g, 8192 * 2, KFD_ALLOC_VRAM_PUBLIC);
        w2[g]      = kfd_mgpu_alloc_vram(g, 8192 * 2, KFD_ALLOC_VRAM_PUBLIC);
        if (!rs_in[g] || !p2p_a[g] || !out_f32[g] || !xhid[g] || !xbf16[g] || !w1[g] || !w2[g]) {
            fprintf(stderr, "OOM in test_lamp_ar1hop g=%d\n", g);
            return 1;
        }
        uint32_t *r32 = (uint32_t *)rs_in[g];
        for (size_t i = 0; i < (192ULL << 20) / 4; i++) r32[i] = 0x80008000u;
    }

    int total_errs = 0;
    /* === Test 17: 1-Hop Bcast8K + AR1Hop_8K_F32 (M=64, slot=1 -> +64MiB) === */
    {
        uint32_t slot = 1u << 26;
        for (int g = 0; g < NG; g++) {
            uint16_t *in = (uint16_t *)p2p_a[g];
            for (uint32_t m = 0; m < M; m++)
                for (uint32_t c = 0; c < 8192; c++) {
                    uint16_t v = f32_to_bf16_rne(0.25f * (float)(g + 1) + 0.01f * sinf((float)(m * 13 + c)));
                    if ((m + c) % 97 == 0) v = 0x8000u; // test -0.0 sanitization!
                    in[m * 8192 + c] = v;
                }
        }
        __sync_synchronize();
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = (uint64_t *)alloc_ka(g, 96);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)rs_in[p];
            ka[8] = (uint64_t)p2p_a[g];
            ((uint32_t *)ka)[18] = g;
            ((uint32_t *)ka)[19] = M;
            ((uint32_t *)ka)[20] = 0;
            ((uint32_t *)ka)[21] = slot;
            kfd_mgpu_enqueue_norel(g, k_bcast[g], ka, (M * 16) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = (uint64_t *)alloc_ka(g, 48);
            ka[0] = (uint64_t)rs_in[g];
            ka[1] = (uint64_t)p2p_a[g];
            ka[2] = (uint64_t)out_f32[g];
            ((uint32_t *)ka)[6] = g;
            ((uint32_t *)ka)[7] = M;
            ((uint32_t *)ka)[8] = slot;
            kfd_mgpu_enqueue(g, k_ar_f32[g], ka, (M * 8) * 128, 128, 0);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;

        int errs = 0;
        for (int g = 1; g < NG; g++)
            if (memcmp(out_f32[0], out_f32[g], (size_t)M * 8192 * 4) != 0) errs++;
        float max_e = 0.0f;
        for (uint32_t m = 0; m < M; m++) {
            for (uint32_t c = 0; c < 8192; c++) {
                float s = 0.0f;
                for (int p = 0; p < NG; p++) s += bf16_to_f32(bf16_san(((uint16_t *)p2p_a[p])[m * 8192 + c]));
                float e = fabsf(((float *)out_f32[0])[m * 8192 + c] - s);
                if (e > max_e) max_e = e;
                if (e > 1e-5f) errs++;
            }
        }
        // Verify EVERY byte written to rs_in[g][slot][p][0..M*16384) was self-cleared back to 0x80008000!
        for (int g = 0; g < NG; g++) {
            uint8_t *base = (uint8_t *)rs_in[g] + slot;
            for (int p = 0; p < NG; p++) {
                if (p == g) continue;
                uint32_t *slice = (uint32_t *)(base + ((size_t)p << 24));
                for (size_t i = 0; i < (size_t)M * 4096; i++) {
                    if (slice[i] != 0x80008000u) {
                        if (errs < 3) fprintf(stderr, "  [AR1HOP-F32] inbox NOT cleared g=%d p=%d i=%zu val=0x%08x\n", g, p, i, slice[i]);
                        errs++;
                    }
                }
            }
        }
        printf("[%s] 1-Hop Lamport 8K AR->F32 TP4 (M=%u, max_err=%.6f, errs=%d)\n", errs ? "FAIL" : "PASS", M, max_e, errs);
        total_errs += errs;
    }

    /* === Test 18: 1-Hop Bcast8K + AR1Hop_AttnTail_BF16 (M=64, slot=2 -> +128MiB) === */
    {
        uint32_t slot = 2u << 26;
        for (int g = 0; g < NG; g++) {
            uint16_t *in = (uint16_t *)p2p_a[g], *rg = (uint16_t *)w1[g], *pn = (uint16_t *)w2[g];
            float *xh = (float *)xhid[g];
            for (uint32_t c = 0; c < 8192; c++) {
                rg[c] = f32_to_bf16_rne(0.1f * sinf((float)c * 0.01f));
                pn[c] = f32_to_bf16_rne(0.05f * cosf((float)c * 0.02f));
            }
            for (uint32_t m = 0; m < M; m++) {
                for (uint32_t c = 0; c < 8192; c++) {
                    in[m * 8192 + c] = f32_to_bf16_rne(0.2f * (float)(g + 1) + 0.02f * sinf((float)(m * 11 + c)));
                    xh[m * 8192 + c] = 0.5f * cosf((float)(m * 7 + c) * 0.01f);
                }
            }
        }
        __sync_synchronize();
        reset_ka();
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = (uint64_t *)alloc_ka(g, 96);
            for (int p = 0; p < NG; p++) ka[p] = (uint64_t)rs_in[p];
            ka[8] = (uint64_t)p2p_a[g];
            ((uint32_t *)ka)[18] = g;
            ((uint32_t *)ka)[19] = M;
            ((uint32_t *)ka)[20] = 0;
            ((uint32_t *)ka)[21] = slot;
            kfd_mgpu_enqueue_norel(g, k_bcast[g], ka, (M * 16) * 64, 64, 0);
        }
        for (int g = 0; g < NG; g++) {
            uint64_t *ka = (uint64_t *)alloc_ka(g, 80);
            ka[0] = (uint64_t)rs_in[g];
            ka[1] = (uint64_t)p2p_a[g];
            ka[2] = (uint64_t)xhid[g];
            ka[3] = (uint64_t)xbf16[g];
            ka[4] = (uint64_t)w1[g];
            ka[5] = (uint64_t)w2[g];
            ((uint32_t *)ka)[12] = M;
            ((uint32_t *)ka)[13] = 0x322BCC77u; /* 1e-8 */
            ((uint32_t *)ka)[14] = 0x3727C5ACu; /* 1e-5 */
            ((uint32_t *)ka)[15] = 0x40555555u; /* 1/0.3 */
            ((uint32_t *)ka)[16] = g;
            ((uint32_t *)ka)[17] = slot;
            kfd_mgpu_enqueue(g, k_ar_tail[g], ka, M * 256, 256, 32);
        }
        if (kfd_mgpu_sync_all() < 0) return 1;

        int errs = 0;
        for (int g = 1; g < NG; g++) {
            if (memcmp(xhid[0], xhid[g], (size_t)M * 8192 * 4) != 0) errs++;
            if (memcmp(xbf16[0], xbf16[g], (size_t)M * 8192 * 2) != 0) errs++;
        }
        float max_e = 0.0f;
        for (uint32_t m = 0; m < M; m++) {
            float y[8192], ssq = 0.0f;
            for (uint32_t c = 0; c < 8192; c++) {
                float s = 0.0f;
                for (int p = 0; p < NG; p++) s += bf16_to_f32(bf16_san(((uint16_t *)p2p_a[p])[m * 8192 + c]));
                y[c] = s; // 1-hop reduces directly in F32 (no intermediate BF16 quantization!)
                ssq += y[c] * y[c];
            }
            float irms = 1.0f / sqrtf(ssq / 8192.0f + 1e-8f);
            for (uint32_t c = 0; c < 8192; c++) {
                float x0 = 0.5f * cosf((float)(m * 7 + c) * 0.01f);
                float gt = bf16_to_f32(((uint16_t *)w1[0])[c]);
                float sig = 1.0f / (1.0f + expf(-gt * (1.0f / 0.3f)));
                float c0 = sqrtf(fmaxf(1e-12f, 1.0f - sig * sig));
                float ref = c0 * x0 + sig * (y[c] * irms);
                float e = fabsf(((float *)xhid[0])[m * 8192 + c] - ref);
                if (e > max_e) max_e = e;
            }
        }
        if (max_e > 1e-3f) errs++;
        for (int g = 0; g < NG; g++) {
            uint8_t *base = (uint8_t *)rs_in[g] + slot;
            for (int p = 0; p < NG; p++) {
                if (p == g) continue;
                uint32_t *slice = (uint32_t *)(base + ((size_t)p << 24));
                for (size_t i = 0; i < (size_t)M * 4096; i++) {
                    if (slice[i] != 0x80008000u) {
                        if (errs < 3) fprintf(stderr, "  [AR1HOP-TAIL] inbox NOT cleared g=%d p=%d i=%zu val=0x%08x\n", g, p, i, slice[i]);
                        errs++;
                    }
                }
            }
        }
        printf("[%s] 1-Hop Lamport 8K AttnTail TP4 (M=%u, max_err=%.6f, errs=%d)\n", errs ? "FAIL" : "PASS", M, max_e, errs);
        total_errs += errs;
    }
    return total_errs;
}

static int test_wave7_kernels(void) {
    int total_errs = 0;

    /* === Test 19: k_cb_gemm_bf16_m64_n64_ab_rs TP4 (M=30 & M=64, N=8192, K=2048, flags=2) === */
    {
        void *k_ab_rs[NG], *k_ref_rs[NG], *k_rs_ag[NG], *k_ag_f32[NG];
        load_kern_4("k_cb_gemm_bf16_m64_n64_ab_rs.bin", k_ab_rs);
        load_kern_4("k_cb_gemm_bf16_m64_n64_tdm.bin", k_ref_rs);
        load_kern_4("k_cb_lamp_rs_push_ag_bf16.bin", k_rs_ag);
        load_kern_4("k_cb_lamp_ag_8k_f32.bin", k_ag_f32);

        void *rs_in[NG], *ag_in[NG], *p2p_a[NG], *p2p_b[NG], *A_buf[NG], *B_buf[NG], *out_ab[NG], *out_ref[NG];
        for (int g = 0; g < NG; g++) {
            rs_in[g]   = kfd_mgpu_alloc_vram_p2p(g, 192ULL * 1024 * 1024);
            ag_in[g]   = kfd_mgpu_alloc_vram_p2p(g, 192ULL * 1024 * 1024);
            p2p_a[g]   = kfd_mgpu_alloc_vram_p2p(g, 64 * 8192 * 2);
            p2p_b[g]   = kfd_mgpu_alloc_vram_p2p(g, 64 * 2048 * 2);
            A_buf[g]   = kfd_mgpu_alloc_vram(g, 64 * 2048 * 2, KFD_ALLOC_VRAM_PUBLIC);
            B_buf[g]   = kfd_mgpu_alloc_vram(g, 8192 * 2048 * 2, KFD_ALLOC_VRAM_PUBLIC);
            out_ab[g]  = kfd_mgpu_alloc_vram(g, 64 * 8192 * 4, KFD_ALLOC_VRAM_PUBLIC);
            out_ref[g] = kfd_mgpu_alloc_vram(g, 64 * 8192 * 4, KFD_ALLOC_VRAM_PUBLIC);
            uint32_t *rp = (uint32_t *)rs_in[g], *ap = (uint32_t *)ag_in[g];
            for (size_t i = 0; i < (192ULL * 1024 * 1024) / 4; i++) { rp[i] = 0x80008000u; ap[i] = 0x80008000u; }
            uint16_t *a = (uint16_t *)A_buf[g], *b = (uint16_t *)B_buf[g];
            for (size_t i = 0; i < 64 * 2048; i++) a[i] = f32_to_bf16_rne(0.1f * sinf((float)(i + g * 131) * 0.03f));
            for (size_t i = 0; i < 8192 * 2048; i++) b[i] = f32_to_bf16_rne(0.05f * cosf((float)((i & 4095) + g * 73) * 0.02f));
        }
        __sync_synchronize();

        uint32_t test_ms[2] = {30, 64};
        int errs = 0;
        float max_e = 0.0f;
        for (int t = 0; t < 2; t++) {
            uint32_t M = test_ms[t], slot = (uint32_t)t * 0x04000000u;
            uint32_t mt = (M + 63) >> 6;
            /* Run AB_RS -> RS_PUSH_AG -> AG_8K_F32 */
            reset_ka();
            for (int g = 0; g < NG; g++) {
                uint64_t *ka = (uint64_t *)alloc_ka(g, 128);
                ka[0] = (uint64_t)p2p_a[g]; ka[1] = (uint64_t)A_buf[g]; ka[2] = (uint64_t)B_buf[g];
                ((uint32_t *)ka)[6] = M; ((uint32_t *)ka)[7] = 8192; ((uint32_t *)ka)[8] = 2048;
                ((uint32_t *)ka)[9] = 1; ((uint32_t *)ka)[10] = 2;
                for (int p = 0; p < NG; p++) ka[6 + p] = (uint64_t)rs_in[p];
                ((uint32_t *)ka)[28] = g; ((uint32_t *)ka)[29] = slot;
                kfd_mgpu_enqueue(g, k_ab_rs[g], ka, mt * 128 * 32, 32, 55296);
            }
            for (int g = 0; g < NG; g++) {
                uint64_t *ka = (uint64_t *)alloc_ka(g, 112);
                for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
                ka[8] = (uint64_t)rs_in[g]; ka[9] = (uint64_t)p2p_a[g]; ka[10] = (uint64_t)p2p_b[g];
                ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = M; ((uint32_t *)ka)[24] = 1;
                ((uint32_t *)ka)[25] = slot; ((uint32_t *)ka)[26] = slot;
                kfd_mgpu_enqueue(g, k_rs_ag[g], ka, (M << 2) * 64, 64, 0);
            }
            for (int g = 0; g < NG; g++) {
                uint64_t *ka = (uint64_t *)alloc_ka(g, 48);
                ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_b[g]; ka[2] = (uint64_t)out_ab[g];
                ((uint32_t *)ka)[6] = g; ((uint32_t *)ka)[7] = M; ((uint32_t *)ka)[8] = slot;
                kfd_mgpu_enqueue(g, k_ag_f32[g], ka, M * 8 * 128, 128, 0);
            }
            if (kfd_mgpu_sync_all() < 0) return 1;

            /* Verify RS & AG inbox self-cleared */
            for (int g = 0; g < NG; g++) {
                uint8_t *rb = (uint8_t *)rs_in[g] + slot, *ab = (uint8_t *)ag_in[g] + slot;
                for (int p = 0; p < NG; p++) {
                    if (p == g) continue;
                    for (uint32_t m = 0; m < M; m++) {
                        uint32_t *rr = (uint32_t *)(rb + ((size_t)p << 24) + ((size_t)m << 12));
                        uint32_t *ar = (uint32_t *)(ab + ((size_t)p << 24) + ((size_t)m << 12));
                        for (uint32_t i = 0; i < 1024; i++) {
                            if (rr[i] != 0x80008000u || ar[i] != 0x80008000u) errs++;
                        }
                    }
                }
            }

            /* Run reference M64_N64_TDM (flags=2) -> RS_PUSH_AG -> AG_8K_F32 */
            reset_ka();
            for (int g = 0; g < NG; g++) {
                uint64_t *ka = (uint64_t *)alloc_ka(g, 128);
                ka[0] = (uint64_t)p2p_a[g]; ka[1] = (uint64_t)A_buf[g]; ka[2] = (uint64_t)B_buf[g];
                ((uint32_t *)ka)[6] = M; ((uint32_t *)ka)[7] = 8192; ((uint32_t *)ka)[8] = 2048;
                ((uint32_t *)ka)[9] = 1; ((uint32_t *)ka)[10] = 2;
                for (int p = 0; p < NG; p++) ka[6 + p] = (uint64_t)rs_in[p];
                ((uint32_t *)ka)[28] = g; ((uint32_t *)ka)[29] = slot;
                kfd_mgpu_enqueue(g, k_ref_rs[g], ka, mt * 128 * 64, 64, 27648);
            }
            for (int g = 0; g < NG; g++) {
                uint64_t *ka = (uint64_t *)alloc_ka(g, 112);
                for (int p = 0; p < NG; p++) ka[p] = (uint64_t)ag_in[p];
                ka[8] = (uint64_t)rs_in[g]; ka[9] = (uint64_t)p2p_a[g]; ka[10] = (uint64_t)p2p_b[g];
                ((uint32_t *)ka)[22] = g; ((uint32_t *)ka)[23] = M; ((uint32_t *)ka)[24] = 1;
                ((uint32_t *)ka)[25] = slot; ((uint32_t *)ka)[26] = slot;
                kfd_mgpu_enqueue(g, k_rs_ag[g], ka, (M << 2) * 64, 64, 0);
            }
            for (int g = 0; g < NG; g++) {
                uint64_t *ka = (uint64_t *)alloc_ka(g, 48);
                ka[0] = (uint64_t)ag_in[g]; ka[1] = (uint64_t)p2p_b[g]; ka[2] = (uint64_t)out_ref[g];
                ((uint32_t *)ka)[6] = g; ((uint32_t *)ka)[7] = M; ((uint32_t *)ka)[8] = slot;
                kfd_mgpu_enqueue(g, k_ag_f32[g], ka, M * 8 * 128, 128, 0);
            }
            if (kfd_mgpu_sync_all() < 0) return 1;

            for (int g = 0; g < NG; g++) {
                float *a = (float *)out_ab[g], *r = (float *)out_ref[g];
                for (size_t i = 0; i < (size_t)M * 8192; i++) {
                    float d = fabsf(a[i] - r[i]);
                    if (d > max_e) max_e = d;
                    if (d > 1e-3f) errs++;
                }
            }
        }
        printf("[%s] GEMM BF16 M64_N64_AB_RS TP4 (M=30,64, max_err=%.6f, errs=%d)\n",
               errs ? "FAIL" : "PASS", max_e, errs);
        total_errs += errs;
    }

    /* === Test 20: DFlash2 Fused FP8 Top-1 + Reduce (M=70, N=50512, K=8192, write_capped=2) === */
    {
        void *k_top1[NG], *k_red[NG], *k_ref_g[NG], *k_ref_a[NG];
        load_kern_4("k_cb_df_top1_fp8.bin", k_top1);
        load_kern_4("k_cb_df_top1_reduce.bin", k_red);
        load_kern_4("k_cb_gemm_fp8_m64_n128_tdm.bin", k_ref_g);
        load_kern_dir_4(SDIR, "k_lmhead_softcap_argmax.bin", k_ref_a);

        const uint32_t M = 70, N = 50512, K = 8192, voff = N * 2;
        uint8_t *A   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * K, KFD_ALLOC_VRAM_PUBLIC);
        uint8_t *B   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * K, KFD_ALLOC_VRAM_PUBLIC);
        float   *scB = (float *)kfd_mgpu_alloc_vram(0, (size_t)N * 4, KFD_ALLOC_VRAM_PUBLIC);
        float   *C1  = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        float   *C2  = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        float   *v1  = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * 4, KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *i1 = (uint32_t *)kfd_mgpu_alloc_vram(0, (size_t)M * 4, KFD_ALLOC_VRAM_PUBLIC);
        float   *v2  = (float *)kfd_mgpu_alloc_vram(0, (size_t)M * 4, KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *i2 = (uint32_t *)kfd_mgpu_alloc_vram(0, (size_t)M * 4, KFD_ALLOC_VRAM_PUBLIC);

        /* Populate valid non-NaN OCP FP8 E4M3 values (0x00..0x3F positive, 0x80..0xBF negative) */
        for (size_t i = 0; i < (size_t)M * K; i++) A[i] = (uint8_t)(((i * 29) & 0x37) | ((i & 3) == 0 ? 0x80 : 0x00));
        for (size_t i = 0; i < (size_t)N * K; i++) B[i] = (uint8_t)(((i * 17 + (i >> 13)) & 0x37) | ((i & 5) == 0 ? 0x80 : 0x00));
        for (uint32_t n = 0; n < N; n++) scB[n] = 0.01f + 0.0005f * (float)(n & 63);
        __sync_synchronize();

        uint32_t gx = ((M + 63) >> 6) * ((N + 127) >> 7) * 128;
        reset_ka();
        uint8_t *ka = (uint8_t *)alloc_ka(0, 64);
        *(uint64_t *)(ka + 0x00) = (uint64_t)C1; *(uint64_t *)(ka + 0x08) = (uint64_t)A; *(uint64_t *)(ka + 0x10) = (uint64_t)B;
        *(uint32_t *)(ka + 0x18) = M; *(uint32_t *)(ka + 0x1C) = N; *(uint32_t *)(ka + 0x20) = K; *(uint32_t *)(ka + 0x24) = 1;
        *(uint64_t *)(ka + 0x30) = (uint64_t)scB; *(uint64_t *)(ka + 0x38) = 0;
        kfd_mgpu_enqueue(0, k_top1[0], ka, gx, 128, 55296);

        uint8_t *kr = (uint8_t *)alloc_ka(0, 40);
        *(uint64_t *)(kr + 0x00) = (uint64_t)v1; *(uint64_t *)(kr + 0x08) = (uint64_t)i1; *(uint64_t *)(kr + 0x10) = (uint64_t)C1;
        *(uint32_t *)(kr + 0x18) = N; *(uint32_t *)(kr + 0x1C) = voff; *(uint32_t *)(kr + 0x20) = M; *(uint32_t *)(kr + 0x24) = 2;
        kfd_mgpu_enqueue(0, k_red[0], kr, M * 32, 32, 0);

        uint8_t *ka2 = (uint8_t *)alloc_ka(0, 64);
        memcpy(ka2, ka, 64); *(uint64_t *)(ka2 + 0x00) = (uint64_t)C2;
        kfd_mgpu_enqueue(0, k_ref_g[0], ka2, gx, 128, 55296);

        uint8_t *kr2 = (uint8_t *)alloc_ka(0, 40);
        memcpy(kr2, kr, 40); *(uint64_t *)(kr2 + 0x00) = (uint64_t)v2; *(uint64_t *)(kr2 + 0x08) = (uint64_t)i2; *(uint64_t *)(kr2 + 0x10) = (uint64_t)C2;
        kfd_mgpu_enqueue(0, k_ref_a[0], kr2, M * 32, 32, 0);
        if (kfd_mgpu_sync_all() < 0) return 1;

        int errs = 0;
        for (uint32_t m = 0; m < M; m++) {
            uint32_t b1, b2;
            memcpy(&b1, &v1[m], 4); memcpy(&b2, &v2[m], 4);
            if (i1[m] != i2[m] || b1 != b2) {
                if (errs < 3) fprintf(stderr, "  [DF-TOP1] m=%u got=(%u,%.6f) ref=(%u,%.6f)\n", m, i1[m], v1[m], i2[m], v2[m]);
                errs++;
            }
        }
        printf("[%s] DFlash2 Fused FP8 Top-1 + Reduce TP4 (M=%u, N=%u, exact_bit_diffs=%d)\n",
               errs ? "FAIL" : "PASS", M, N, errs);
        total_errs += errs;
    }

    /* === Test 21: MoE GU M16 Singleton SwiGLU in Registers (valid_rows=1 vs valid_rows=2) === */
    {
        void *k_gu[NG];
        load_kern_4("k_cb_moe_gu_mxfp4_persist.bin", k_gu);

        const uint32_t M = 16, N = 4096, K = 4096;
        uint8_t  *out1  = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * (N / 2), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *sc1   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * (N / 32), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *out2  = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * (N / 2), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *sc2   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * (N / 32), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *A     = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * (K / 2), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *As    = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * (K / 32), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *Wg    = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * (K / 2), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *Wgs   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * (K / 32), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *Wu    = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * (K / 2), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *Wus   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * (K / 32), KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *el1   = (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *el2   = (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *meta  = (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);

        for (size_t i = 0; i < (size_t)M * (K / 2); i++) A[i] = (uint8_t)(((i * 31) & 0x77) | 0x11);
        for (size_t i = 0; i < (size_t)M * (K / 32); i++) As[i] = 127;
        for (size_t i = 0; i < (size_t)N * (K / 2); i++) {
            Wg[i] = (uint8_t)(((i * 19) & 0x77) | 0x22);
            Wu[i] = (uint8_t)(((i * 43) & 0x77) | 0x13);
        }
        for (size_t i = 0; i < (size_t)N * (K / 32); i++) { Wgs[i] = 127; Wus[i] = 127; }
        el1[0] = 0u | (1u << 8); /* valid_rows = 1 -> singleton fast path! */
        el2[0] = 0u | (2u << 8); /* valid_rows = 2 -> standard LDS path! */
        meta[0] = 1;
        memset(out1, 0, (size_t)M * (N / 2)); memset(sc1, 0, (size_t)M * (N / 32));
        memset(out2, 0, (size_t)M * (N / 2)); memset(sc2, 0, (size_t)M * (N / 32));
        __sync_synchronize();

        reset_ka();
        uint8_t *ka1 = (uint8_t *)alloc_ka(0, 128);
        *(uint64_t *)(ka1 + 0x00) = (uint64_t)out1; *(uint64_t *)(ka1 + 0x08) = (uint64_t)sc1;
        *(uint64_t *)(ka1 + 0x10) = (uint64_t)A;    *(uint64_t *)(ka1 + 0x18) = (uint64_t)As;
        *(uint64_t *)(ka1 + 0x20) = (uint64_t)Wg;   *(uint64_t *)(ka1 + 0x28) = (uint64_t)Wgs;
        *(uint64_t *)(ka1 + 0x30) = (uint64_t)Wu;   *(uint64_t *)(ka1 + 0x38) = (uint64_t)Wus;
        *(uint64_t *)(ka1 + 0x40) = (uint64_t)el1;
        *(uint32_t *)(ka1 + 0x48) = M; *(uint32_t *)(ka1 + 0x4C) = N; *(uint32_t *)(ka1 + 0x50) = K;
        *(uint32_t *)(ka1 + 0x54) = N * (K / 2); *(uint32_t *)(ka1 + 0x58) = N * (K / 32);
        *(uint32_t *)(ka1 + 0x5C) = 0; *(uint64_t *)(ka1 + 0x60) = (uint64_t)meta;
        kfd_mgpu_enqueue(0, k_gu[0], ka1, 1024 * 32, 32, 26624);

        uint8_t *ka2 = (uint8_t *)alloc_ka(0, 128);
        memcpy(ka2, ka1, 128);
        *(uint64_t *)(ka2 + 0x00) = (uint64_t)out2; *(uint64_t *)(ka2 + 0x08) = (uint64_t)sc2;
        *(uint64_t *)(ka2 + 0x40) = (uint64_t)el2;
        kfd_mgpu_enqueue(0, k_gu[0], ka2, 1024 * 32, 32, 26624);
        if (kfd_mgpu_sync_all() < 0) return 1;

        int errs = 0;
        for (uint32_t i = 0; i < N / 2; i++) if (out1[i] != out2[i]) errs++;
        for (uint32_t i = 0; i < N / 32; i++) if (sc1[i] != sc2[i]) errs++;
        printf("[%s] MoE GU M16 Singleton SwiGLU in Regs (vr=1 vs vr=2, exact_byte_diffs=%d)\n",
               errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 22: Small-M BF16 M16_N64_AB vs M64_N64_AB (M=1,7,8,16, sk=1 & sk=4, flags=0 & 1) === */
    {
        void *k_m16[NG], *k_m64[NG], *k_m64_bf[NG];
        load_kern_4("k_cb_gemm_bf16_m16_n64_ab.bin", k_m16);
        load_kern_4("k_cb_gemm_bf16_m64_n64_ab.bin", k_m64);
        load_kern_4("k_cb_gemm_bf16_m64_n64_tdm.bin", k_m64_bf);

        const uint32_t N = 4608, K = 8192;
        uint16_t *A  = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)16 * K * 2, KFD_ALLOC_VRAM_PUBLIC);
        uint16_t *B  = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)N * K * 2, KFD_ALLOC_VRAM_PUBLIC);
        float    *C1 = (float *)kfd_mgpu_alloc_vram(0, (size_t)8 * 16 * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        float    *C2 = (float *)kfd_mgpu_alloc_vram(0, (size_t)8 * 16 * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        uint16_t *B1 = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)16 * N * 2, KFD_ALLOC_VRAM_PUBLIC);
        uint16_t *B2 = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)16 * N * 2, KFD_ALLOC_VRAM_PUBLIC);
        for (size_t i = 0; i < (size_t)16 * K; i++) A[i] = f32_to_bf16_rne(0.15f * sinf((float)i * 0.013f));
        for (size_t i = 0; i < (size_t)N * K; i++) B[i] = f32_to_bf16_rne(0.05f * cosf((float)(i & 8191) * 0.021f + (float)(i >> 13)));
        __sync_synchronize();

        uint32_t ms[4] = {1, 7, 8, 16};
        int errs = 0;
        for (int mi = 0; mi < 4; mi++) {
            uint32_t M = ms[mi];
            uint32_t sks[3] = {1, 4, 8};
            for (int si = 0; si < 3; si++) {
                uint32_t sk = sks[si];
                reset_ka();
                uint8_t *ka1 = (uint8_t *)alloc_ka(0, 48);
                *(uint64_t *)(ka1 + 0x00) = (uint64_t)C1; *(uint64_t *)(ka1 + 0x08) = (uint64_t)A; *(uint64_t *)(ka1 + 0x10) = (uint64_t)B;
                *(uint32_t *)(ka1 + 0x18) = M; *(uint32_t *)(ka1 + 0x1C) = N; *(uint32_t *)(ka1 + 0x20) = K; *(uint32_t *)(ka1 + 0x24) = sk;
                kfd_mgpu_enqueue(0, k_m16[0], ka1, (N / 64) * sk * 32, 32, 34560);

                uint8_t *ka2 = (uint8_t *)alloc_ka(0, 48);
                memcpy(ka2, ka1, 48); *(uint64_t *)(ka2 + 0x00) = (uint64_t)C2;
                kfd_mgpu_enqueue(0, k_m64[0], ka2, (N / 64) * sk * 32, 32, 55296);
                if (kfd_mgpu_sync_all() < 0) return 1;

                size_t tot = (size_t)sk * M * N;
                for (size_t i = 0; i < tot; i++) {
                    if (fabsf(C1[i] - C2[i]) > 1e-4f) {
                        if (errs < 3) fprintf(stderr, "  [BF16-M16] M=%u sk=%u i=%zu got=%.6f ref=%.6f\n", M, sk, i, C1[i], C2[i]);
                        errs++;
                    }
                }
            }
            /* Also test flags=1 BF16 direct store at sk=1 */
            reset_ka();
            uint8_t *ka1 = (uint8_t *)alloc_ka(0, 48);
            *(uint64_t *)(ka1 + 0x00) = (uint64_t)B1; *(uint64_t *)(ka1 + 0x08) = (uint64_t)A; *(uint64_t *)(ka1 + 0x10) = (uint64_t)B;
            *(uint32_t *)(ka1 + 0x18) = M; *(uint32_t *)(ka1 + 0x1C) = N; *(uint32_t *)(ka1 + 0x20) = K;
            *(uint32_t *)(ka1 + 0x24) = 1; *(uint32_t *)(ka1 + 0x28) = 1;
            kfd_mgpu_enqueue(0, k_m16[0], ka1, (N / 64) * 32, 32, 34560);
            uint8_t *ka2 = (uint8_t *)alloc_ka(0, 48);
            memcpy(ka2, ka1, 48); *(uint64_t *)(ka2 + 0x00) = (uint64_t)B2;
            kfd_mgpu_enqueue(0, k_m64_bf[0], ka2, (N / 64) * 64, 64, 27648);
            if (kfd_mgpu_sync_all() < 0) return 1;
            for (size_t i = 0; i < (size_t)M * N; i++) {
                if (B1[i] != B2[i]) {
                    if (errs < 3) fprintf(stderr, "  [BF16-M16-F1] M=%u i=%zu got=0x%04x ref=0x%04x\n", M, i, B1[i], B2[i]);
                    errs++;
                }
            }
        }
        printf("[%s] GEMM BF16 M16_N64_AB vs M64_N64_AB (M=1,7,8,16, sk=1,4,8, f=0,1, errs=%d)\n",
               errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 23: Small-M FP8 M16_N64_AB vs FP8 M64_N64_AB (M=1,8,16, N=2560 & 2576, sk=1,4, f=0,1) === */
    {
        void *k_m16[NG], *k_m64[NG];
        load_kern_4("k_cb_gemm_fp8_m16_n64_ab.bin", k_m16);
        load_kern_4("k_cb_gemm_fp8_m64_n64_ab.bin", k_m64);

        const uint32_t Nmax = 2576, K = 8192;
        uint8_t  *A   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)16 * K, KFD_ALLOC_VRAM_PUBLIC);
        uint8_t  *B   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)Nmax * K, KFD_ALLOC_VRAM_PUBLIC);
        float    *scA = (float *)kfd_mgpu_alloc_vram(0, 64, KFD_ALLOC_VRAM_PUBLIC);
        float    *scB = (float *)kfd_mgpu_alloc_vram(0, (size_t)Nmax * 4, KFD_ALLOC_VRAM_PUBLIC);
        float    *C1  = (float *)kfd_mgpu_alloc_vram(0, (size_t)8 * 16 * Nmax * 4, KFD_ALLOC_VRAM_PUBLIC);
        float    *C2  = (float *)kfd_mgpu_alloc_vram(0, (size_t)8 * 16 * Nmax * 4, KFD_ALLOC_VRAM_PUBLIC);
        uint16_t *B1  = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)16 * Nmax * 2, KFD_ALLOC_VRAM_PUBLIC);
        uint16_t *B2  = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)16 * Nmax * 2, KFD_ALLOC_VRAM_PUBLIC);
        for (size_t i = 0; i < (size_t)16 * K; i++) A[i] = (uint8_t)(((i * 29) & 0x37) | ((i & 3) == 0 ? 0x80 : 0));
        for (size_t i = 0; i < (size_t)Nmax * K; i++) B[i] = (uint8_t)(((i * 19 + (i >> 11)) & 0x37) | ((i & 5) == 0 ? 0x80 : 0));
        for (uint32_t m = 0; m < 16; m++) scA[m] = 0.02f + 0.001f * (float)m;
        for (uint32_t n = 0; n < Nmax; n++) scB[n] = 0.01f + 0.0003f * (float)(n & 63);
        __sync_synchronize();

        uint32_t ms[3] = {1, 8, 16}, ns[2] = {2560, 2576};
        int errs = 0;
        for (int ni = 0; ni < 2; ni++) {
            uint32_t N = ns[ni], nt = (N + 63) >> 6;
            for (int mi = 0; mi < 3; mi++) {
                uint32_t M = ms[mi];
                uint32_t sks[3] = {1, 4, 8};
                for (int si = 0; si < 3; si++) {
                    uint32_t sk = sks[si];
                    reset_ka();
                    uint8_t *ka1 = (uint8_t *)alloc_ka(0, 64);
                    *(uint64_t *)(ka1 + 0x00) = (uint64_t)C1; *(uint64_t *)(ka1 + 0x08) = (uint64_t)A; *(uint64_t *)(ka1 + 0x10) = (uint64_t)B;
                    *(uint32_t *)(ka1 + 0x18) = M; *(uint32_t *)(ka1 + 0x1C) = N; *(uint32_t *)(ka1 + 0x20) = K; *(uint32_t *)(ka1 + 0x24) = sk;
                    *(uint64_t *)(ka1 + 0x30) = (uint64_t)scB; *(uint64_t *)(ka1 + 0x38) = (uint64_t)scA;
                    kfd_mgpu_enqueue(0, k_m16[0], ka1, nt * sk * 32, 32, 34560);
                    uint8_t *ka2 = (uint8_t *)alloc_ka(0, 64);
                    memcpy(ka2, ka1, 64); *(uint64_t *)(ka2 + 0x00) = (uint64_t)C2;
                    kfd_mgpu_enqueue(0, k_m64[0], ka2, nt * sk * 32, 32, 55296);
                    if (kfd_mgpu_sync_all() < 0) return 1;
                    for (size_t i = 0; i < (size_t)sk * M * N; i++) {
                        if (C1[i] != C2[i]) { errs++; if (errs <= 3) fprintf(stderr, "  [FP8-M16] M=%u N=%u sk=%u i=%zu\n", M, N, sk, i); }
                    }
                }
                /* Also test flags=1 BF16 output */
                reset_ka();
                uint8_t *ka1 = (uint8_t *)alloc_ka(0, 64);
                *(uint64_t *)(ka1 + 0x00) = (uint64_t)B1; *(uint64_t *)(ka1 + 0x08) = (uint64_t)A; *(uint64_t *)(ka1 + 0x10) = (uint64_t)B;
                *(uint32_t *)(ka1 + 0x18) = M; *(uint32_t *)(ka1 + 0x1C) = N; *(uint32_t *)(ka1 + 0x20) = K;
                *(uint32_t *)(ka1 + 0x24) = 1; *(uint32_t *)(ka1 + 0x28) = 1;
                *(uint64_t *)(ka1 + 0x30) = (uint64_t)scB; *(uint64_t *)(ka1 + 0x38) = (uint64_t)scA;
                kfd_mgpu_enqueue(0, k_m16[0], ka1, nt * 32, 32, 34560);
                uint8_t *ka2 = (uint8_t *)alloc_ka(0, 64);
                memcpy(ka2, ka1, 64); *(uint64_t *)(ka2 + 0x00) = (uint64_t)B2;
                kfd_mgpu_enqueue(0, k_m64[0], ka2, nt * 32, 32, 55296);
                if (kfd_mgpu_sync_all() < 0) return 1;
                for (size_t i = 0; i < (size_t)M * N; i++) if (B1[i] != B2[i]) errs++;
            }
        }
        printf("[%s] GEMM FP8 M16_N64_AB vs M64_N64_AB (M=1,8,16, N=2560,2576, sk=1,4,8, f=0,1, bit_diffs=%d)\n",
               errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 24: Fused k_cb_reduce_splitk_bcast8k_bf16 + 1-Hop AR8K->F32 (M=8 sk=4 & M=32 sk=2) === */
    {
        void *k_redbc[NG], *k_ar1[NG];
        load_kern_4("k_cb_reduce_splitk_bcast8k_bf16.bin", k_redbc);
        load_kern_4("k_cb_lamp_ar1hop_8k_f32.bin", k_ar1);

        void *rs_in[NG], *p2p_a[NG], *parts[NG], *dst_f32[NG];
        for (int g = 0; g < NG; g++) {
            rs_in[g]   = kfd_mgpu_alloc_vram_p2p(g, 192ULL * 1024 * 1024);
            p2p_a[g]   = kfd_mgpu_alloc_vram(g, 4ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
            parts[g]   = kfd_mgpu_alloc_vram(g, 8ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
            dst_f32[g] = kfd_mgpu_alloc_vram(g, 4ULL * 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);
            uint16_t *r16 = (uint16_t *)rs_in[g];
            for (size_t i = 0; i < (64ULL * 1024 * 1024) / 2; i++) r16[i] = 0x8000u;
        }
        int errs = 0;
        uint32_t cfg_m[2] = {8, 32}, cfg_sk[2] = {4, 2};
        for (int ci = 0; ci < 2; ci++) {
            uint32_t M = cfg_m[ci], sk = cfg_sk[ci];
            for (int g = 0; g < NG; g++) {
                float *pf = (float *)parts[g];
                for (uint32_t s = 0; s < sk; s++)
                    for (uint32_t m = 0; m < M; m++)
                        for (uint32_t c = 0; c < 8192; c++)
                            pf[((size_t)s * M + m) * 8192 + c] = 0.25f * (float)(g + 1) + 0.01f * (float)(s + 1) + 0.0001f * (float)((m + c) & 63);
            }
            __sync_synchronize();
            reset_ka();
            for (int g = 0; g < NG; g++) {
                uint8_t *ka = (uint8_t *)alloc_ka(g, 112);
                for (int p = 0; p < NG; p++) *(uint64_t *)(ka + p * 8) = (uint64_t)rs_in[p];
                *(uint64_t *)(ka + 0x40) = (uint64_t)p2p_a[g];
                *(uint64_t *)(ka + 0x48) = (uint64_t)parts[g];
                *(uint32_t *)(ka + 0x50) = M;
                *(uint32_t *)(ka + 0x54) = sk;
                *(uint32_t *)(ka + 0x58) = (uint32_t)g;
                *(uint32_t *)(ka + 0x5C) = 0;
                kfd_mgpu_enqueue_norel(g, k_redbc[g], ka, M * 16 * 64, 64, 0);
            }
            for (int g = 0; g < NG; g++) {
                uint8_t *ka = (uint8_t *)alloc_ka(g, 48);
                *(uint64_t *)(ka + 0x00) = (uint64_t)rs_in[g];
                *(uint64_t *)(ka + 0x08) = (uint64_t)p2p_a[g];
                *(uint64_t *)(ka + 0x10) = (uint64_t)dst_f32[g];
                *(uint32_t *)(ka + 0x18) = (uint32_t)g;
                *(uint32_t *)(ka + 0x1C) = M;
                *(uint32_t *)(ka + 0x20) = 0;
                kfd_mgpu_enqueue(g, k_ar1[g], ka, M * 8 * 128, 128, 0);
            }
            if (kfd_mgpu_sync_all() < 0) return 1;
            for (int g = 0; g < NG; g++) {
                float *got = (float *)dst_f32[g];
                for (uint32_t m = 0; m < M; m++) {
                    for (uint32_t c = 0; c < 8192; c += 17) {
                        float ref = 0.0f;
                        for (int p = 0; p < NG; p++) {
                            float acc = 0.0f;
                            for (uint32_t s = 0; s < sk; s++)
                                acc += 0.25f * (float)(p + 1) + 0.01f * (float)(s + 1) + 0.0001f * (float)((m + c) & 63);
                            ref += bf16_to_f32(f32_to_bf16_rne(acc));
                        }
                        if (fabsf(got[(size_t)m * 8192 + c] - ref) > 1e-4f) errs++;
                    }
                }
            }
        }
        printf("[%s] Fused ReduceSplitK+Bcast8K+1HopAR TP4 (M=8 sk=4, M=32 sk=2, errs=%d)\n",
               errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 25: Non-256-Aligned k_cb_reduce_splitk (M=8, N=2576, sk=8) & FP8 M16 K=7168 sk=4 === */
    {
        void *k_red[NG], *k_m16[NG], *k_m64[NG];
        load_kern_4("k_cb_reduce_splitk.bin", k_red);
        load_kern_4("k_cb_gemm_fp8_m16_n64_ab.bin", k_m16);
        load_kern_4("k_cb_gemm_fp8_m64_n64_ab.bin", k_m64);

        const uint32_t tot = 8 * 2576, sk = 8;
        float *P = (float *)kfd_mgpu_alloc_vram(0, (size_t)sk * tot * 4, KFD_ALLOC_VRAM_PUBLIC);
        float *O = (float *)kfd_mgpu_alloc_vram(0, (size_t)(tot + 256) * 4, KFD_ALLOC_VRAM_PUBLIC);
        for (uint32_t s = 0; s < sk; s++)
            for (uint32_t i = 0; i < tot; i++) P[(size_t)s * tot + i] = 0.1f * (float)(s + 1) + 0.001f * (float)(i & 127);
        for (uint32_t i = tot; i < tot + 256; i++) O[i] = 1234.5f;
        __sync_synchronize();
        reset_ka();
        uint8_t *ka = (uint8_t *)alloc_ka(0, 32);
        *(uint64_t *)(ka + 0x00) = (uint64_t)O; *(uint64_t *)(ka + 0x08) = (uint64_t)P;
        *(uint32_t *)(ka + 0x10) = tot; *(uint32_t *)(ka + 0x14) = sk; *(uint32_t *)(ka + 0x18) = 0;
        kfd_mgpu_enqueue(0, k_red[0], ka, ((tot + 255) / 256) * 64, 64, 0);
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (uint32_t i = 0; i < tot; i++) {
            float ref = 0.0f;
            for (uint32_t s = 0; s < sk; s++) ref += 0.1f * (float)(s + 1) + 0.001f * (float)(i & 127);
            if (fabsf(O[i] - ref) > 1e-4f) errs++;
        }
        for (uint32_t i = tot; i < tot + 256; i++) if (O[i] != 1234.5f) errs++;

        /* Also verify FP8 M16_N64_AB at K=7168, N=2048, M=8, sk=4 vs M64_N64_AB */
        const uint32_t M = 8, N = 2048, K = 7168, sk4 = 4;
        uint8_t *A = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)M * K, KFD_ALLOC_VRAM_PUBLIC);
        uint8_t *B = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * K, KFD_ALLOC_VRAM_PUBLIC);
        float *sA = (float *)kfd_mgpu_alloc_vram(0, 64, KFD_ALLOC_VRAM_PUBLIC);
        float *sB = (float *)kfd_mgpu_alloc_vram(0, (size_t)N * 4, KFD_ALLOC_VRAM_PUBLIC);
        float *C1 = (float *)kfd_mgpu_alloc_vram(0, (size_t)sk4 * M * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        float *C2 = (float *)kfd_mgpu_alloc_vram(0, (size_t)sk4 * M * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        for (size_t i = 0; i < (size_t)M * K; i++) A[i] = (uint8_t)((i * 17) & 0x37);
        for (size_t i = 0; i < (size_t)N * K; i++) B[i] = (uint8_t)((i * 23) & 0x37);
        for (uint32_t i = 0; i < M; i++) sA[i] = 0.02f;
        for (uint32_t i = 0; i < N; i++) sB[i] = 0.01f;
        __sync_synchronize();
        reset_ka();
        uint8_t *k1 = (uint8_t *)alloc_ka(0, 64);
        *(uint64_t *)(k1 + 0x00) = (uint64_t)C1; *(uint64_t *)(k1 + 0x08) = (uint64_t)A; *(uint64_t *)(k1 + 0x10) = (uint64_t)B;
        *(uint32_t *)(k1 + 0x18) = M; *(uint32_t *)(k1 + 0x1C) = N; *(uint32_t *)(k1 + 0x20) = K; *(uint32_t *)(k1 + 0x24) = sk4;
        *(uint64_t *)(k1 + 0x30) = (uint64_t)sB; *(uint64_t *)(k1 + 0x38) = (uint64_t)sA;
        kfd_mgpu_enqueue(0, k_m16[0], k1, (N / 64) * sk4 * 32, 32, 34560);
        uint8_t *k2 = (uint8_t *)alloc_ka(0, 64);
        memcpy(k2, k1, 64); *(uint64_t *)(k2 + 0x00) = (uint64_t)C2;
        kfd_mgpu_enqueue(0, k_m64[0], k2, (N / 64) * sk4 * 32, 32, 55296);
        if (kfd_mgpu_sync_all() < 0) return 1;
        for (size_t i = 0; i < (size_t)sk4 * M * N; i++) if (C1[i] != C2[i]) errs++;
        printf("[%s] ReduceSplitK Non-256 (tot=20608, sk=8) + FP8 M16 K=7168 sk=4 (errs=%d)\n",
               errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 26: MoE DN M16 Persist (WAVES_PER_WG=2, STAGES=4, WS_PAD=0, N_TILE=64) vs M32 === */
    {
        void *k_dn16[NG], *k_dn32[NG];
        load_kern_4("k_cb_moe_dn_mxfp4_persist.bin", k_dn16);
        load_kern_4("k_cb_moe_dn_mxfp4_m32_persist.bin", k_dn32);

        const uint32_t N = 4096, K = 4096;
        float   *O1  = (float *)kfd_mgpu_alloc_vram(0, (size_t)16 * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        float   *O2  = (float *)kfd_mgpu_alloc_vram(0, (size_t)32 * N * 4, KFD_ALLOC_VRAM_PUBLIC);
        uint8_t *A   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)32 * (K / 2), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t *As  = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)32 * (K / 32), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t *W   = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * (K / 2), KFD_ALLOC_VRAM_PUBLIC);
        uint8_t *Ws  = (uint8_t *)kfd_mgpu_alloc_vram(0, (size_t)N * (K / 32), KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *el = (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);
        uint32_t *mt = (uint32_t *)kfd_mgpu_alloc_vram(0, 256, KFD_ALLOC_VRAM_PUBLIC);
        for (size_t i = 0; i < (size_t)32 * (K / 2); i++) A[i] = (uint8_t)(((i * 37) & 0x77) | 0x11);
        for (size_t i = 0; i < (size_t)32 * (K / 32); i++) As[i] = 127;
        for (size_t i = 0; i < (size_t)N * (K / 2); i++) W[i] = (uint8_t)(((i * 29) & 0x77) | 0x22);
        for (size_t i = 0; i < (size_t)N * (K / 32); i++) Ws[i] = (uint8_t)(124 + (i % 5));
        el[0] = 0u | (16u << 8);
        mt[0] = 1;
        __sync_synchronize();
        reset_ka();
        uint8_t *ka1 = (uint8_t *)alloc_ka(0, 128);
        *(uint64_t *)(ka1 + 0x00) = (uint64_t)O1; *(uint64_t *)(ka1 + 0x08) = (uint64_t)A; *(uint64_t *)(ka1 + 0x10) = (uint64_t)As;
        *(uint64_t *)(ka1 + 0x18) = (uint64_t)W;  *(uint64_t *)(ka1 + 0x20) = (uint64_t)Ws; *(uint64_t *)(ka1 + 0x28) = (uint64_t)el;
        *(uint32_t *)(ka1 + 0x30) = 16; *(uint32_t *)(ka1 + 0x34) = N; *(uint32_t *)(ka1 + 0x38) = K;
        *(uint32_t *)(ka1 + 0x3C) = 16 * (K / 2); *(uint32_t *)(ka1 + 0x40) = 16 * (K / 32);
        *(uint32_t *)(ka1 + 0x44) = N * (K / 2); *(uint32_t *)(ka1 + 0x48) = N * (K / 32);
        *(uint32_t *)(ka1 + 0x4C) = 0; *(uint64_t *)(ka1 + 0x50) = (uint64_t)mt;
        kfd_mgpu_enqueue(0, k_dn16[0], ka1, 1024 * 64, 64, 45056);

        uint8_t *ka2 = (uint8_t *)alloc_ka(0, 128);
        memcpy(ka2, ka1, 128);
        *(uint64_t *)(ka2 + 0x00) = (uint64_t)O2;
        *(uint32_t *)(ka2 + 0x30) = 32;
        *(uint32_t *)(ka2 + 0x3C) = 32 * (K / 2); *(uint32_t *)(ka2 + 0x40) = 32 * (K / 32);
        kfd_mgpu_enqueue(0, k_dn32[0], ka2, 1024 * 128, 128, 73728);
        if (kfd_mgpu_sync_all() < 0) return 1;
        int errs = 0;
        for (size_t i = 0; i < (size_t)16 * N; i++) if (fabsf(O1[i] - O2[i]) > 1e-4f) errs++;
        printf("[%s] MoE DN M16 Persist (W=2 S=4 PAD=0 N64) vs M32 (errs=%d)\n",
               errs ? "FAIL" : "PASS", errs);
        total_errs += errs;
    }

    /* === Test 27: Parallel-Burst GQA Split-KV Merge (n_splits=2,4,8,9,16,32,64 + empty splits) === */
    {
        void *k_mrg[NG];
        load_kern_4("k_cb_gqa_splitkv_merge_bf16.bin", k_mrg);

        const uint32_t th = 256, max_sp = 64;
        uint16_t *out_bf = (uint16_t *)kfd_mgpu_alloc_vram(0, (size_t)th * 64 * 2, KFD_ALLOC_VRAM_PUBLIC);
        float    *O_part = (float *)kfd_mgpu_alloc_vram(0, (size_t)max_sp * th * 64 * 4, KFD_ALLOC_VRAM_PUBLIC);
        float    *ml_part = (float *)kfd_mgpu_alloc_vram(0, (size_t)max_sp * th * 2 * 4, KFD_ALLOC_VRAM_PUBLIC);
        float    *gate = (float *)kfd_mgpu_alloc_vram(0, (size_t)th * 64 * 4, KFD_ALLOC_VRAM_PUBLIC);

        for (uint32_t h = 0; h < th; h++) {
            for (uint32_t d = 0; d < 64; d++)
                gate[(size_t)h * 64 + d] = 0.5f * sinf((float)(h * 17 + d) * 0.05f);
            for (uint32_t s = 0; s < max_sp; s++) {
                /* Mix empty splits (l == 0) with live splits */
                int empty = ((s % 5) == 3 && s > 0);
                ml_part[((size_t)s * th + h) * 2 + 0] = empty ? -1e30f : (-2.0f + 0.1f * (float)(s & 15) + 0.01f * (float)(h & 7));
                ml_part[((size_t)s * th + h) * 2 + 1] = empty ? 0.0f : (1.0f + 0.05f * (float)(s & 7));
                for (uint32_t d = 0; d < 64; d++)
                    O_part[((size_t)s * th + h) * 64 + d] = empty ? 999.0f : (0.1f * cosf((float)(s * 31 + h * 7 + d) * 0.03f));
            }
        }
        __sync_synchronize();

        uint32_t sps[7] = {2, 4, 8, 9, 16, 32, 64};
        int errs = 0;
        float max_err = 0.0f;
        for (int si = 0; si < 7; si++) {
            uint32_t ns = sps[si];
            reset_ka();
            uint8_t *ka = (uint8_t *)alloc_ka(0, 48);
            *(uint64_t *)(ka + 0x00) = (uint64_t)out_bf;
            *(uint64_t *)(ka + 0x08) = (uint64_t)O_part;
            *(uint64_t *)(ka + 0x10) = (uint64_t)ml_part;
            *(uint64_t *)(ka + 0x18) = (uint64_t)gate;
            *(uint32_t *)(ka + 0x20) = th;
            *(uint32_t *)(ka + 0x24) = ns;
            kfd_mgpu_enqueue(0, k_mrg[0], ka, th * 32, 32, 0);
            if (kfd_mgpu_sync_all() < 0) return 1;

            for (uint32_t h = 0; h < th; h += 13) {
                float mmax = -1e38f;
                for (uint32_t s = 0; s < ns; s++) {
                    float ms = ml_part[((size_t)s * th + h) * 2 + 0];
                    if (ms > mmax) mmax = ms;
                }
                float acc[64] = {0}, ltot = 0.0f;
                for (uint32_t s = 0; s < ns; s++) {
                    float ls = ml_part[((size_t)s * th + h) * 2 + 1];
                    if (ls == 0.0f) continue;
                    float ms = ml_part[((size_t)s * th + h) * 2 + 0];
                    float w = exp2f(ms - mmax);
                    ltot += w * ls;
                    for (uint32_t d = 0; d < 64; d++) acc[d] += w * O_part[((size_t)s * th + h) * 64 + d];
                }
                float ss = 0.0f;
                for (uint32_t d = 0; d < 64; d++) { acc[d] /= ltot; ss += acc[d] * acc[d]; }
                float inv_rms = 1.0f / sqrtf(ss / 64.0f + 1e-5f);
                for (uint32_t d = 0; d < 64; d++) {
                    float gval = gate[(size_t)h * 64 + d];
                    float sig = 1.0f / (1.0f + expf(-gval));
                    float ref = acc[d] * inv_rms * sig;
                    float got = bf16_to_f32(out_bf[(size_t)h * 64 + d]);
                    float e = fabsf(got - ref);
                    if (e > max_err) max_err = e;
                    if (e > 0.02f) errs++;
                }
            }
        }
        printf("[%s] Parallel-Burst GQA Merge TP4 (n_splits=2,4,8,9,16,32,64 + empty, max_err=%.5f, errs=%d)\n",
               errs ? "FAIL" : "PASS", max_err, errs);
        total_errs += errs;
    }

    return total_errs;
}

int main(void) {
    printf("=== Native 4x SPX TP4/EP4 Unit Verification Suite ===\n");
    if (kfd_mgpu_init(NG) < 0) { fprintf(stderr, "kfd_mgpu_init(4) failed\n"); return 1; }
    for (int g = 0; g < NG; g++) ka_buf[g] = kfd_mgpu_alloc_vram(g, 1024 * 1024, KFD_ALLOC_VRAM_PUBLIC);

    int errs = 0;
    errs += test_moe_bucket(1);
    errs += test_moe_bucket(0);
    errs += test_df_taps_pack();
    errs += test_df_swiglu_fp8();
    errs += test_df_gqa();
    errs += test_lamport_all();
    errs += test_fp8_gqa_fused();
    errs += test_moe_dn_m32_m16spec();
    errs += test_lamp_ar1hop();
    errs += test_wave7_kernels();

    kfd_mgpu_fini();
    printf("=== SUMMARY: %s (total_errs=%d) ===\n", errs ? "FAILED" : "ALL PASSED", errs);
    return errs ? 1 : 0;
}
