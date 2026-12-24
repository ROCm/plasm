/* Copyright (C) 2026 Advanced Micro Devices, Inc.
 * SPDX-License-Identifier: MIT
 * CPU test (fake kfd) of the split step (DSV41_SPLIT_LAYER) and the early kick with worker threads: hundreds of
 * random steps. At every doorbell the queued packets and the kernargs they point at are recorded; after the step
 * they are compared with an independent full build of the final plan.
 *   test_split ENGRAM_LUT BLOB_DIR...        environment: DSV41_SPLIT_LAYER or DSV41_EARLY_KICK,
 *   SPLIT_STAGE=1 staged index publish, SPLIT_PROD=1 the server's kernel switches, every blob required,
 *   SPLIT_STEPS=n random steps (400)
 */
#define main text_main
#include "test_engine_text.c"
#undef main

#define MAXK 4
static struct { uint32_t n; uint8_t *karg[EN_RANKS]; Dsv41TextWire *wire[EN_RANKS]; } kick[MAXK];
static uint32_t nkick, base_n;
static void on_kick(uint32_t n) {
    if (nkick < MAXK) {
        kick[nkick].n = n;
        for (int r = 0; r < e.n_rank; ++r) {
            memcpy(kick[nkick].karg[r], e.kargs[r], e.kargs_cap);
            memcpy(kick[nkick].wire[r], x.wire[r], sizeof(Dsv41TextWire));
        }
    }
    ++nkick;
}
static int inside(uint64_t p, const void *b, uint64_t n) { return p >= (uint64_t)(uintptr_t)b && p < (uint64_t)(uintptr_t)b + n; }

/* DSV41_PAR, independent of the engine's own choice: a launch without barrier writes nothing that a launch since the
 * last barrier reads or writes, and reads nothing that one writes. The sets are the declared buffers; every kernarg
 * pointer (and record pointer of the index launches) into the arena must be one of them. */
static uint32_t pars;
static void par_sets(const Dsv41Launch *l, uint8_t v[B_COUNT]) {   /* 1 read, 2 written */
    memset(v, 0, B_COUNT);
    for (int j = 0; j < l->n_rd; ++j) v[l->rd[j]] |= l->rd[j] == B_COUNTERS || (l->rd[j] >= B_INBOX0 && l->rd[j] <= B_INBOX2) || (l->zrd >> j & 1) ? 3 : 1;
    for (int j = 0; j < l->n_wr; ++j) v[l->wr[j]] |= 2;
}
static void par_ptrs(int r, const Dsv41Launch *l, const uint8_t *ka, uint32_t bytes, const uint8_t v[B_COUNT]) {
    for (uint32_t o = 0; o + 8 <= bytes; o += 8) {
        uint64_t p; memcpy(&p, ka + o, 8);
        if (!inside(p, e.arena_va[r], e.arena.total)) continue;
        const uint64_t at = p - (uint64_t)(uintptr_t)e.arena_va[r];
        int ok = 0, b0 = 0;
        for (int b = 1; b < B_COUNT; ++b) if (e.arena.size[b] && at >= e.arena.off[b] && at < e.arena.off[b] + e.arena.size[b]) { b0 = b; ok |= v[b] != 0; }
        CHECK(ok, "kernel %u layer %u: pointer at byte %u into undeclared buffer %d", l->kernel, l->layer, o, b0);
    }
}
static void par_join(int r, uint32_t lead, uint32_t i, const uint32_t *off, const uint32_t *grid) {
    static const uint8_t never[] = {K_SELECT1, K_SELECT96, K_MOE_MONO, K_DRAFT_LOOP, K_AR_PUSH, K_HC_SEAM, K_HC_POST, K_HC_MIX};
    const Dsv41Launch *l = e.plan[r].l;
    uint8_t a[B_COUNT], b[B_COUNT];
    par_sets(l + i, b);
    const int kn = l[i].kernel, wt = l[i].wt, gemm = kn == K_GEMM_M1 || kn == K_GEMM_K16;
    CHECK(kn == K_CSA2 || kn == K_INDEX_KEY || kn == K_INDEX_IQW || kn == K_DNORM || kn == K_DKV || kn == K_ENGRAM_GATHER || (kn == K_EMBED && i) ||
          (gemm && !l[i].epi && (wt == W_COMP || wt == W_DPROJ || wt == W_DKV || wt == W_ENG_WKV)), "launch %u (kernel %d) is not on the list", i, kn);
    for (uint32_t k = lead; k <= i; ++k) {
        if (!grid[k]) continue;
        par_sets(l + k, a);
        const uint8_t *ka = e.kargs[r] + off[k];
        par_ptrs(r, l + k, ka, dsv41_kernels[l[k].kernel].karg_size, a);
        if (l[k].kernel == K_INDEX_KEY || l[k].kernel == K_INDEX_IQW) {
            const uint8_t *rec; memcpy(&rec, ka, 8);
            par_ptrs(r, l + k, rec, (l[k].kernel == K_INDEX_KEY ? grid[k] * 64u : grid[k] / 160u * 96u), a);
        }
        CHECK(l[k].cluster <= 1 && l[k].lamport_slot == 0xFFFF, "launch %u beside a cluster launch or an inbox user %u", i, k);
        for (unsigned z = 0; z < sizeof never; ++z) CHECK(l[k].kernel != never[z], "launch %u beside kernel %u", i, never[z]);
        if (k == i) break;
        for (int q = 1; q < B_COUNT; ++q) CHECK(!((a[q] & 2 && b[q]) || (b[q] & 2 && a[q])), "launches %u and %u run together and share a written buffer %d", k, i, q);
    }
    ++pars;
}

