#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Exact Python/NumPy golden oracle for FAST6-G1 and FAST8 dense codecs.

Mirrors Sushi src/fast6_dense.zig, src/kernels/fast6_g1_tables.zig, and src/fast8_dense.zig.
"""

import hashlib
import struct
import numpy as np

HAD_SCALE = np.float32(0.08838834764831845)
EBCH128_Q_U16 = (0x96aa, 0x96aa, 0xa566, 0xa566, 0xaa96, 0x5569, 0x995a, 0x66a5, 0x5af0, 0x69c3, 0x5500, 0x99cc, 0x96c3, 0xa5f0, 0x9933, 0x55ff, 0x0cc0, 0x0c3f, 0x6556, 0x65a9, 0x596a, 0x5995, 0xcf03, 0xcffc, 0x6060, 0x3a3a, 0xf906, 0xa35c, 0x6f6f, 0xcaca, 0x09f6, 0xac53)
BOOK_G1C_SIGNED_I8 = np.array([
       1,    1,    3,    4,    5,    7,    8,   10,   12,   13,   15,   17,   18,   20,   22,   24,
      25,   27,   29,   31,   33,   35,   37,   39,   41,   43,   46,   48,   51,   55,   60,   68,
      -1,   -2,   -3,   -5,   -6,   -8,   -9,  -11,  -12,  -14,  -16,  -17,  -19,  -21,  -23,  -24,
     -26,  -28,  -30,  -32,  -34,  -36,  -38,  -40,  -42,  -44,  -47,  -50,  -53,  -58,  -64,  -76,
       1,    2,    3,    5,    6,    8,    9,   11,   12,   14,   16,   17,   19,   21,   23,   24,
      26,   28,   30,   32,   34,   36,   38,   40,   42,   44,   47,   50,   53,   58,   64,   76,
      -1,   -1,   -3,   -4,   -5,   -7,   -8,  -10,  -12,  -13,  -15,  -17,  -18,  -20,  -22,  -24,
     -25,  -27,  -29,  -31,  -33,  -35,  -37,  -39,  -41,  -43,  -46,  -48,  -51,  -55,  -60,  -68,
       1,    2,    3,    5,    6,    8,   10,   12,   14,   16,   18,   20,   22,   24,   26,   28,
      30,   32,   34,   37,   39,   41,   44,   46,   49,   51,   54,   57,   61,   66,   72,   81,
      -1,   -2,   -4,   -5,   -7,   -9,  -11,  -13,  -15,  -17,  -19,  -21,  -23,  -25,  -27,  -29,
     -31,  -33,  -36,  -38,  -40,  -42,  -45,  -47,  -50,  -53,  -56,  -59,  -63,  -68,  -76,  -90,
       1,    2,    4,    5,    7,    9,   11,   13,   15,   17,   19,   21,   23,   25,   27,   29,
      31,   33,   36,   38,   40,   42,   45,   47,   50,   53,   56,   59,   63,   68,   76,   90,
      -1,   -2,   -3,   -5,   -6,   -8,  -10,  -12,  -14,  -16,  -18,  -20,  -22,  -24,  -26,  -28,
     -30,  -32,  -34,  -37,  -39,  -41,  -44,  -46,  -49,  -51,  -54,  -57,  -61,  -66,  -72,  -81,
       1,    2,    4,    6,    8,   10,   12,   14,   16,   19,   21,   23,   26,   28,   31,   33,
      36,   38,   41,   44,   46,   49,   52,   55,   58,   61,   65,   68,   73,   78,   85,   96,
      -1,   -3,   -5,   -7,   -9,  -11,  -13,  -15,  -17,  -20,  -22,  -25,  -27,  -29,  -32,  -35,
     -37,  -40,  -42,  -45,  -48,  -50,  -53,  -56,  -59,  -63,  -66,  -70,  -75,  -81,  -90, -107,
       1,    3,    5,    7,    9,   11,   13,   15,   17,   20,   22,   25,   27,   29,   32,   35,
      37,   40,   42,   45,   48,   50,   53,   56,   59,   63,   66,   70,   75,   81,   90,  107,
      -1,   -2,   -4,   -6,   -8,  -10,  -12,  -14,  -16,  -19,  -21,  -23,  -26,  -28,  -31,  -33,
     -36,  -38,  -41,  -44,  -46,  -49,  -52,  -55,  -58,  -61,  -65,  -68,  -73,  -78,  -85,  -96,
       1,    2,    4,    7,    9,   11,   14,   17,   19,   22,   25,   28,   31,   34,   37,   40,
      43,   46,   49,   52,   55,   58,   62,   65,   69,   73,   77,   81,   87,   93,  101,  115,
      -1,   -3,   -5,   -8,  -10,  -13,  -15,  -18,  -21,  -24,  -26,  -29,  -32,  -35,  -38,  -41,
     -44,  -47,  -50,  -54,  -57,  -60,  -63,  -67,  -71,  -75,  -79,  -84,  -90,  -97, -107, -127,
       1,    3,    5,    8,   10,   13,   15,   18,   21,   24,   26,   29,   32,   35,   38,   41,
      44,   47,   50,   54,   57,   60,   63,   67,   71,   75,   79,   84,   90,   97,  107,  127,
      -1,   -2,   -4,   -7,   -9,  -11,  -14,  -17,  -19,  -22,  -25,  -28,  -31,  -34,  -37,  -40,
     -43,  -46,  -49,  -52,  -55,  -58,  -62,  -65,  -69,  -73,  -77,  -81,  -87,  -93, -101, -115,
       0,    0,    1,    2,    2,    3,    4,    5,    6,    6,    7,    8,    9,   10,   11,   12,
      12,   13,   14,   15,   16,   17,   18,   19,   20,   21,   23,   24,   25,   27,   30,   34,
       0,   -1,   -1,   -2,   -3,   -4,   -4,   -5,   -6,   -7,   -8,   -8,   -9,  -10,  -11,  -12,
     -13,  -14,  -15,  -16,  -17,  -18,  -19,  -20,  -21,  -22,  -23,  -25,  -26,  -29,  -32,  -38,
       0,    1,    1,    2,    3,    4,    4,    5,    6,    7,    8,    8,    9,   10,   11,   12,
      13,   14,   15,   16,   17,   18,   19,   20,   21,   22,   23,   25,   26,   29,   32,   38,
       0,    0,   -1,   -2,   -2,   -3,   -4,   -5,   -6,   -6,   -7,   -8,   -9,  -10,  -11,  -12,
     -12,  -13,  -14,  -15,  -16,  -17,  -18,  -19,  -20,  -21,  -23,  -24,  -25,  -27,  -30,  -34,
       0,    1,    1,    2,    3,    4,    5,    6,    7,    8,    9,   10,   11,   12,   13,   14,
      15,   16,   17,   18,   19,   20,   22,   23,   24,   25,   27,   28,   30,   33,   36,   40,
       0,   -1,   -2,   -2,   -3,   -4,   -5,   -6,   -7,   -8,   -9,  -10,  -11,  -12,  -13,  -14,
     -15,  -16,  -18,  -19,  -20,  -21,  -22,  -23,  -25,  -26,  -28,  -29,  -31,  -34,  -38,  -45,
       0,    1,    2,    2,    3,    4,    5,    6,    7,    8,    9,   10,   11,   12,   13,   14,
      15,   16,   18,   19,   20,   21,   22,   23,   25,   26,   28,   29,   31,   34,   38,   45,
       0,   -1,   -1,   -2,   -3,   -4,   -5,   -6,   -7,   -8,   -9,  -10,  -11,  -12,  -13,  -14,
     -15,  -16,  -17,  -18,  -19,  -20,  -22,  -23,  -24,  -25,  -27,  -28,  -30,  -33,  -36,  -40,
       0,    1,    2,    3,    4,    5,    6,    7,    8,    9,   10,   11,   13,   14,   15,   16,
      18,   19,   20,   22,   23,   24,   26,   27,   29,   30,   32,   34,   36,   39,   42,   48,
       0,   -1,   -2,   -3,   -4,   -5,   -6,   -7,   -8,  -10,  -11,  -12,  -13,  -14,  -16,  -17,
     -18,  -20,  -21,  -22,  -24,  -25,  -26,  -28,  -29,  -31,  -33,  -35,  -37,  -40,  -45,  -53,
       0,    1,    2,    3,    4,    5,    6,    7,    8,   10,   11,   12,   13,   14,   16,   17,
      18,   20,   21,   22,   24,   25,   26,   28,   29,   31,   33,   35,   37,   40,   45,   53,
       0,   -1,   -2,   -3,   -4,   -5,   -6,   -7,   -8,   -9,  -10,  -11,  -13,  -14,  -15,  -16,
     -18,  -19,  -20,  -22,  -23,  -24,  -26,  -27,  -29,  -30,  -32,  -34,  -36,  -39,  -42,  -48,
       0,    1,    2,    3,    4,    5,    7,    8,    9,   11,   12,   14,   15,   17,   18,   20,
      21,   23,   24,   26,   27,   29,   31,   32,   34,   36,   38,   40,   43,   46,   50,   57,
       0,   -1,   -2,   -4,   -5,   -6,   -7,   -9,  -10,  -12,  -13,  -14,  -16,  -17,  -19,  -20,
     -22,  -23,  -25,  -27,  -28,  -30,  -31,  -33,  -35,  -37,  -39,  -42,  -45,  -48,  -53,  -63,
       0,    1,    2,    4,    5,    6,    7,    9,   10,   12,   13,   14,   16,   17,   19,   20,
      22,   23,   25,   27,   28,   30,   31,   33,   35,   37,   39,   42,   45,   48,   53,   63,
       0,   -1,   -2,   -3,   -4,   -5,   -7,   -8,   -9,  -11,  -12,  -14,  -15,  -17,  -18,  -20,
     -21,  -23,  -24,  -26,  -27,  -29,  -31,  -32,  -34,  -36,  -38,  -40,  -43,  -46,  -50,  -57,
       0,    0,    0,    1,    1,    1,    2,    2,    3,    3,    3,    4,    4,    5,    5,    6,
       6,    6,    7,    7,    8,    8,    9,    9,   10,   10,   11,   12,   12,   13,   15,   17,
       0,    0,    0,   -1,   -1,   -2,   -2,   -2,   -3,   -3,   -4,   -4,   -4,   -5,   -5,   -6,
      -6,   -7,   -7,   -8,   -8,   -9,   -9,  -10,  -10,  -11,  -11,  -12,  -13,  -14,  -16,  -19,
       0,    0,    0,    1,    1,    2,    2,    2,    3,    3,    4,    4,    4,    5,    5,    6,
       6,    7,    7,    8,    8,    9,    9,   10,   10,   11,   11,   12,   13,   14,   16,   19,
       0,    0,    0,   -1,   -1,   -1,   -2,   -2,   -3,   -3,   -3,   -4,   -4,   -5,   -5,   -6,
      -6,   -6,   -7,   -7,   -8,   -8,   -9,   -9,  -10,  -10,  -11,  -12,  -12,  -13,  -15,  -17,
       0,    0,    0,    1,    1,    2,    2,    3,    3,    4,    4,    5,    5,    6,    6,    7,
       7,    8,    8,    9,    9,   10,   11,   11,   12,   12,   13,   14,   15,   16,   18,   20,
       0,    0,   -1,   -1,   -1,   -2,   -2,   -3,   -3,   -4,   -4,   -5,   -5,   -6,   -6,   -7,
      -7,   -8,   -9,   -9,  -10,  -10,  -11,  -11,  -12,  -13,  -14,  -14,  -15,  -17,  -19,  -22,
       0,    0,    1,    1,    1,    2,    2,    3,    3,    4,    4,    5,    5,    6,    6,    7,
       7,    8,    9,    9,   10,   10,   11,   11,   12,   13,   14,   14,   15,   17,   19,   22,
       0,    0,    0,   -1,   -1,   -2,   -2,   -3,   -3,   -4,   -4,   -5,   -5,   -6,   -6,   -7,
      -7,   -8,   -8,   -9,   -9,  -10,  -11,  -11,  -12,  -12,  -13,  -14,  -15,  -16,  -18,  -20,
       0,    0,    1,    1,    2,    2,    3,    3,    4,    4,    5,    5,    6,    7,    7,    8,
       9,    9,   10,   11,   11,   12,   13,   13,   14,   15,   16,   17,   18,   19,   21,   24,
       0,    0,   -1,   -1,   -2,   -2,   -3,   -3,   -4,   -5,   -5,   -6,   -6,   -7,   -8,   -8,
      -9,  -10,  -10,  -11,  -12,  -12,  -13,  -14,  -14,  -15,  -16,  -17,  -18,  -20,  -22,  -26,
       0,    0,    1,    1,    2,    2,    3,    3,    4,    5,    5,    6,    6,    7,    8,    8,
       9,   10,   10,   11,   12,   12,   13,   14,   14,   15,   16,   17,   18,   20,   22,   26,
       0,    0,   -1,   -1,   -2,   -2,   -3,   -3,   -4,   -4,   -5,   -5,   -6,   -7,   -7,   -8,
      -9,   -9,  -10,  -11,  -11,  -12,  -13,  -13,  -14,  -15,  -16,  -17,  -18,  -19,  -21,  -24,
       0,    0,    1,    1,    2,    2,    3,    4,    4,    5,    6,    7,    7,    8,    9,   10,
      10,   11,   12,   13,   13,   14,   15,   16,   17,   18,   19,   20,   21,   23,   25,   28,
       0,    0,   -1,   -2,   -2,   -3,   -3,   -4,   -5,   -6,   -6,   -7,   -8,   -8,   -9,  -10,
     -11,  -11,  -12,  -13,  -14,  -15,  -15,  -16,  -17,  -18,  -19,  -21,  -22,  -24,  -26,  -31,
       0,    0,    1,    2,    2,    3,    3,    4,    5,    6,    6,    7,    8,    8,    9,   10,
      11,   11,   12,   13,   14,   15,   15,   16,   17,   18,   19,   21,   22,   24,   26,   31,
       0,    0,   -1,   -1,   -2,   -2,   -3,   -4,   -4,   -5,   -6,   -7,   -7,   -8,   -9,  -10,
     -10,  -11,  -12,  -13,  -13,  -14,  -15,  -16,  -17,  -18,  -19,  -20,  -21,  -23,  -25,  -28,
       0,    0,    0,    0,    0,    0,    1,    1,    1,    1,    1,    2,    2,    2,    2,    3,
       3,    3,    3,    3,    4,    4,    4,    4,    5,    5,    5,    6,    6,    6,    7,    8,
       0,    0,    0,    0,    0,   -1,   -1,   -1,   -1,   -1,   -2,   -2,   -2,   -2,   -2,   -3,
      -3,   -3,   -3,   -4,   -4,   -4,   -4,   -5,   -5,   -5,   -5,   -6,   -6,   -7,   -8,   -9,
       0,    0,    0,    0,    0,    1,    1,    1,    1,    1,    2,    2,    2,    2,    2,    3,
       3,    3,    3,    4,    4,    4,    4,    5,    5,    5,    5,    6,    6,    7,    8,    9,
       0,    0,    0,    0,    0,    0,   -1,   -1,   -1,   -1,   -1,   -2,   -2,   -2,   -2,   -3,
      -3,   -3,   -3,   -3,   -4,   -4,   -4,   -4,   -5,   -5,   -5,   -6,   -6,   -6,   -7,   -8,
       0,    0,    0,    0,    0,    1,    1,    1,    1,    2,    2,    2,    2,    3,    3,    3,
       3,    4,    4,    4,    4,    5,    5,    5,    6,    6,    6,    7,    7,    8,    9,   10,
       0,    0,    0,    0,    0,   -1,   -1,   -1,   -1,   -2,   -2,   -2,   -2,   -3,   -3,   -3,
      -3,   -4,   -4,   -4,   -5,   -5,   -5,   -5,   -6,   -6,   -7,   -7,   -7,   -8,   -9,  -11,
       0,    0,    0,    0,    0,    1,    1,    1,    1,    2,    2,    2,    2,    3,    3,    3,
       3,    4,    4,    4,    5,    5,    5,    5,    6,    6,    7,    7,    7,    8,    9,   11,
       0,    0,    0,    0,    0,   -1,   -1,   -1,   -1,   -2,   -2,   -2,   -2,   -3,   -3,   -3,
      -3,   -4,   -4,   -4,   -4,   -5,   -5,   -5,   -6,   -6,   -6,   -7,   -7,   -8,   -9,  -10,
       0,    0,    0,    0,    1,    1,    1,    1,    2,    2,    2,    2,    3,    3,    3,    4,
       4,    4,    5,    5,    5,    6,    6,    6,    7,    7,    8,    8,    9,    9,   10,   12,
       0,    0,    0,    0,   -1,   -1,   -1,   -1,   -2,   -2,   -2,   -3,   -3,   -3,   -4,   -4,
      -4,   -5,   -5,   -5,   -6,   -6,   -6,   -7,   -7,   -7,   -8,   -8,   -9,  -10,  -11,  -13,
       0,    0,    0,    0,    1,    1,    1,    1,    2,    2,    2,    3,    3,    3,    4,    4,
       4,    5,    5,    5,    6,    6,    6,    7,    7,    7,    8,    8,    9,   10,   11,   13,
       0,    0,    0,    0,   -1,   -1,   -1,   -1,   -2,   -2,   -2,   -2,   -3,   -3,   -3,   -4,
      -4,   -4,   -5,   -5,   -5,   -6,   -6,   -6,   -7,   -7,   -8,   -8,   -9,   -9,  -10,  -12,
       0,    0,    0,    0,    1,    1,    1,    2,    2,    2,    3,    3,    3,    4,    4,    5,
       5,    5,    6,    6,    6,    7,    7,    8,    8,    9,    9,   10,   10,   11,   12,   14,
       0,    0,    0,   -1,   -1,   -1,   -1,   -2,   -2,   -3,   -3,   -3,   -4,   -4,   -4,   -5,
      -5,   -5,   -6,   -6,   -7,   -7,   -7,   -8,   -8,   -9,   -9,  -10,  -11,  -12,  -13,  -15,
       0,    0,    0,    1,    1,    1,    1,    2,    2,    3,    3,    3,    4,    4,    4,    5,
       5,    5,    6,    6,    7,    7,    7,    8,    8,    9,    9,   10,   11,   12,   13,   15,
       0,    0,    0,    0,   -1,   -1,   -1,   -2,   -2,   -2,   -3,   -3,   -3,   -4,   -4,   -5,
      -5,   -5,   -6,   -6,   -6,   -7,   -7,   -8,   -8,   -9,   -9,  -10,  -10,  -11,  -12,  -14,
], dtype=np.int8)
G1_HIGH_U16 = np.array([0x0000, 0x0000, 0x0000, 0x0000, 0x0000, 0x0000, 0x0000, 0x0000, 0x96aa, 0x96aa, 0xa566, 0xa566, 0xaa96, 0x5569, 0x995a, 0x66a5, 0x5af0, 0x69c3, 0x5500, 0x99cc, 0x96c3, 0xa5f0, 0x9933, 0x55ff, 0xcc5a, 0xff69, 0xf066, 0x3caa, 0x3c55, 0xf099, 0x0069, 0x335a, 0x0cc0, 0x0c3f, 0x6556, 0x65a9, 0x596a, 0x5995, 0xcf03, 0xcffc, 0x9a6a, 0x9a95, 0xc030, 0xc0cf, 0xf3fc, 0x0cfc, 0x5659, 0xa959, 0x5630, 0x65fc, 0x3056, 0xfc65, 0xcfa9, 0xfc65, 0x5630, 0x9a03, 0xc09a, 0xf356, 0x9530, 0x5903, 0x653f, 0xa90c, 0xcf6a, 0xfca6, 0x6060, 0x3a3a, 0xf906, 0xa35c, 0x6f6f, 0xcaca, 0x09f6, 0xac53, 0xf6ca, 0xac90, 0x5c60, 0x063a, 0xc5f9, 0x9fa3, 0x90ac, 0xcaf6, 0x3a90, 0x53f9, 0xac06, 0x3a90, 0xf9ac, 0x6f3a, 0x90c5, 0xf9ac, 0xac3a, 0xc553, 0x0960, 0x9ff6, 0x533a, 0x3a53, 0x099f, 0x9f09, 0x6ca0, 0x3605, 0x9c50, 0xc6f5, 0x3605, 0x935f, 0xc6f5, 0x63af, 0xfa0a, 0xa0af, 0x3936, 0x6393, 0x9c93, 0xc636, 0x5faf, 0x050a, 0x3650, 0x5fc6, 0xc950, 0x5f39, 0xa0c6, 0x36af, 0x5fc6, 0x3650, 0xa0fa, 0xc96c, 0x6c36, 0xfa5f, 0x0a50, 0x63c6, 0xc69c, 0x50f5], dtype=np.uint16)
G1_LOW_U16 = np.array([0x0000, 0xaaaa, 0xcccc, 0x6666, 0xf0f0, 0x5a5a, 0x3c3c, 0x9696, 0xff00, 0x55aa, 0x33cc, 0x9966, 0x0ff0, 0xa55a, 0xc33c, 0x6996], dtype=np.uint16)


def words_for_k(k: int) -> int:
    assert k > 0 and k % 128 == 0
    g = k // 128
    return 24 * g + ((g + 3) // 4) * 2


def k_from_words(k_words: int) -> int:
    if k_words < 26:
        raise ValueError(f"invalid k_words={k_words}")
    d = k_words - 26
    q, rem = divmod(d, 98)
    if rem % 24 != 0:
        raise ValueError(f"invalid k_words={k_words}")
    r = rem // 24 + 1
    if r > 4:
        raise ValueError(f"invalid k_words={k_words}")
    return (4 * q + r) * 128


def sm64_signs_f32(k: int, k_offset_g: int = 0) -> np.ndarray:
    base = k_offset_g * 128
    out = np.empty(k, dtype=np.float32)
    mask64 = 0xFFFFFFFFFFFFFFFF
    for j in range(k):
        z = (base + j + 0x9E3779B97F4A7C15) & mask64
        z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & mask64
        z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & mask64
        z ^= z >> 31
        out[j] = -1.0 if (z & 1) else 1.0
    return out


def build_gpu_tables_bytes() -> bytes:
    sm64_words = np.zeros(1024, dtype=np.uint32)
    mask64 = 0xFFFFFFFFFFFFFFFF
    for w in range(1024):
        bits = 0
        for j in range(32):
            z = (w * 32 + j + 0x9E3779B97F4A7C15) & mask64
            z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & mask64
            z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & mask64
            z ^= z >> 31
            if z & 1:
                bits |= 1 << j
        sm64_words[w] = bits
    return (
        BOOK_G1C_SIGNED_I8.tobytes()
        + G1_HIGH_U16.tobytes()
        + G1_LOW_U16.tobytes()
        + bytes(224)
        + sm64_words.tobytes()
    )


def fwht128_f32(x: np.ndarray) -> np.ndarray:
    """Normalized 128-point Walsh-Hadamard transform along last axis (FP32)."""
    orig_shape = x.shape
    a = np.asarray(x, dtype=np.float32).reshape(-1, 128).copy()
    step = 1
    while step < 128:
        a = a.reshape(-1, 128 // (2 * step), 2, step)
        u = a[:, :, 0, :].copy()
        v = a[:, :, 1, :].copy()
        a[:, :, 0, :] = u + v
        a[:, :, 1, :] = u - v
        a = a.reshape(-1, 128)
        step *= 2
    a *= HAD_SCALE
    return a.reshape(orig_shape)


def sm64_fwht128_f32(x: np.ndarray, k_offset_g: int = 0) -> np.ndarray:
    k = x.shape[-1]
    signs = sm64_signs_f32(k, k_offset_g)
    return fwht128_f32(np.asarray(x, dtype=np.float32) * signs)


def bf16_rne_f32(x: np.ndarray) -> np.ndarray:
    u = np.asarray(x, dtype=np.float32).view(np.uint32)
    lsb = (u >> np.uint32(16)) & np.uint32(1)
    u = (u + np.uint32(0x7FFF) + lsb) & np.uint32(0xFFFF0000)
    return u.view(np.float32)


def crelu2_f32(x: np.ndarray) -> np.ndarray:
    xb = bf16_rne_f32(np.maximum(np.asarray(x, dtype=np.float32), np.float32(0.0)))
    y = bf16_rne_f32(np.float32(16.0) * np.tanh(xb / np.float32(16.0)))
    y = np.maximum(y, np.float32(0.0))
    return bf16_rne_f32(y * y)


def ebch128_sub16_mask(code12: int, sub16: int) -> int:
    inv = bin((code12 >> 4) & (8 | sub16)).count("1") & 1
    return int(G1_HIGH_U16[(code12 >> 8) * 8 + sub16]) ^ int(G1_LOW_U16[code12 & 15]) ^ (0xFFFF if inv else 0)


def decode_block128(blk_u32: np.ndarray, meta_u16: int) -> np.ndarray:
    """Decode one 128-weight FAST6-G1 block -> int8[128]."""
    lut_base = (meta_u16 & 15) << 7
    code12 = meta_u16 >> 4
    out = np.empty(128, dtype=np.int8)
    for sub16 in range(8):
        mask16 = ebch128_sub16_mask(code12, sub16)
        h0 = int(blk_u32[sub16 * 2])
        h1 = int(blk_u32[sub16 * 2 + 1])
        l4 = int(blk_u32[16 + sub16])
        for j in range(16):
            hw = h0 if j < 8 else h1
            q4 = (hw >> ((j & 7) * 4)) & 15
            l2 = (l4 >> (j * 2)) & 3
            p = (mask16 >> j) & 1
            out[sub16 * 16 + j] = BOOK_G1C_SIGNED_I8[lut_base | (p << 6) | (l2 << 4) | q4]
    return out


def fast6_g1_dequant_i8(w_i32: np.ndarray) -> np.ndarray:
    """Vectorized bit-exact FAST6-G1 decode -> int8[N, K]."""
    w = np.asarray(w_i32, dtype=np.int32).view(np.uint32)
    n, k_words = w.shape
    k = k_from_words(k_words)
    g = k // 128
    meta_u16 = w[:, 24 * g :].view(np.uint16)[:, :g]  # [N, G]
    blks = w[:, : 24 * g].reshape(n, g, 24)
    # q4: [N, G, 16] u32 -> 128 nibbles [N, G, 8, 16]
    h_u32 = blks[:, :, :16].reshape(n, g, 8, 2)
    shifts4 = np.arange(8, dtype=np.uint32) * 4
    q4_lo = (h_u32[:, :, :, 0:1] >> shifts4) & np.uint32(15)
    q4_hi = (h_u32[:, :, :, 1:2] >> shifts4) & np.uint32(15)
    q4 = np.concatenate([q4_lo, q4_hi], axis=-1)  # [N, G, 8, 16]
    # l2: [N, G, 8] u32 -> 16 pairs [N, G, 8, 16]
    l_u32 = blks[:, :, 16:24]
    shifts2 = np.arange(16, dtype=np.uint32) * 2
    l2 = (l_u32[:, :, :, None] >> shifts2) & np.uint32(3)
    # mask16: [N, G, 8]
    code12 = meta_u16.astype(np.uint32) >> np.uint32(4)
    sub = np.arange(8, dtype=np.uint32)[None, None, :]
    hi = G1_HIGH_U16[(code12[:, :, None] >> np.uint32(8)) * 8 + sub].astype(np.uint32)
    lo = G1_LOW_U16[code12[:, :, None] & np.uint32(15)].astype(np.uint32)
    x = (code12[:, :, None] >> np.uint32(4)) & (np.uint32(8) | sub)
    x = x ^ (x >> np.uint32(2))
    inv = (x ^ (x >> np.uint32(1))) & np.uint32(1)
    mask16 = hi ^ lo ^ (np.uint32(0) - inv)
    p = (mask16[:, :, :, None] >> np.arange(16, dtype=np.uint32)) & np.uint32(1)
    lut_base = (meta_u16.astype(np.uint32) & np.uint32(15))[:, :, None, None] << np.uint32(7)
    idx = lut_base | (p << np.uint32(6)) | (l2 << np.uint32(4)) | q4
    return BOOK_G1C_SIGNED_I8[idx].reshape(n, k)


def fast6_g1_dequant_rows(w_i32: np.ndarray, sc_f32: np.ndarray, inv_rotate: bool = True, k_offset_g: int = 0) -> np.ndarray:
    q_i8 = fast6_g1_dequant_i8(w_i32)
    sc = np.asarray(sc_f32, dtype=np.float32).reshape(-1, 1)
    y = q_i8.astype(np.float32) * sc
    if inv_rotate:
        y = fwht128_f32(y) * sm64_signs_f32(y.shape[1], k_offset_g)
    return y


def fast6_g1_linear(x_f32: np.ndarray, w_i32: np.ndarray, sc_f32: np.ndarray, k_offset_g: int = 0, crelu2: bool = False) -> np.ndarray:
    x_rot = sm64_fwht128_f32(x_f32, k_offset_g)
    q_i8 = fast6_g1_dequant_i8(w_i32)
    sc = np.asarray(sc_f32, dtype=np.float32).reshape(1, -1)
    y = (x_rot.astype(np.float64) @ q_i8.astype(np.float64).T).astype(np.float32) * sc
    if crelu2:
        y = crelu2_f32(y)
    return y


def fast6_g1_quant_x_i8(x_f32: np.ndarray, k_offset_g: int = 0):
    x_rot = sm64_fwht128_f32(x_f32, k_offset_g)
    amax = np.max(np.abs(x_rot), axis=-1)
    xs = np.where(amax > 0.0, np.maximum(amax / np.float32(127.0), np.float32(1e-20)), np.float32(0.0)).astype(np.float32)
    inv_s = np.where(xs > 0.0, np.float32(1.0) / xs, np.float32(0.0))
    xq = np.clip(np.rint(x_rot * inv_s[:, None]), -127.0, 127.0).astype(np.int8)
    return xq, xs


def fast8_dequant_rows(w_i8: np.ndarray, sc_f16: np.ndarray, inv_rotate: bool = True, k_offset_g: int = 0) -> np.ndarray:
    w = np.asarray(w_i8, dtype=np.int8)
    sc = np.asarray(sc_f16, dtype=np.float16).astype(np.float32)  # [K/G, N]
    n, k = w.shape
    kg = sc.shape[0]
    g_sz = k // kg
    y = (w.reshape(n, kg, g_sz).astype(np.float32) * sc.T[:, :, None]).reshape(n, k)
    if inv_rotate:
        y = fwht128_f32(y) * sm64_signs_f32(k, k_offset_g)
    return y


def fast8_linear(x_f32: np.ndarray, w_i8: np.ndarray, sc_f16: np.ndarray, k_offset_g: int = 0) -> np.ndarray:
    x_rot = sm64_fwht128_f32(x_f32, k_offset_g)
    w = np.asarray(w_i8, dtype=np.int8)
    sc = np.asarray(sc_f16, dtype=np.float16).astype(np.float32)  # [K/G, N]
    m, k = x_rot.shape
    kg, n = sc.shape
    g_sz = k // kg
    acc = np.zeros((m, n), dtype=np.float64)
    for g in range(kg):
        xg = x_rot[:, g * g_sz : (g + 1) * g_sz].astype(np.float64)
        wg = w[:, g * g_sz : (g + 1) * g_sz].astype(np.float64)
        acc += (xg @ wg.T) * sc[g : g + 1, :].astype(np.float64)
    return acc.astype(np.float32)


def self_test():
    assert hashlib.sha256(BOOK_G1C_SIGNED_I8.tobytes()).hexdigest()[:12] == "6497cc94227a"
    assert len(build_gpu_tables_bytes()) == 0x1A00
    rng = np.random.default_rng(0x5F61)
    for k in (128, 768, 1536, 3072, 5632):
        kw = words_for_k(k)
        assert k_from_words(kw) == k
    n, k = 16, 256
    kw = words_for_k(k)
    w = rng.integers(-2**31, 2**31 - 1, size=(n, kw), dtype=np.int32)
    sc = rng.uniform(0.001, 0.05, size=(1, n)).astype(np.float32)
    q_vec = fast6_g1_dequant_i8(w)
    g = k // 128
    wu = w.view(np.uint32)
    meta = wu[:, 24 * g :].view(np.uint16)[:, :g]
    for r in range(n):
        for gi in range(g):
            q_ref = decode_block128(wu[r, gi * 24 : (gi + 1) * 24], int(meta[r, gi]))
            assert np.array_equal(q_vec[r, gi * 128 : (gi + 1) * 128], q_ref)
    # Check orthogonality: fast6_g1_linear(x, w, sc) == x @ fast6_g1_dequant_rows(w, sc).T
    x = rng.standard_normal((4, k)).astype(np.float32)
    y_rot = fast6_g1_linear(x, w, sc)
    w_dense = fast6_g1_dequant_rows(w, sc, inv_rotate=True)
    y_dense = x @ w_dense.T
    rel = np.linalg.norm(y_rot - y_dense) / np.linalg.norm(y_dense)
    assert rel < 1e-5, f"rel={rel}"
    print(f"fast_dense_oracle self_test OK (rel={rel:.2e}, table_bytes={len(build_gpu_tables_bytes())})")


if __name__ == "__main__":
    self_test()
