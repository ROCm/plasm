/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * Exercise the engine loader on a private two-file directory with the fake runtime. */
#include "dsv41_engine.c"
#include <assert.h>

static const char *dirs[2];

static void put(const char *path, const uint8_t *p, size_t n) {
    FILE *f = fopen(path, "wb");
    assert(f && fwrite(p, 1, n, f) == n && !fclose(f));
}

static void check(const char *value, const uint8_t *expected, size_t n, const char *failure) {
    static Dsv41Engine e;
    memset(&e, 0, sizeof e);
    e.code_copies = 1;   /* set by dsv41_engine_init, which this test skips */
    e.n_rank = e.n_gpu = EN_RANKS;
    assert(!dsv41_engine_use_select_pack(value));
    const char *why = "";
    int rc = load_kernels(&e, dirs, &why);
    if (failure) assert(rc == -2 && !strcmp(why, failure));
    else assert(!rc && e.kern[K_SELECT].lds == 8232 && e.kern[K_SELECT].karg == 16);
    for (int r = 0; r < EN_RANKS; ++r) {
        void *p = e.kern[K_SELECT].code[r];
        if (failure) assert(!p);
        else assert(p && !memcmp(p, expected, n));
        free(p);
    }
}

static void check1(int on, const uint8_t *expected, size_t n, const char *failure) {
    static Dsv41Engine e;
    memset(&e, 0, sizeof e);
    e.n_rank = e.n_gpu = EN_RANKS;
    e.code_copies = 1;
    assert(!dsv41_engine_use_select_pack("0"));
    dsv41_kernels_use_select1(on);
    const char *why = "";
    int rc = load_kernels(&e, dirs, &why);
    if (failure) assert(rc == -2 && !strcmp(why, failure));
    else assert(!rc && (!on || (e.kern[K_SELECT1].lds == PL_SEL1_LDS && e.kern[K_SELECT1].karg == sizeof(Dsv41Select1Args))));
    for (int r = 0; r < EN_RANKS; ++r) {
        void *p = e.kern[K_SELECT1].code[r];
        assert(on && !failure ? p && !memcmp(p, expected, n) : !p);
        free(p); free(e.kern[K_SELECT].code[r]);
    }
    dsv41_kernels_use_select1(0);
}

/* the draft loop is loaded only with its switch, and only the reviewed image of its mode */
static void check_loop(int mode, int image_ok, const char *failure) {
    static Dsv41Engine e;
    memset(&e, 0, sizeof e);
    e.n_rank = e.n_gpu = EN_RANKS;
    e.code_copies = 1;
    assert(!dsv41_engine_use_select_pack("0") && !dsv41_kernels_use_draft_loop(mode));
    const char *why = "";
    const int rc = load_kernels(&e, dirs, &why);
    assert(failure ? rc == -2 && !strcmp(why, failure) : !rc);
    assert(!e.kern[K_DRAFT_LOOP].code[0] == !image_ok);
    if (image_ok) {
        assert(e.kern[K_DRAFT_LOOP].lds == PL_DLOOP_LDS && e.kern[K_DRAFT_LOOP].karg == 104);
        e.overlap = 1; assert(step_guard(&e, &why) && strstr(why, "overlap"));
        e.overlap = 0; assert(!step_guard(&e, &why));
        e.n_gpu = 1; assert(step_guard(&e, &why) && strstr(why, "four GPUs"));
    }
    for (int r = 0; r < EN_RANKS; ++r) { free(e.kern[K_DRAFT_LOOP].code[r]); free(e.kern[K_SELECT].code[r]); }
    dsv41_kernels_use_draft_loop(0);
}

/* 96-row images: loaded only with their switch, and only the reviewed ones */
static void check96(int first, int count, const char *failure) {
    static Dsv41Engine e;
    memset(&e, 0, sizeof e);
    e.n_rank = e.n_gpu = EN_RANKS;
    e.code_copies = 1;
    assert(!dsv41_engine_use_select_pack("0"));
    const char *why = "";
    const int rc = load_kernels(&e, dirs, &why);
    if (failure ? rc != -2 || strcmp(why, failure) : rc) { fprintf(stderr, "check96: rc %d why %s want %s\n", rc, why, failure ? failure : "ok"); abort(); }
    for (int k = first; k < first + count; ++k) {
        if (!failure) assert(e.kern[k].code[0]);
        for (int r = 0; r < EN_RANKS; ++r) free(e.kern[k].code[r]);
    }
    for (int r = 0; r < EN_RANKS; ++r) free(e.kern[K_SELECT].code[r]);
}
static void image96(const char *dir, const char *from, const char *name, int first, int count, const char *wrong, const char *missing) {
    char src[400], dst[400];
    size_t n;
    snprintf(src, sizeof src, "../../build/%s/%s", from, name);
    snprintf(dst, sizeof dst, "%s/%s", dir, name);
    uint8_t *v = slurp(src, &n);
    assert(v && n > 256);
    v[n / 2] ^= 1; put(dst, v, n); check96(first, count, wrong); v[n / 2] ^= 1;
    put(dst, v, n - 4); check96(first, count, wrong);
    assert(!unlink(dst)); check96(first, count, missing);
    put(dst, v, n); check96(first, count, NULL);
    free(v);
}

