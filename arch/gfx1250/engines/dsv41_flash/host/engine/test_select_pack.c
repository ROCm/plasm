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
    assert(!unlink(pack) && !rmdir(dir));
    free(a); free(b);
    kfd_mgpu_fini();
    puts("SELECT_PACK_ENGINE_OK");
}
