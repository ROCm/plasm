/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* Retain raw rows in launch order until all comparisons and guard checks finish. */
enum { NSAMPLE = NCTX*NARM*(ROUNDS+2)*REPS };
struct PickRecord {
    uint32_t arm,epoch;
    uint32_t key[8][TR*512][2], cand[TR*2048];
};
_Static_assert(sizeof(struct PickRecord)==245768,"capture layout");
static struct PickRecord records[NSAMPLE];
static size_t nr;
void save_picks(void) {
    const char *path=getenv("PICK_FILE");
    if(nr!=NSAMPLE || !path || path[0]!='/') c1_die("bad capture count or path");
    FILE *f=fopen(path,"wbx");
    if(!f || fwrite(records,sizeof records,1,f)!=1 || fclose(f)) c1_die("capture write");
}
