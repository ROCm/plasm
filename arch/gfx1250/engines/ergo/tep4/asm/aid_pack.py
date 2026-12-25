# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""AID-aware W layout of the hand-written MoE GEMMs (gen_moe_ksp.py AID=1): see README "AID-aware W layout and item
mapping".

Input: the plain packed layout [E][N/32][K/128] of 2176-B units (moe_ksp_test.pack). Expert e is homed on AID e & 1.
On MI450 a 16 KiB granule at byte offset o of the buffer lives on AID o14 ^ o17 ^ o20 ^ o23 ^ o26 ^ phase (phase:
constant per 32 MiB chunk, set by the physical placement). For each pair of experts (2m, 2m+1) and 128-column block nb there are NSETS 128 KiB
blocks; a block holds two halves (4 granules each: the odd / even 16 KiB granules, o14), half p = home ^ parity(o17 ^ o20 ^ o23 ^ o26 of the block offset), so
expert 2m gets the half homed on AID 0 and 2m+1 the half homed on AID 1. A half is 4 granules at 32 KiB (o15 / o16
are not in the hash, o14 = p), granule r = n32 row r of the block, 7 unit slots each (7 * 2176 B <= 16 KiB).
Wave w (K quarter w, LNS steps): full sets w*LF + i hold steps 7i .. 7i+6; the LR remaining steps go to slot
(w % LQ) * LR of tail set 4*LF + w // LQ. Up (K 8192): 16 steps a wave -> 2 full + 2 shared tail sets per wave
group = 10 sets; down (K 4096): 8 steps -> 1 full set + 1 tail set shared by 4 waves = 5 sets.
Footprint for 64 experts: 1.34 GB per GEMM (plain: 1.14 GB); bytes read per item are unchanged.
The buffer must be 2 MiB aligned (krun: any allocation >= 2 MiB is). The packing assumes phase 0 in every 32 MiB
chunk; on the device, iod_probe.hip measures the real phase (kernarg wphase) and iod_swap swaps the two halves of
the blocks of phase-1 chunks (o14) before the first GEMM.
"""

import numpy as np

UNIT, BN = 2176, 128


def geom(k):
    """(steps a wave, full sets a wave, tail steps a wave, waves a tail set, sets a block pair)."""
    lns = (k // 4) // 128
    lf, lr = lns // 7, lns % 7
    lq = 7 // lr if lr else 4
    nsets = 4 * lf + ((-(-4 // lq)) if lr else 0)
    return lns, lf, lr, lq, nsets


def unit_offsets(E, n, k):
    """Byte offset of every unit [E, n/32, k/128] in the AID-aware buffer, and the buffer size."""
    lns, lf, lr, lq, nsets = geom(k)
    nb_n, kc = n // BN, k // 128
    e = np.arange(E).reshape(E, 1, 1, 1)
    nb = np.arange(nb_n).reshape(1, nb_n, 1, 1)
    r = np.arange(4).reshape(1, 1, 4, 1)
    kk = np.arange(kc).reshape(1, 1, 1, kc)
    w, j = kk // lns, kk % lns
    full = j < 7 * lf
    sidx = np.where(full, w * lf + j // 7, 4 * lf + w // lq)
    slot = np.where(full, j % 7, (w % lq) * lr + (j - 7 * lf))
    blk = np.broadcast_to(((e // 2) * nb_n + nb) * nsets + sidx, (E, nb_n, 4, kc)).astype(np.int64) << 17
    m = blk & 0x4920000
    par = ((m >> 17) ^ (m >> 20) ^ (m >> 23) ^ (m >> 26)) & 1
    off = blk + ((e & 1) ^ par) * 16384 + r * 32768 + slot * UNIT
    return off, ((E + 1) // 2) * nb_n * nsets << 17


def aid_pack(wp):
    """wp: plain packed [E, n/32, k/128, 2176] uint8 -> AID-aware buffer (uint8, 1-D, unused bytes 0)."""
    E, n32, kc, u = wp.shape
    assert u == UNIT
    off, size = unit_offsets(E, n32 * 32, kc * 128)
    dst = np.zeros(size, np.uint8)
    src = wp.reshape(E, n32 // 4, 4, kc, UNIT)
    ar = np.arange(UNIT)
    for ei in range(E):
        dst[(off[ei].reshape(-1, 1) + ar).reshape(-1)] = src[ei].reshape(-1)
    return dst


if __name__ == "__main__":  # self-check: offsets unique, units inside one granule, every unit homed on AID e & 1
    for n, k in ((4096, 8192), (8192, 4096)):
        off, size = unit_offsets(64, n, k)
        o = off.reshape(-1)
        assert len(np.unique(o)) == o.size and o.max() + UNIT <= size
        assert ((o % 16384) + UNIT <= 16384).all()
        home = ((o >> 14) ^ (o >> 17) ^ (o >> 20) ^ (o >> 23) ^ (o >> 26)) & 1
        assert (home == np.broadcast_to(np.arange(64).reshape(-1, 1, 1, 1) & 1, off.shape).reshape(-1)).all()
        print(f"n {n} k {k}: geom {geom(k)}, {o.size} units, {size / 1e9:.3f} GB, homes OK")