static uint32_t cut_launch;   /* launches before this one belong to the first doorbell; plan n: single doorbell */
static void check_step(void) {
    static uint8_t *ref;
    static uint32_t off[PL_MAX_LAUNCH], grid[PL_MAX_LAUNCH];
    if (!ref) ref = aligned_alloc(4096, (e.kargs_cap + 4095) & ~4095ull);
    const uint32_t n = e.plan[0].n;
    CHECK(nkick == (cut_launch < n ? 2u : 1u), "%u doorbells", nkick);
    CHECK(nkick && kick[nkick - 1 < MAXK ? nkick - 1 : 0].n == fake_n, "the last doorbell does not cover every packet");
    for (int r = 0; r < e.n_rank; ++r) {
        uint32_t unb = 0, i = 0, nq = 0, lead = 0;
        const char *why = "";
        if (dsv41_kargs_build(&e.plan[r], &e.arena, &e.bind[r], ref, e.kargs_cap, off, grid, &unb, &why)) { CHECK(0, "reference build: %s", why); return; }
        for (uint32_t q = base_n; q < fake_n; ++q) {
            const FakeEnq *z = &fake_log[q];
            if (z->gpu != r || (e.rb_stage[0] && z->desc == e.rb_code[r])) continue;
            while (i < n && !grid[i]) ++i;
            if (i >= n) { CHECK(0, "rank %d: more packets than launches", r); return; }
            const uint32_t ks = dsv41_kernels[e.plan[r].l[i].kernel].karg_size;
            const int a = i < cut_launch;
            CHECK(z->karg == e.kargs[r] + off[i] && z->grid_x == grid[i] * e.plan[r].l[i].block, "rank %d launch %u packet", r, i);
            CHECK(!memcmp(z->karg, ref + off[i], ks), "rank %d launch %u kernargs differ from the full build", r, i);
            /* what the GPU may already read at the doorbell that published this packet */
            const int k = a ? 0 : (int)nkick - 1;
            if (k >= 0 && k < MAXK) CHECK(!memcmp(kick[k].karg[r] + off[i], ref + off[i], ks), "rank %d launch %u published before its kernargs", r, i);
            if (a && e.split_layer) {
                const int kn = e.plan[r].l[i].kernel;
                CHECK(kn != K_INDEX_KEY && kn != K_INDEX_IQW && kn != K_INDEX_H32 && kn != K_SELECT && kn != K_SELECT1 && kn != K_SELECT96 && kn != K_CSA2,
                      "index launch %u in part A", i);
                for (uint32_t o = 0; o + 8 <= ks; o += 8) {
                    uint64_t p; memcpy(&p, ref + off[i] + o, 8);
                    CHECK(!inside(p, x.out[r], sizeof *x.out[r]) && !inside(p, x.in[r].tiles, x.in[r].tile_count * sizeof(Dsv41IndexTile)) &&
                          !inside(p, x.in[r].candidates, 1 << 24), "rank %d launch %u of part A points at index data", r, i);
                }
            }
            CHECK((q < kick[0].n) == (cut_launch >= n || a), "rank %d launch %u in the wrong doorbell", r, i);
            /* barrier bits: SYSTEM at the first packet and at part B's first, else barrier or a proven Lamport pair */
            const int sys = z->sys;
            if (i == e.last_split_at) CHECK(sys == 1, "rank %d: part B does not start with a SYSTEM barrier (%d)", r, sys);
            else if (sys == 3 && dsv41_par_mask() && e.plan[r].l[i].kernel != K_HC_SEAM && e.plan[r].l[i].kernel != K_HC_POST) par_join(r, lead, i, off, grid);
            else if (sys == 3) CHECK(i && i != e.last_split_at && e.plan[r].l[i].kernel != e.plan[r].l[i - 1].kernel &&
                                     (e.plan[r].l[i].kernel == K_HC_SEAM || e.plan[r].l[i].kernel == K_HC_POST) && e.lamport_mask, "launch %u overlapped", i);
            else CHECK(sys == (nq == 0), "rank %d launch %u flags %d", r, i, sys);
            if (sys != 3) lead = i;
            ++i; ++nq;
        }
        while (i < n && !grid[i]) ++i;
        CHECK(i == n, "rank %d: launch %u of %u has no packet", r, i, n);
        if (cut_launch < n) CHECK(!memcmp(kick[0].wire[r], x.wire[r], sizeof(Dsv41TextWire)), "rank %d wire data changed under part A", r);
    }
}

