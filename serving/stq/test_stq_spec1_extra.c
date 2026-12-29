// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT

// ============================================================================
// serving/stq/test_stq_spec1_extra.c - Live Hardware Parity Runner for
// k_stq_spec1_n80_fast, k_stq_head_verify_n80, k_stq_build_head_2bit_n80,
// k_stq_spec1_n80_wmma_pf, k_stq_spec1_moe_gu, and k_stq_spec1_moe_dn
// on RDNA4 (gfx1201) and RDNA3.5 (gfx1151).
// ============================================================================

#define _POSIX_C_SOURCE 200809L

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern int64_t kfd_init(void);
extern void *kfd_alloc(uint64_t size, uint64_t flags);
extern int64_t kfd_dispatch(void *kernel_desc_va, void *kernarg_va,
                            uint32_t grid_x, uint32_t block_x, uint32_t lds_bytes);
extern void kfd_fini(void);

#ifdef STQ_ARCH_GFX1201
extern void kfd_hdp_flush(void);
static inline void stq_hdp_flush(void) { kfd_hdp_flush(); }
#else
static inline void stq_hdp_flush(void) {}
#endif

#define KFD_ALLOC_GTT_COHERENT 0xA6000002ULL
#define KFD_ALLOC_GTT_EXEC     0xE6000002ULL

typedef struct {
    uint32_t mult;
    uint32_t mask;
} Spec1Row;

static const Spec1Row SPEC1_W15_TABLE[57] = {
    {0x84D1CF89u, 0x8FE08947u}, {0x84C1CF49u, 0x8FE48A47u}, {0x84D1CFE9u, 0x8FE08A47u},
    {0x84D1CFC9u, 0x8FF08B67u}, {0x84C1CF49u, 0x8FE08B47u}, {0x84C1CF99u, 0x8FA08B66u},
    {0x862C1D37u, 0x8FF28C50u}, {0x84641FB7u, 0x8FA08C40u}, {0x846C1FA7u, 0x8FE08C80u},
    {0x844C1FD7u, 0x8FFE8C98u}, {0x846C1FA7u, 0x8FFE8D10u}, {0x845C1F77u, 0x8FFA8E10u},
    {0x843C1FA7u, 0x8FFE8E40u}, {0x843C1FA7u, 0x8FFE8E40u}, {0x842C1FC7u, 0x8FFF8F00u},
    {0x843C1FB7u, 0x8FFE8F10u}, {0x84181FB5u, 0x8FE08F80u}, {0x84081F75u, 0x8FFA8F72u},
    {0x84081F75u, 0x8FD68FD0u}, {0x84241F27u, 0x8FFC8FC0u}, {0x84081F73u, 0x8FE08F80u},
    {0x84081F75u, 0x8FBE8FF0u}, {0x3FED4CEFu, 0x8FE08FE0u}, {0x3FED4CEFu, 0x8FC18FF2u},
    {0x3FED4CEFu, 0x8FF08FF0u}, {0x3FED4CEFu, 0x8FE28FF0u}, {0x3FED4CEFu, 0x8FE08FE0u},
    {0x80081B7Bu, 0x8FF08FC8u}, {0x80081B7Bu, 0x8FF48FC0u}, {0x400036CBu, 0x8F448FFFu},
    {0x400036CBu, 0x8FE48FFFu}, {0x400036CBu, 0x8F448FF9u}, {0x8000387Bu, 0x8FE08FF7u},
    {0x8000387Bu, 0x8FC08FEEu}, {0x80003779u, 0x8FE88FFEu}, {0x80003779u, 0x8FC88FFCu},
    {0x80003779u, 0x8FCA8FFCu}, {0x80003779u, 0x8FCC8FFEu}, {0x80003879u, 0x8FFC8FEFu},
    {0x50003851u, 0x8FF98FFFu}, {0xD0003751u, 0x8FF98FFFu}, {0x50003851u, 0x8FF98FF6u},
    {0xD0003931u, 0x8FF98FFFu}, {0xD0003931u, 0x8FF98FFAu}, {0xD0003931u, 0x8FF48FFAu},
    {0x300031B1u, 0x8FFB8FFCu}, {0x300031B1u, 0x8FFA8FFEu}, {0x300031B1u, 0x8FFB8FFCu},
    {0xC00031F1u, 0x8FFE8FFAu}, {0x400031F1u, 0x8FFE8FFEu}, {0x400031F1u, 0x8FFE8FFEu},
    {0x40003931u, 0x8FFC8FFCu}, {0x40003931u, 0x8FFC8FFCu}, {0x40003931u, 0x8FF88FFEu},
    {0x40003931u, 0x8FF88FFCu}, {0x80003811u, 0x8FFC8FFCu}, {0x80003811u, 0x8FFC8FFCu},
};

