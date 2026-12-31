/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* The stored form of the KV rows in a build with FP4 main KV. A row has 512 BF16 values.
 *  window row: 512 E4M3 bytes; for 32 values one byte c, value = e4m3 * 2^(c - 127)
 *  main row:   256 bytes with two E2M1 values each, the even one in the low half; for 16 values one E4M3 byte, value = e2m1 * scale */
#ifndef C1_KV4_H
#define C1_KV4_H
#include <stdint.h>
void c1_window_row(const uint16_t v[512], uint8_t data[512], uint8_t scale[16]);
void c1_main_row(const uint16_t v[512], uint8_t data[256], uint8_t scale[32]);
void c1_window_back(const uint8_t data[512], const uint8_t scale[16], uint16_t v[512]);     /* exact */
void c1_main_back(const uint8_t data[256], const uint8_t scale[32], uint16_t v[512]);       /* exact */
#endif
