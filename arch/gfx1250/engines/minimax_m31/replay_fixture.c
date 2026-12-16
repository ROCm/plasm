#include "replay_fixture.h"

uint64_t layers[RANKS][LAYERS][40];
uint64_t g_final_norm[RANKS], g_lm_head[RANKS], g_embed_tokens_vram[RANKS], g_st_dry_run;

int st_load_model_dir(void) { return 0; }
void st_print_stats(void) {}
void *st_get_layer(unsigned g, unsigned layer) {
    CHECK(g < RANKS && layer < LAYERS);
    // Distinct addresses expose swapped weight and scale arguments.
    for (unsigned w = 20; w < 26; ++w)
        layers[g][layer][w] = (uintptr_t)&layers[g][layer][w];
    layers[g][layer][28] = layer >= 3;
    return layers[g][layer];
}