static void die(const char *msg) {
    fprintf(stderr, "FATAL: %s\n", msg);
    exit(1);
}

static void *alloc_gtt(size_t sz) {
    size_t asz = (sz + 4095u) & ~4095u;
    if (asz == 0) asz = 4096u;
    void *p = kfd_alloc(asz, KFD_ALLOC_GTT_COHERENT);
    if (!p) die("kfd_alloc GTT failed");
    memset(p, 0, asz);
    return p;
}

static void *load_kernel(const char *kdir, const char *name) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s.bin", kdir, name);
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "open %s failed\n", path);
        exit(1);
    }
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    size_t asz = ((size_t)sz + 4095u) & ~4095u;
    void *buf = kfd_alloc(asz, KFD_ALLOC_GTT_EXEC);
    if (!buf) die("kfd_alloc exec failed");
    memset(buf, 0, asz);
    if ((long)fread(buf, 1, (size_t)sz, f) != sz) die("fread kernel failed");
    fclose(f);
    return buf;
}

static void read_bin(const char *dir, const char *name, void *dst, size_t nbytes) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "open %s failed\n", path);
        exit(1);
    }
    if (fread(dst, 1, nbytes, f) != nbytes) {
        fprintf(stderr, "short read %s\n", path);
        exit(1);
    }
    fclose(f);
}

static void write_bin(const char *dir, const char *name, const void *src, size_t nbytes) {
    char path[512];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    FILE *f = fopen(path, "wb");
    if (!f) die("open write failed");
    if (fwrite(src, 1, nbytes, f) != nbytes) die("fwrite failed");
    fclose(f);
}

static void run_k(void *k, void *ka, uint32_t gx, uint32_t bx, uint32_t lds, const char *tag) {
    int64_t rc = kfd_dispatch(k, ka, gx, bx, lds);
    if (rc != 0) {
        fprintf(stderr, "dispatch %s failed rc=%ld\n", tag, (long)rc);
        exit(1);
    }
    stq_hdp_flush();
}