static uint32_t rnd = 12345;
static U rr(U n) { rnd = rnd * 1664525u + 1013904223u; return (rnd >> 8) % n; }

/* new requests, some of them deep in their context (their index searches run; short contexts skip them) */
static void fresh(void) {
    for (U q = 0; q < 16; ++q) { dsv41_text_init(live + q, 100 + q, q * 4); live[q].position = q % 3 ? 2 * (500 + 90 * q) : 0; }
}

/* cut_launch from the engine's own report, checked against the plan */
static uint32_t lamports;
static int one(U n, U seed, U width, U it) {
    nkick = 0; base_n = fake_n;
    const uint64_t s0 = e.split_steps;
    if (step(n, seed, width, it, -1, 1)) return -1;
    const uint32_t N = e.plan[0].n;
    const char *ek = getenv("DSV41_EARLY_KICK");
    cut_launch = N;
    if (e.split_layer) {
        uint32_t s = 0;
        while (s < N && (e.plan[0].l[s].layer < e.split_layer || e.plan[0].l[s].layer >= PL_LAYERS)) ++s;
        CHECK(e.split_steps == s0 + 1 && e.last_split_at == s && s && s < N, "split at %u, want %u", e.last_split_at, s);
        cut_launch = s;
    } else if (ek && atoi(ek) > 0) cut_launch = (uint32_t)atoi(ek);
    for (uint32_t q = base_n; q < fake_n; ++q) lamports += fake_log[q].sys == 3;
    check_step();
    fake_n = 0;
    return 0;
}

