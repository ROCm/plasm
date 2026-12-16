// Hardware-only SPX check. Invoke through spx_run.py on four exclusive GPUs.
// Each row is a basis vector. The CPU can predict every output, including
// exactly where a group of 32 weights starts using a different scale.
#include <unistd.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
extern long kfd_mgpu_init(unsigned);
extern void *kfd_mgpu_alloc_vram(unsigned, size_t, unsigned);
extern void kfd_mgpu_enqueue(unsigned, void *, void *, unsigned, unsigned, unsigned);
extern long kfd_mgpu_sync_all(void);
extern void kfd_mgpu_fini(void);
enum { K = 3072, N = 6144, B = K / 8, M = 16, G = 4 };
typedef struct {
    uint8_t w[K / 128][2][2][M][16];
    uint8_t s[K / 128][M][4];
    uint32_t plan[1024];
    uint16_t x[K][K];
    uint16_t y[K][N];
    void *a[B][8];
} Data;
static Data h;
static uint8_t binary[8192];
static Data *d[G];
static void *c[G];
int main(int argc, char **argv) {
    int gpu = argc == 2 && !strcmp(argv[1], "--run");
    if (!gpu || access("/dev/kfd", R_OK | W_OK)) {
        fprintf(stderr, "SKIP hardware test requires four SPX devices and --run\n");
        return 77;
    }
    FILE *f = fopen(DOWN_BINARY, "rb");
    if (!f) {
        perror(DOWN_BINARY);
        return 1;
    }
    size_t bytes = fread(binary, 1, sizeof binary, f);
    if (bytes <= 256 || bytes > 4096 || ferror(f)) {
        fprintf(stderr, "Invalid down kernel size or read error (%zu bytes)\n", bytes);
        fclose(f);
        return 1;
    }
    fclose(f);
    h.plan[0] = 1;
    h.plan[17] = 8;
    for (int m = 0; m < M; m++) {
        for (int k = 0; k < K / 2; k++) {
            int l = k * 2 + ((k / 8) * 7);
            h.w[k / 64][k / 32 % 2][k / 8 % 2][m][k / 16 % 2 * 8 + k % 8] = ((m + l) % 16) + 16 * ((m + l + 1) % 16);
        }
        for (int k = 0; k < K / 32; k++)
            h.s[k / 4][m][k % 4] = m < 8 ? 127 : 120 + (k % 4);
    }
    for (int k = 0; k < K; k++)
        h.x[k][k] = 0x3f80;
    setbuf(stdout, NULL);

    if (kfd_mgpu_init(G)) {
        fprintf(stderr, "Cannot initialize four SPX devices\n");
        return 1;
    }
    for (int g = 0; g < G; g++) {
        d[g] = kfd_mgpu_alloc_vram(g, (sizeof h + 4095) & ~(size_t)4095, 0xb0000001u);
        c[g] = kfd_mgpu_alloc_vram(g, sizeof binary, 0xf0000001u);
        if (!d[g] || !c[g]) {
            fprintf(stderr, "Allocation failed on rank %d\n", g);
            kfd_mgpu_fini();
            return 1;
        }
        for (int b = 0; b < B; b++) {
            void *args[8] = {d[g]->y[b * 8], d[g]->w, d[g]->s, NULL, NULL, d[g]->x[b * 8], d[g]->plan, NULL};
            memcpy(h.a[b], args, sizeof args);
        }
        memcpy(c[g], binary, sizeof binary);
        memcpy(d[g], &h, sizeof h);
    }
    __asm__ volatile("mfence" ::: "memory");
    for (int b = 0; b < B; b++)
        for (int g = 0; g < G; g++)
            kfd_mgpu_enqueue(g, c[g], d[g]->a[b], 128, 128, 2048);
    if (kfd_mgpu_sync_all()) {
        puts("GPU timeout");
        return 2;
    }
    uint16_t expected[M] = {0, 0x3f00, 0x3f80, 0x3fc0, 0x4000, 0x4040, 0x4080, 0x40c0,
                            0, 0xbf00, 0xbf80, 0xbfc0, 0xc000, 0xc040, 0xc080, 0xc0c0};
    int failed = 0;
    for (int g = 0; g < G; g++) {
        int mismatches[2] = {0};
        memcpy(h.y, d[g]->y, sizeof h.y);
        for (int k = 0; k < K; k++)
            for (int m = 0; m < M; m++) {
                int ref = expected[(m + k + (k / 16) * 7) % 16];
                if (ref)
                    ref -= (127 - h.s[k / 128][m][k / 32 % 4]) * 128;
                if (ref != h.y[k][m]) {
                    if (!mismatches[0] && !mismatches[1])
                        fprintf(stderr, "rank=%d K=%d col=%d got=%04x ref=%04x\n", g, k, m, h.y[k][m], ref);
                    mismatches[m >= 8]++;
                }
            }
        printf("rank=%d mismatches fixed=%d mixed=%d\n", g, mismatches[0], mismatches[1]);
        failed |= mismatches[0] || mismatches[1];
    }
    kfd_mgpu_fini();
    return failed;
}