int main(int argc, char **argv) {
    const char *kdir = NULL;
    const char *odir = NULL;
    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--kdir") == 0 && i + 1 < argc) kdir = argv[++i];
        else if (strcmp(argv[i], "--oracle-dir") == 0 && i + 1 < argc) odir = argv[++i];
    }
    if (!kdir || !odir) die("usage: test_stq_spec1_extra --kdir DIR --oracle-dir DIR");
    int64_t init_rc = kfd_init();
    if (init_rc != 0) {
        fprintf(stderr, "FATAL: kfd_init failed rc=%ld\n", (long)init_rc);
        exit(1);
    }

    void *k_n80_fast   = load_kernel(kdir, "k_stq_spec1_n80_fast");
    void *k_split_red  = load_kernel(kdir, "k_stq_split_reduce");
    void *k_vfy_n80    = load_kernel(kdir, "k_stq_head_verify_n80");
    void *k_bld_n80    = load_kernel(kdir, "k_stq_build_head_2bit_n80");
    void *k_scr_2bit   = load_kernel(kdir, "k_stq_head_screen_2bit");
    void *k_pick_toph  = load_kernel(kdir, "k_stq_head_pick_toph");
    void *k_n80_wmma   = load_kernel(kdir, "k_stq_spec1_n80_wmma_pf");
    void *k_spec1_gu   = load_kernel(kdir, "k_stq_spec1_moe_gu");
    void *k_spec1_dn   = load_kernel(kdir, "k_stq_spec1_moe_dn");

    uint8_t *ka = (uint8_t *)alloc_gtt(4096);
    Spec1Row *s1_tbl = (Spec1Row *)alloc_gtt(sizeof(SPEC1_W15_TABLE));
    memcpy(s1_tbl, SPEC1_W15_TABLE, sizeof(SPEC1_W15_TABLE));

    // ------------------------------------------------------------------------
    // 1. k_stq_spec1_n80_fast: B=1 (pack, sk=1 & sk=2) and B=4 (pair_major, sk=1)
    //    K=1024, N=256 (plus grouped G=2 K=256 N=128)
    // ------------------------------------------------------------------------
    {
        const uint32_t K = 1024, N = 256, B = 4;
        size_t tr_bytes = (size_t)(K / 16) * (N / 16) * 80u * 2u;
        void *x     = alloc_gtt((size_t)B * K * 4u);
        void *suh   = alloc_gtt((size_t)K * 2u);
        void *svh   = alloc_gtt((size_t)N * 2u);
        void *tr_pk = alloc_gtt(tr_bytes);
        void *tr_pm = alloc_gtt(tr_bytes);
        void *y_b1  = alloc_gtt((size_t)N * 4u);
        void *y_sk2 = alloc_gtt((size_t)2u * N * 4u);
        void *y_red = alloc_gtt((size_t)N * 4u);
        void *y_b4  = alloc_gtt((size_t)B * N * 4u);

        read_bin(odir, "n80_x.bin",     x,     (size_t)B * K * 4u);
        read_bin(odir, "n80_suh.bin",   suh,   (size_t)K * 2u);
        read_bin(odir, "n80_svh.bin",   svh,   (size_t)N * 2u);
        read_bin(odir, "n80_tr_pk.bin", tr_pk, tr_bytes);
        read_bin(odir, "n80_tr_pm.bin", tr_pm, tr_bytes);

        uint32_t mult = SPEC1_W15_TABLE[(80 - 16) / 2].mult;
        uint32_t mask = SPEC1_W15_TABLE[(80 - 16) / 2].mask;

        // 1a. B=1 pack sk=1
        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)y_b1;
        *(uint64_t *)(ka + 0x08) = (uint64_t)tr_pk;
        *(uint64_t *)(ka + 0x10) = (uint64_t)x;
        *(uint64_t *)(ka + 0x18) = (uint64_t)suh;
        *(uint64_t *)(ka + 0x20) = (uint64_t)svh;
        *(uint32_t *)(ka + 0x28) = N;
        *(uint32_t *)(ka + 0x2C) = K;
        *(uint32_t *)(ka + 0x30) = N * 4u;
        *(uint32_t *)(ka + 0x34) = 1u;
        *(uint32_t *)(ka + 0x38) = 80u;
        *(uint32_t *)(ka + 0x3C) = mult;
        *(uint32_t *)(ka + 0x40) = mask;
        *(uint32_t *)(ka + 0x44) = 0x7FFFu;
        *(uint32_t *)(ka + 0x48) = 0u; // pack
        *(uint32_t *)(ka + 0x4C) = 1u; // split_k
        *(uint32_t *)(ka + 0x54) = 1u; // n_groups
        run_k(k_n80_fast, ka, (N / 128u) * 256u, 256u, 4096u, "n80_b1_pk");
        write_bin(odir, "n80_y_b1.bin", y_b1, (size_t)N * 4u);

        // 1b. B=1 pack sk=2 + split_reduce
        *(uint64_t *)(ka + 0x00) = (uint64_t)y_sk2;
        *(uint32_t *)(ka + 0x4C) = 2u;
        *(uint32_t *)(ka + 0x50) = N * 4u;
        run_k(k_n80_fast, ka, 2u * (N / 128u) * 256u, 256u, 4096u, "n80_b1_sk2");
        memset(ka, 0, 64);
        *(uint64_t *)(ka + 0x00) = (uint64_t)y_red;
        *(uint64_t *)(ka + 0x08) = (uint64_t)y_sk2;
        *(uint32_t *)(ka + 0x10) = N;
        *(uint32_t *)(ka + 0x14) = 2u;
        *(uint32_t *)(ka + 0x18) = N * 4u;
        run_k(k_split_red, ka, ((N + 255u) / 256u) * 256u, 256u, 0u, "n80_sk2_red");
        write_bin(odir, "n80_y_sk2.bin", y_red, (size_t)N * 4u);

        // 1c. B=4 pair_major sk=1
        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)y_b4;
        *(uint64_t *)(ka + 0x08) = (uint64_t)tr_pm;
        *(uint64_t *)(ka + 0x10) = (uint64_t)x;
        *(uint64_t *)(ka + 0x18) = (uint64_t)suh;
        *(uint64_t *)(ka + 0x20) = (uint64_t)svh;
        *(uint32_t *)(ka + 0x28) = N;
        *(uint32_t *)(ka + 0x2C) = K;
        *(uint32_t *)(ka + 0x30) = N * 4u;
        *(uint32_t *)(ka + 0x34) = B;
        *(uint32_t *)(ka + 0x38) = 80u;
        *(uint32_t *)(ka + 0x3C) = mult;
        *(uint32_t *)(ka + 0x40) = mask;
        *(uint32_t *)(ka + 0x44) = 0x7FFFu;
        *(uint32_t *)(ka + 0x48) = 1u; // pair_major
        *(uint32_t *)(ka + 0x4C) = 1u;
        *(uint32_t *)(ka + 0x54) = 1u;
        run_k(k_n80_fast, ka, (N / 128u) * 256u, 256u, 4096u, "n80_b4_pm");
        write_bin(odir, "n80_y_b4.bin", y_b4, (size_t)B * N * 4u);

        // --------------------------------------------------------------------
        // 2. k_stq_build_head_2bit_n80 + screen + pick_toph + k_stq_head_verify_n80
        //    Test on N=256 (2 chunks), K=1024, B=2, H=2 (verify both chunks)
        // --------------------------------------------------------------------
        uint32_t n_chunks = N / 128u;
        uint32_t k_groups = K / 128u;
        void *w2bit = alloc_gtt((size_t)n_chunks * k_groups * 4352u);
        void *scores = alloc_gtt((size_t)2u * n_chunks * 4u);
        void *hot    = alloc_gtt((size_t)2u * n_chunks * 4u);
        void *vfy_v  = alloc_gtt((size_t)2u * n_chunks * 4u);
        void *vfy_i  = alloc_gtt((size_t)2u * n_chunks * 4u);

        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)w2bit;
        *(uint64_t *)(ka + 0x08) = (uint64_t)tr_pk;
        *(uint64_t *)(ka + 0x10) = (uint64_t)suh;
        *(uint64_t *)(ka + 0x18) = (uint64_t)svh;
        *(uint32_t *)(ka + 0x20) = N;
        *(uint32_t *)(ka + 0x24) = K;
        *(uint32_t *)(ka + 0x28) = mult;
        *(uint32_t *)(ka + 0x2C) = mask;
        *(uint32_t *)(ka + 0x30) = 0x7FFFu;
        *(uint32_t *)(ka + 0x34) = 0u;
        run_k(k_bld_n80, ka, n_chunks * k_groups * 256u, 256u, 32768u, "build_2bit_n80");

        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)scores;
        *(uint64_t *)(ka + 0x08) = (uint64_t)w2bit;
        *(uint64_t *)(ka + 0x10) = (uint64_t)x;
        *(uint32_t *)(ka + 0x18) = K;
        *(uint32_t *)(ka + 0x1C) = n_chunks;
        *(uint32_t *)(ka + 0x20) = 2u;
        run_k(k_scr_2bit, ka, n_chunks * 256u, 256u, 2048u, "screen_2bit");

        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)hot;
        *(uint64_t *)(ka + 0x08) = 0ULL;
        *(uint64_t *)(ka + 0x10) = (uint64_t)scores;
        *(uint64_t *)(ka + 0x18) = 0ULL;
        *(uint32_t *)(ka + 0x20) = n_chunks;
        *(uint32_t *)(ka + 0x24) = n_chunks; // H = 2
        *(uint32_t *)(ka + 0x28) = 2u;
        *(uint32_t *)(ka + 0x2C) = 0u; // mode 0: top-H chunks
        run_k(k_pick_toph, ka, 2u * 32u, 32u, 8192u, "pick_toph");

        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)vfy_v;
        *(uint64_t *)(ka + 0x08) = (uint64_t)vfy_i;
        *(uint64_t *)(ka + 0x10) = (uint64_t)hot;
        *(uint64_t *)(ka + 0x18) = (uint64_t)tr_pk;
        *(uint64_t *)(ka + 0x20) = (uint64_t)x;
        *(uint64_t *)(ka + 0x28) = (uint64_t)suh;
        *(uint64_t *)(ka + 0x30) = (uint64_t)svh;
        *(uint32_t *)(ka + 0x38) = N;
        *(uint32_t *)(ka + 0x3C) = K;
        *(uint32_t *)(ka + 0x40) = n_chunks;
        *(uint32_t *)(ka + 0x44) = 2u;
        *(uint32_t *)(ka + 0x48) = mult;
        *(uint32_t *)(ka + 0x4C) = mask;
        *(uint32_t *)(ka + 0x50) = 0x7FFFu;
        *(uint32_t *)(ka + 0x54) = 0u;
        run_k(k_vfy_n80, ka, 2u * n_chunks * 256u, 256u, 4096u, "head_verify_n80");
        write_bin(odir, "n80_vfy_val.bin", vfy_v, (size_t)2u * n_chunks * 4u);
        write_bin(odir, "n80_vfy_idx.bin", vfy_i, (size_t)2u * n_chunks * 4u);
    }

    // ------------------------------------------------------------------------
    // 3. k_stq_spec1_n80_wmma_pf: B=37 (partial tile), K=512, N=256, pack
    // ------------------------------------------------------------------------
    {
        const uint32_t B = 37, K = 512, N = 256;
        size_t tr_bytes = (size_t)(K / 16) * (N / 16) * 80u * 2u;
        void *x_h = alloc_gtt((size_t)B * K * 2u);
        void *svh = alloc_gtt((size_t)N * 2u);
        void *tr  = alloc_gtt(tr_bytes);
        void *y   = alloc_gtt((size_t)B * N * 4u);

        read_bin(odir, "wmma_xh.bin",  x_h, (size_t)B * K * 2u);
        read_bin(odir, "wmma_svh.bin", svh, (size_t)N * 2u);
        read_bin(odir, "wmma_tr.bin",  tr,  tr_bytes);

        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)y;
        *(uint64_t *)(ka + 0x08) = (uint64_t)tr;
        *(uint64_t *)(ka + 0x10) = (uint64_t)x_h;
        *(uint64_t *)(ka + 0x18) = (uint64_t)svh;
        *(uint32_t *)(ka + 0x20) = N;
        *(uint32_t *)(ka + 0x24) = K;
        *(uint32_t *)(ka + 0x28) = B;
        *(uint32_t *)(ka + 0x2C) = N * 4u;
        *(uint32_t *)(ka + 0x34) = 1u;
        *(uint32_t *)(ka + 0x38) = 1u;
        *(uint32_t *)(ka + 0x4C) = 0u; // pack
        uint32_t n_bt = (B + 63u) / 64u;
        run_k(k_n80_wmma, ka, n_bt * (N / 128u) * 256u, 256u, 8192u, "n80_wmma_pf");
        write_bin(odir, "wmma_y.bin", y, (size_t)B * N * 4u);
    }

    // ------------------------------------------------------------------------
    // 4. k_stq_spec1_moe_gu + k_stq_spec1_moe_dn:
    //    B=2, topk=2, U=2, K=256, N=128, mixed rates:
    //    u=0: n=64 (W<=32 path, MTP-1 rate!), u=1: n=80 (W>32 path, 4bpw rate!)
    //    pack tile order, spec1-w15, unclamped SwiGLU
    // ------------------------------------------------------------------------
    {
        const uint32_t B = 2, topk = 2, U = 2, K = 256, N = 128;
        const uint32_t g_ns[2] = {64u, 80u};
        const uint32_t u_ns[2] = {48u, 96u};
        const uint32_t d_ns[2] = {64u, 80u};

        void *x   = alloc_gtt((size_t)B * K * 4u);
        void *tw  = alloc_gtt((size_t)B * topk * 4u);
        void *gu_out = alloc_gtt((size_t)B * topk * N * 4u);
        void *dn_out = alloc_gtt((size_t)B * K * 4u);

        read_bin(odir, "s1moe_x.bin",  x,  (size_t)B * K * 4u);
        read_bin(odir, "s1moe_tw.bin", tw, (size_t)B * topk * 4u);

        uint64_t *g_ptrs = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *u_ptrs = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *d_ptrs = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *g_suh  = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *g_svh  = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *u_suh  = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *u_svh  = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *d_suh  = (uint64_t *)alloc_gtt(64 * 8);
        uint64_t *d_svh  = (uint64_t *)alloc_gtt(64 * 8);
        uint32_t *g_n    = (uint32_t *)alloc_gtt(64 * 4);
        uint32_t *u_n    = (uint32_t *)alloc_gtt(64 * 4);
        uint32_t *d_n    = (uint32_t *)alloc_gtt(64 * 4);
        uint32_t *umask  = (uint32_t *)alloc_gtt(64 * 4);
        uint32_t *uslots = (uint32_t *)alloc_gtt(64 * 4);

        for (uint32_t u = 0; u < U; u++) {
            char fn[64];
            size_t gb = (size_t)(K / 16) * (N / 16) * g_ns[u] * 2u;
            size_t ub = (size_t)(K / 16) * (N / 16) * u_ns[u] * 2u;
            size_t db = (size_t)(N / 16) * (K / 16) * d_ns[u] * 2u;
            void *gp = alloc_gtt(gb), *up = alloc_gtt(ub), *dp = alloc_gtt(db);
            void *gs = alloc_gtt(K * 2), *gv = alloc_gtt(N * 2);
            void *us = alloc_gtt(K * 2), *uv = alloc_gtt(N * 2);
            void *ds = alloc_gtt(N * 2), *dv = alloc_gtt(K * 2);

            snprintf(fn, sizeof(fn), "s1moe_g%u_tr.bin", u);  read_bin(odir, fn, gp, gb);
            snprintf(fn, sizeof(fn), "s1moe_u%u_tr.bin", u);  read_bin(odir, fn, up, ub);
            snprintf(fn, sizeof(fn), "s1moe_d%u_tr.bin", u);  read_bin(odir, fn, dp, db);
            snprintf(fn, sizeof(fn), "s1moe_g%u_suh.bin", u); read_bin(odir, fn, gs, K * 2);
            snprintf(fn, sizeof(fn), "s1moe_g%u_svh.bin", u); read_bin(odir, fn, gv, N * 2);
            snprintf(fn, sizeof(fn), "s1moe_u%u_suh.bin", u); read_bin(odir, fn, us, K * 2);
            snprintf(fn, sizeof(fn), "s1moe_u%u_svh.bin", u); read_bin(odir, fn, uv, N * 2);
            snprintf(fn, sizeof(fn), "s1moe_d%u_suh.bin", u); read_bin(odir, fn, ds, N * 2);
            snprintf(fn, sizeof(fn), "s1moe_d%u_svh.bin", u); read_bin(odir, fn, dv, K * 2);

            g_ptrs[u] = (uint64_t)gp; u_ptrs[u] = (uint64_t)up; d_ptrs[u] = (uint64_t)dp;
            g_suh[u]  = (uint64_t)gs; g_svh[u]  = (uint64_t)gv;
            u_suh[u]  = (uint64_t)us; u_svh[u]  = (uint64_t)uv;
            d_suh[u]  = (uint64_t)ds; d_svh[u]  = (uint64_t)dv;
            g_n[u] = g_ns[u]; u_n[u] = u_ns[u]; d_n[u] = d_ns[u];
            umask[u] = 0x3u;
            uslots[u] = (u & 0xFu) | ((u & 0xFu) << 4);
        }

        // Dispatch k_stq_spec1_moe_gu
        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)gu_out;
        *(uint64_t *)(ka + 0x08) = (uint64_t)x;
        *(uint64_t *)(ka + 0x10) = (uint64_t)g_ptrs;
        *(uint64_t *)(ka + 0x18) = (uint64_t)u_ptrs;
        *(uint64_t *)(ka + 0x20) = (uint64_t)g_suh;
        *(uint64_t *)(ka + 0x28) = (uint64_t)g_svh;
        *(uint64_t *)(ka + 0x30) = (uint64_t)u_suh;
        *(uint64_t *)(ka + 0x38) = (uint64_t)u_svh;
        *(uint64_t *)(ka + 0x40) = (uint64_t)g_n;
        *(uint64_t *)(ka + 0x48) = (uint64_t)u_n;
        *(uint64_t *)(ka + 0x50) = (uint64_t)umask;
        *(uint64_t *)(ka + 0x58) = (uint64_t)uslots;
        *(uint64_t *)(ka + 0x60) = (uint64_t)s1_tbl;
        *(uint32_t *)(ka + 0x68) = K;
        *(uint32_t *)(ka + 0x6C) = N;
        *(uint32_t *)(ka + 0x70) = topk;
        *(uint32_t *)(ka + 0x74) = 0u; // pack + w15
        *(uint32_t *)(ka + 0x78) = 0u; // unclamped
        run_k(k_spec1_gu, ka, U * (N / 128u) * 256u, 256u, 4096u, "spec1_moe_gu");
        write_bin(odir, "s1moe_gu_out.bin", gu_out, (size_t)B * topk * N * 4u);

        // Dispatch k_stq_spec1_moe_dn
        memset(ka, 0, 128);
        *(uint64_t *)(ka + 0x00) = (uint64_t)dn_out;
        *(uint64_t *)(ka + 0x08) = (uint64_t)gu_out;
        *(uint64_t *)(ka + 0x10) = (uint64_t)tw;
        *(uint64_t *)(ka + 0x18) = (uint64_t)d_ptrs;
        *(uint64_t *)(ka + 0x20) = (uint64_t)d_suh;
        *(uint64_t *)(ka + 0x28) = (uint64_t)d_svh;
        *(uint64_t *)(ka + 0x30) = (uint64_t)d_n;
        *(uint64_t *)(ka + 0x38) = (uint64_t)umask;
        *(uint64_t *)(ka + 0x40) = (uint64_t)uslots;
        *(uint64_t *)(ka + 0x48) = (uint64_t)s1_tbl;
        *(uint32_t *)(ka + 0x50) = N; // K_in = intermediate
        *(uint32_t *)(ka + 0x54) = K; // N_out = hidden
        *(uint32_t *)(ka + 0x58) = B;
        *(uint32_t *)(ka + 0x5C) = topk;
        *(uint32_t *)(ka + 0x60) = 1u; // split_u
        *(uint32_t *)(ka + 0x64) = 0u; // pack + w15
        *(uint32_t *)(ka + 0x68) = U;
        run_k(k_spec1_dn, ka, (K / 128u) * 256u, 256u, 4096u, "spec1_moe_dn");
        write_bin(odir, "s1moe_dn_out.bin", dn_out, (size_t)B * K * 4u);
    }

    kfd_fini();
    return 0;
}