int main(int argc, char **argv) {
    if (argc < 3) return 2;
    FILE *f = fopen(argv[1], "rb");
    if (!f || fread(lut, sizeof lut, 1, f) != 1) { printf("no LUT\nSPLIT_FAIL\n"); return 1; }
    fclose(f);
    const char *why = "";
    const int prod = getenv("SPLIT_PROD") != NULL;
    if (prod) {
        dsv41_kernels_use_gu_sh_k4(); dsv41_engine_use_gu_tile(1); dsv41_engine_use_dn_tile(1);
        dsv41_kernels_use_gemm_big2d(1); dsv41_engine_use_gemm_big2d(1); dsv41_engine_use_gemm_plane(1);
        dsv41_kernels_use_gemm_m16_inreg(1); dsv41_engine_use_gemm_m16_inreg(1);
        dsv41_kernels_use_router_v3(1); dsv41_engine_use_router_v3(1); dsv41_kernels_use_attn_inv(1);
        dsv41_kernels_use_seam_tg1(1); dsv41_kernels_use_seam_cluster(1); dsv41_engine_use_seam_push(1);
        dsv41_kernels_use_seam_tg16(1); dsv41_kernels_use_seam_tg2(1);
        dsv41_kernels_use_gemm_m32_mask(7); dsv41_kernels_use_gemm_k4_mask(15); dsv41_kernels_use_gemm_k8_mask(31);
    }
    if (getenv("DSV41_SELECT1")) dsv41_kernels_use_select1(1);
    if (getenv("DSV41_SELECT96")) dsv41_kernels_use_select96(1);
    if (getenv("SPLIT_WQB")) { dsv41_kernels_use_wqb_in(1); if (atoi(getenv("SPLIT_WQB")) > 1) dsv41_kernels_use_gemm_c8_mask(3); }
    if (getenv("DSV41_PAR") && dsv41_kernels_use_par(atoi(getenv("DSV41_PAR")))) return 2;
    if (getenv("DSV41_DRAFT_LOOP") && dsv41_kernels_use_draft_loop(atoi(getenv("DSV41_DRAFT_LOOP")))) return 2;
    if (dsv41_engine_use_code_copies(getenv("DSV41_CODE_COPIES"))) return 2;
    if (dsv41_engine_init(&e, EN_RANKS, 96, PL_FUSE_ZERO | PL_FUSE_EPI | PL_FUSE_MOE | PL_SEED_HEAD, 4096, (const char *const *)argv + 2, !prod, &why)) {
        printf("init: %s\nSPLIT_FAIL\n", why); return 1;
    }
    if (dsv41_engine_threads(&e, 1)) { printf("threads\nSPLIT_FAIL\n"); return 1; }
    if (getenv("SPLIT_STAGE")) {   /* plans 1..3 and the tiles are published in each rank's kargs job */
        static Dsv41IndexStage stage;
        static Dsv41IndexTile stiles[1 << 16] __attribute__((aligned(64)));
        stage.tiles = stiles; stage.capacity = 1 << 16;
        e.index_stage = &stage;
    }
    e.par_enqueue = 1; fake_mt = 1; fake_on_kick = on_kick;
    rot = malloc(4096ull * 64 * sizeof(float));
    dsv41_rope_table(rot, 4096, 0);
    uint8_t *dummy = aligned_alloc(4096, 1 << 20);
    memset(dummy, 0, 1 << 20);
    dummy_g = dummy;
    fill_bind(dummy); fill_index();
    static Dsv41IndexTile rank_tiles[EN_RANKS][1 << 16];                       /* device tiles are per rank */
    for (int r = 0; r < e.n_rank; ++r) x.in[r].tiles = rank_tiles[r];
    for (int k = 0; k < MAXK; ++k) for (int r = 0; r < e.n_rank; ++r) { kick[k].karg[r] = malloc(e.kargs_cap); kick[k].wire[r] = malloc(sizeof(Dsv41TextWire)); }
    if (dsv41_engram_init_spec(1, 2, spec) || dsv41_engram_init_spec(14, 2, spec + 1)) return 1;
    for (U q = 0; q < 16; ++q) for (U p = 0; p < 256; ++p) { fullp[q][p] = p * 16 + q; swa[q][p] = (p % 15) * 16 + q; }
    cfg = (Dsv41TextConfig){lut, spec, rot, 4096, 240, 64};
    const char *ns = getenv("SPLIT_STEPS");
    const int steps = ns ? atoi(ns) : 400;
    int ok = 0, done = 0;
    while (done < steps && !fails) {
        fresh();
        ok += one(4, 1, 24, 0) == 0; ok += one(16, 1, 6, 0) == 0; done += 2;
        /* runs of one user count (the template is reused) between changes of it */
        for (int j = 0; j < 60 && done < steps && !fails; ) {
            const U n = 1 + rr(16);
            for (U k = 1 + rr(5); k && done < steps; --k, ++j, ++done) ok += one(n, 0, 0, 1 + rr(1000)) == 0;
        }
    }
    CHECK(ok == steps, "%d of %d steps", ok, steps);
    printf("random steps %d, doorbell cut checked on each, %u overlapped packets\n", ok, lamports);
    if (e.split_layer && !fails) {   /* rank 3 fails in part A after ranks 0..2 published their lines: nothing is queued, a retry is right */
        fresh();
        one(16, 1, 6, 0); one(3, 0, 0, 7);
        const Dsv41WRef (*w)[W_COUNT] = e.bind[3].w;
        e.bind[3].w = NULL; nkick = 0;
        CHECK(step(12, 0, 0, 9, -1, 1) != 0 && nkick == 0 && !e.split_dead, "part A error: %u doorbells, dead %d", nkick, e.split_dead);
        e.bind[3].w = w; fake_n = 0;
        CHECK(one(3, 0, 0, 7) == 0, "retry after a part A error");
        printf("part A error: nothing queued, the next step is right\n");
    }
    if (e.split_layer && !fails) {   /* an index error after the first doorbell: drained, every later step refused */
        const uint32_t pages = x.in[0].pages;
        for (int r = 0; r < e.n_rank; ++r) x.in[r].pages = 0;
        fresh();
        nkick = 0;
        CHECK(step(4, 1, 24, 0, -1, 1) != 0 && nkick == 1 && e.split_dead, "index error in part B: %u doorbells, dead %d", nkick, e.split_dead);
        for (int r = 0; r < e.n_rank; ++r) x.in[r].pages = pages;
        nkick = 0;
        CHECK(step(4, 1, 24, 0, -1, 1) != 0 && nkick == 0, "a step ran after a part B error");
        printf("part B error: drained, engine refuses later steps\n");
    }
    if (dsv41_par_mask()) {
        CHECK(pars && e.par_launches * EN_RANKS >= pars, "no launch was joined");
        printf("DSV41_PAR %d: %u launches started beside the one before\n", dsv41_par_mask(), pars / EN_RANKS);
    }
    dsv41_engine_threads(&e, 0);
    printf(fails ? "SPLIT_FAIL (%d)\n" : "SPLIT_OK\n", fails);
    return fails != 0;
}
