# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""One-pass head for 17..96 rows, both images and weight layouts, against an exact reference. CPU only."""
import ctypes as ct
import tempfile
import unittest
import numpy as np

from test_head_cpu import D, V, Head, build, keys
from test_index_q_cpu import pack_bf

GROUPS = V // 64


def tile(block):
    """[64, 5120] rows to the documented [8 waves][20 steps][4 tiles][2 halves][32 lanes][8]."""
    b = block.reshape(4, 16, 20, 8, 2, 2, 8)          # tile, column, step, wave, lane half, load half, element
    return b.transpose(3, 2, 0, 5, 4, 1, 6).reshape(-1)


class Head96Check(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.libs = {}
        for most in (48, 96):
            for tiled in (False, True):
                for greedy in (True, False):
                    flags = ['-DDS_HEAD96', f'-DDS_RT={most // 16}'] + ['-DDS_TILED'] * tiled + ['-DDS_GREEDY'] * greedy
                    lib = build(tmp.name, f'head96_{most}_{tiled}_{greedy}', 'head_cpu.cpp', flags)
                    lib.simulate_head.argtypes = [ct.POINTER(Head), ct.c_void_p, ct.c_uint]
                    lib.simulate_head.restype = None
                    cls.libs[most, tiled, greedy] = lib
        cls.raw = np.zeros(V * D + 16, np.uint16)     # only the selected groups are touched
        i = (-cls.raw.ctypes.data % 32) // 2
        cls.w = cls.raw[i:i + V * D]

    def check(self, m, tiled, tied=False):
        most = 48 if m <= 48 else 96
        rng = np.random.default_rng(m)
        x = rng.integers(-8, 9, (m, D)).astype(np.float32) / 8
        xb = pack_bf(x)
        groups = np.array([GROUPS - 1, 0, 227], np.uint32)
        output = np.full((m + 2, V), -1.e6, np.float32)
        expected = output.copy()
        peaks = []
        for g in groups:
            w = rng.integers(-8, 9, (64, D)).astype(np.float32) / 16
            if tied:
                w[:] = w[0] * (rng.integers(0, 2, (64, 1)))
            ref = x @ w.T
            expected[1:-1, 64 * g:64 * g + 64] = ref
            block = pack_bf(w).reshape(64, D)
            self.w[64 * g * D:64 * (g + 1) * D] = tile(block) if tiled else block.reshape(-1)
            peaks.append(keys(ref, np.arange(64 * g, 64 * g + 64) + m % 4 * V))
        want = np.concatenate(peaks, axis=1).max(axis=1)
        p = Head(xb.ctypes.data, self.w.ctypes.data, output[1:].ctypes.data, m, 0)
        self.libs[most, tiled, False].simulate_head(p, groups.ctypes.data, len(groups))
        np.testing.assert_array_equal(output, expected)
        for order in (groups, groups[::-1].copy()):
            top = np.zeros(m + 2, np.uint64)
            top[0] = top[-1] = 211
            top[1:-1:2] = keys(np.float32(1e9), np.uint32(1))    # a larger key must survive
            floor = top[1:-1].copy()
            p = Head(xb.ctypes.data, self.w.ctypes.data, top[1:].ctypes.data, m, m % 4)
            self.libs[most, tiled, True].simulate_head(p, order.ctypes.data, len(order))
            np.testing.assert_array_equal(top[1:-1], np.maximum(floor, want))
            np.testing.assert_array_equal(top[[0, -1]], [211, 211])

    def test_shapes(self):
        for tiled in (False, True):
            for m in (17, 30, 35, 42, 47, 48, 49, 54, 65, 80, 95, 96):
                self.check(m, tiled)
            self.check(42, tiled, True)
            self.check(96, tiled, True)

    def test_invalid(self):
        for (most, _, greedy), lib in self.libs.items():
            for rows, rank, group in [(0, 0, 0), (most + 1, 0, 0), (6, 0, GROUPS)] + [(6, 4, 0)] * greedy:
                lib.simulate_head(Head(None, None, None, rows, rank), ct.byref(ct.c_uint(group)), 1)


if __name__ == '__main__':
    unittest.main()
