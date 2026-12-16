#include "replay_fixture.h"

uint64_t layers[RANKS][LAYERS][40];
uint64_t g_final_norm[RANKS], g_lm_head[RANKS], g_embed_tokens_vram[RANKS], g_st_dry_run;
#if MM_DSPARK
uint64_t g_dspark_fc[RANKS], g_dspark_hidden_norm[RANKS], g_dspark_final_norm[RANKS];
uint64_t g_dspark_conf_w[RANKS], g_dspark_conf_b[RANKS];
uint64_t g_dspark_markov_w1[RANKS], g_dspark_markov_w2[RANKS];
int st_load_dspark_shard(void) { return 0; }
#endif

#ifdef MM_TP_EXPERTS
const char st_expert_layout[] = "W4T1";
#elif MM_GROUPED_MOE
const char st_expert_layout[] = "W4P1";
#else
const uint32_t st_expert_layout = 0;
#endif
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
