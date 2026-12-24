// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// The five draft rounds and the confidence scores in one launch: markov bias, top-1 over four ranks, next token.
// Same results as k_dsv41_markov + k_dsv41_top_exchange (columns 1..5) + k_dsv41_confidence.
// The base logits are only read. Grid X = 253 groups of 256 threads, all of them wait for each other.
#ifndef DSV41_DRAFT_LOOP_H
#define DSV41_DRAFT_LOOP_H
#include "dsv41_draft.h"
// Sync block of one rank, in u64 words, 128-byte lines. Zero it once at setup; every launch leaves it ready for the
// next one. [0] number of finished launches. The step tag 1 + [0] % 32767 marks every word that somebody waits for,
// so nothing is cleared for a waiter. All ranks must run the same launches.
enum {
    DSV41_LOOP_WGS = 253, DSV41_LOOP_LEADER = 252, DSV41_LOOP_FAN = 8, DSV41_LOOP_TAGS = 32767,
    DSV41_LOOP_ARRIVE = 16,      // [round][16]: groups done with the round, 0 between rounds
    DSV41_LOOP_TOP = 96,         // [round][16 rows]: best key of this rank, 0 between rounds
    DSV41_LOOP_GO = 256,         // [round][8 copies][16 rows]: tag << 32 | token
    DSV41_LOOP_BOX = 1024,       // [round][rank][16 rows]: written by that rank: ordered score << 32 | tag << 17 | ~token
    DSV41_LOOP_WORDS = 1536
};
typedef struct {
    unsigned DS_HEAD_PTR *ids;                  // [batch,6]: column 0 in, 1..5 out
    const unsigned short DS_HEAD_PTR *e;        // replicated [129280,256]
    const unsigned short DS_HEAD_PTR *w;        // local [32320,256]
    const float DS_HEAD_PTR *logits;            // [batch,5,32320] base scores
    const unsigned short DS_HEAD_PTR *hidden;   // [5*batch,5120]
    const unsigned short DS_HEAD_PTR *cw;       // confidence.proj [5376]
    float DS_HEAD_PTR *scores;                  // [batch,5]
    unsigned DS_HEAD_PTR *error;                // sticky
    unsigned long long DS_HEAD_PTR *peer[4];    // sync block of every rank, this one included
    unsigned batch, rank;
} Dsv41DraftLoop;
typedef char dsv41_draft_loop_size[(sizeof(Dsv41DraftLoop)==104)?1:-1];
#endif
