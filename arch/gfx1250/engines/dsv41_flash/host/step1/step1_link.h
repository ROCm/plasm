// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* The connection between the two processes of an 8-rank server: one TCP stream, one thread that sends and receives.
 * The main thread never waits for the network to send: step1_link_send only puts the message in a buffer.
 * Process 0 listens, process 1 connects. A lost or silent peer and a FAULT message call the fault callback once. */
#ifndef STEP1_LINK_H
#define STEP1_LINK_H
#include <stddef.h>
#include <stdint.h>

enum {   /* message types */
    LK_HELLO = 1, LK_ALIVE, LK_FAULT, LK_BARRIER, LK_HANDLES, LK_ITER, LK_GRANT, LK_RESULT, LK_HASH, LK_LAUNCHED, LK_ASK_STOP, LK_GONE, LK_EARLY, LK_TYPES
};
#define STEP1_LINK_MAX (64u << 20)            /* longest message; a request of 1M tokens is 4 MB */

typedef struct {
    int tray;                                 /* 0 listens, 1 connects */
    char ip[64];
    int port;
    double silence_s;                         /* no byte for so long: the peer is lost */
    void (*on_fault)(void *ctx, const char *why);   /* from the link's thread */
    /* a message for the owner: 1 = taken, 0 = keep it for step1_link_take. From the link's thread */
    int (*on_msg)(void *ctx, int type, uint64_t key, const void *p, size_t n);
    void *ctx;
} Step1LinkOpt;

/* Connects and compares `hello` byte for byte with the peer's. limit_s: how long to wait for the peer. */
int  step1_link_open(const Step1LinkOpt *o, const void *hello, size_t n, double limit_s, char *err, size_t cap);
int  step1_link_send(int type, uint64_t key, const void *p, size_t n);
/* Waits for the oldest kept message of this type; checks its key. Returns its length, -1 on a fault, a timeout or another key. */
long step1_link_take(int type, uint64_t key, void *p, size_t cap, double limit_s);
/* Both processes reach the point `key`; `mine` goes to the other, `other` comes back (n bytes each, may be 0). */
int  step1_link_barrier(uint64_t key, const void *mine, void *other, size_t n, double limit_s);
int  step1_link_alive(void);                  /* 1 while the peer is there and no fault was seen */
/* The end of the run begins: the stream is still used, but a fault or a closed stream is not reported any more.
 * -1: the peer is gone. After a FAULT message the trays still take their memory apart together. */
int  step1_link_ending(void);
/* Tells the peer that this process stops because of `why`. Does not call on_fault. */
void step1_link_fault(const char *why);
/* From a signal handler: only write calls, no lock. */
void step1_link_fault_raw(void);
void step1_link_close(void);                  /* sends what is left, ends the thread */
void step1_link_stats(uint64_t *msgs_out, uint64_t *bytes_out, uint64_t *msgs_in, uint64_t *bytes_in);
#endif