int main(void) {
    size_t na, nb;
    uint8_t *a = slurp("../../build/index/k_dsv41_select.bin", &na);
    uint8_t *b = slurp("../../build/index/k_dsv41_select_pack.bin", &nb);
    assert(a && b && nb > 256 && (na != nb || memcmp(a, b, na)));
    assert(!kfd_mgpu_init(EN_RANKS));
    char dir[] = "select-pack-XXXXXX", base[80], pack[80];
    dirs[0] = mkdtemp(dir);
    assert(dirs[0]);
    snprintf(base, sizeof base, "%s/k_dsv41_select.bin", dir);
    snprintf(pack, sizeof pack, "%s/k_dsv41_select_pack.bin", dir);
    put(base, a, na);
    check(NULL, a, na, NULL);
    check("1", NULL, 0, "missing k_dsv41_select_pack.bin");
    put(pack, a, na);
    check("1", NULL, 0, "wrong select_pack image");
    put(pack, b, nb - 4);
    check("1", NULL, 0, "wrong select_pack image");
    b[256] ^= 1;
    put(pack, b, nb);
    check("1", NULL, 0, "wrong select_pack image");
    check("", a, na, NULL);
    b[256] ^= 1;
    put(pack, b, nb);
    check("1", b, nb, NULL);
    check("0", a, na, NULL);
    assert(!unlink(base));
    check("1", b, nb, NULL);
    assert(dsv41_engine_use_select_pack("2") && dsv41_engine_use_select_pack("1x"));
    /* the single-launch selector is loaded only with its switch, and only the reviewed image */
    size_t n1;
    uint8_t *c = slurp("../../build/index/k_dsv41_select1.bin", &n1);
    char one[80];
    snprintf(one, sizeof one, "%s/k_dsv41_select1.bin", dir);
    assert(c && n1 > 256);
    put(base, a, na);
    put(one, c, n1);
    check1(0, c, n1, NULL);
    check1(1, c, n1, NULL);
    c[n1 / 2] ^= 1;
    put(one, c, n1);
    check1(1, c, n1, "wrong select1 image");
    c[n1 / 2] ^= 1;
    put(one, c, n1 - 4);
    check1(1, c, n1, "wrong select1 image");
    assert(!unlink(one));
    check1(1, c, n1, "missing k_dsv41_select1.bin");
    check1(0, c, n1, NULL);
    free(c);
    for (int mode = 1; mode <= 2; ++mode) {
        size_t nl;
        char src[80];
        snprintf(src, sizeof src, "../../build/head/k_dsv41_draft_loop%s.bin", mode == 2 ? "_direct" : "");
        snprintf(one, sizeof one, "%s/k_dsv41_draft_loop%s.bin", dir, mode == 2 ? "_direct" : "");
        uint8_t *v = slurp(src, &nl);
        assert(v && nl > 256);
        check_loop(mode, 0, "missing draft_loop blob");
        put(one, v, nl);
        check_loop(0, 0, NULL);
        check_loop(mode, 1, NULL);
        v[nl / 2] ^= 1;
        put(one, v, nl);
        check_loop(mode, 0, "wrong draft_loop image");
        v[nl / 2] ^= 1;
        put(one, v, nl - 4);
        check_loop(mode, 0, "wrong draft_loop image");
        assert(!unlink(one));
        free(v);
    }
    for (int mode = 1; mode <= 3; ++mode) {
        static const char *const op[2] = {"top", "base"}, *const rows[2] = {"48", "96"}, *const kind[3] = {"rows", "tiled", "tiled_nt"};
        char name[4][64], path[400];
        size_t n;
        assert(!dsv41_kernels_use_head96(mode));
        for (int i = 0; i < 4; ++i) {
            snprintf(name[i], sizeof name[i], "k_dsv41_%s_head96_%s_%s.bin", op[i / 2], rows[i % 2], kind[mode - 1]);
            snprintf(path, sizeof path, "../../build/head/%s", name[i]);
            uint8_t *v = slurp(path, &n);
            assert(v);
            snprintf(path, sizeof path, "%s/%s", dir, name[i]);
            put(path, v, n);
            free(v);
        }
        for (int i = 0; i < 4; ++i) image96(dir, "head", name[i], K_HEAD96M, 4, "wrong head96 image", "missing head96 blob");
        for (int i = 0; i < 4; ++i) { snprintf(path, sizeof path, "%s/%s", dir, name[i]); assert(!unlink(path)); }
        assert(!dsv41_kernels_use_head96(0));
        check96(K_HEAD96M, 0, NULL);
    }
    {
        char path[80];
        snprintf(path, sizeof path, "%s/k_dsv41_select96.bin", dir);
        check96(K_SELECT96, 0, NULL);
        dsv41_kernels_use_select96(1);
        image96(dir, "index", "k_dsv41_select96.bin", K_SELECT96, 1, "wrong select96 image", "missing k_dsv41_select96.bin");
        dsv41_kernels_use_select96(0);
        assert(!unlink(path));
    }
    static Dsv41Engine z;   /* the status line's counters */
    static uint64_t sync[EN_RANKS][PL_SEL1_SYNC / 8];
    uint64_t scans = 7;
    z.n_rank = EN_RANKS;
    assert(!dsv41_engine_select1_slow(&z, &scans) && !scans);
    z.arena.size[B_SEL_SYNC] = PL_SEL1_SYNC;
    for (int r = 0; r < EN_RANKS; ++r) z.arena_va[r] = (uint8_t *)sync[r];
    assert(!dsv41_engine_select1_slow(&z, &scans) && !scans);
    sync[1][0] = 5ull << 32; sync[2][13 * DSV41_SELECT1_SYNC] = (3ull << 32) | 1; sync[3][1] = 1;   /* [1]: a header, not a state */
    assert(dsv41_engine_select1_slow(&z, &scans) == 1 && scans == 8);
    assert(!unlink(base));
    assert(!unlink(pack) && !rmdir(dir));
    free(a); free(b);
    kfd_mgpu_fini();
    puts("SELECT_PACK_ENGINE_OK");
}
