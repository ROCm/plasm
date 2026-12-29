// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
/* Two different page limits of the one-launch step.
 * One request: C1_BCOLS = 65,536 pages, the length of its row in the page table (table, stride, upload, n_pages).
 * The pool: a page NUMBER. The kernel makes a pool row of it, page x rows a page + row, keeps it as int32 and doubles it for FP4 KV. With 40 rows a
 * page (all owners in one field) that ends at 26,843,545 pages; with a plane for each owner, as here, it is at most 16 rows a page and ends later. */
#ifndef STEP1_POOL_H
#define STEP1_POOL_H
#define STEP1_POOL_PAGES_MAX 26843000u
#endif
