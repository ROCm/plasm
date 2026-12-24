// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// 64-column LM head for 17..96 rows in one weight pass. Same arguments as Dsv41TopHead / Dsv41Head.
// Grid X = 505 groups of 256 threads. Tiled weights: the layout of dsv41_head64_index().
#ifndef DSV41_HEAD96_H
#define DSV41_HEAD96_H
#include "dsv41_head64.h"
// Blob x48 takes up to 48 rows, blob x96 up to 96. Rows past `rows` repeat the last one and are not written.
enum { DSV41_HEAD96_GROUPS = 505, DSV41_HEAD96_MID = 48, DSV41_HEAD96_ROWS = 96,
       DSV41_HEAD96_LDS_MID = 98304, DSV41_HEAD96_LDS = 196608 };
#endif
