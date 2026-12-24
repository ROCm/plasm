// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
// LM head for 97 to 1,024 rows. Same arguments as Dsv41TopHead / Dsv41Head.
// Grid X = 505 * ceil(rows / 128) groups of 256 threads, LDS 131072.
// The row blocks of one column tile are neighbours in the launch order, so
// they read the same weights at about the same time.
#ifndef DSV41_HEAD_WIDE_H
#define DSV41_HEAD_WIDE_H
#include "dsv41_head.h"
enum { DSV41_HEADW_COLS = 505, DSV41_HEADW_ROWS = 128, DSV41_HEADW_MAX = 1024, DSV41_HEADW_LDS = 131072 };
#endif
