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


# ---------------------------------------------------------------------------------------------------------------
# Split layout (gen_moe_ksp.py SX=1 / gen_moe_pf.py --sx, packer mode 2): no padding, W and WS in separate regions of
# one 2 MiB-aligned buffer [W region | WS region], both AID-aware with the same 128 KiB block / o14-half convention
# as above (so iod_swap over the whole buffer fixes both). Indexed by AID-layout position p (pair m = p >> 1, home
# h = p & 1; the serve loader puts local expert e at p = ((e & 31) << 1) | (e >> 5)). par(o) = parity(o & 0x4920000).
#   W (2048 B a (n32 row R = 4 nb + r, kc)): blk = ((m * N/128 + nb) * K/1024 + kc / 8) << 17,
#       w_off = blk + (h ^ par(blk)) << 14 + r << 15 + (kc % 8) << 11
#     (a granule = 8 consecutive k128 steps of one n32 row; a ksp wave's K quarter = K/4096 whole blocks)
#   WS (128 B a (R, kc), n32k4): stream offset s = R * K + kc * 128 inside the expert's N*K/32 B, cut into 16 KiB
#     granules G = s >> 14: blk = WSR + (m * N*K/2^21 + G / 4) << 17,
#       ws_off = blk + (h ^ par(blk)) << 14 + (G % 4) << 15 + (s & 16383)
#   WSR = W region size E*N*K/2 rounded up to 2 MiB (2^30 for the Ergo shapes); size = WSR + E*N*K/32.
# Requires E even, N % 128 == 0, K % 4096 == 0.
W_UNIT, S_UNIT = 2048, 128


def _par(o):
    m = o & 0x4920000
    return ((m >> 17) ^ (m >> 20) ^ (m >> 23) ^ (m >> 26)) & 1


def sx_geom(E, n, k):
    """(W region bytes, WS region offset WSR, WS region bytes, buffer size)."""
    assert E % 2 == 0 and n % 128 == 0 and k % 4096 == 0
    wb = E * n * k // 2
    wsr = -(-wb // (2 << 20)) * (2 << 20)
    return wb, wsr, E * n * k // 32, wsr + E * n * k // 32


def sx_offsets(E, n, k):
    """(w_off, ws_off) [E, n/32, k/128] int64 byte offsets (AID-layout position p, n32 row, kc), and the buffer size."""
    _, wsr, _, size = sx_geom(E, n, k)
    nb_n, kc_n = n // 128, k // 128
    p = np.arange(E).reshape(E, 1, 1)
    R = np.arange(n // 32).reshape(1, -1, 1)
    kc = np.arange(kc_n).reshape(1, 1, -1)
    m, h, nb, r = p >> 1, p & 1, R >> 2, R & 3
    blk = (((m * nb_n + nb) * (kc_n // 8) + (kc >> 3)) << 17).astype(np.int64)
    w_off = blk + ((h ^ _par(blk)) << 14) + (r << 15) + ((kc & 7) << 11)
    s = R * k + kc * 128
    G = s >> 14
    blk = (wsr + ((m * (n * k >> 21) + (G >> 2)) << 17)).astype(np.int64)
    ws_off = blk + ((h ^ _par(blk)) << 14) + ((G & 3) << 15) + (s & 16383)
    return np.broadcast_to(w_off, (E, n // 32, kc_n)), np.broadcast_to(ws_off, (E, n // 32, kc_n)), size


def sx_pack(wp):
    """wp: plain packed [E, n/32, k/128, 2176] uint8 (index = AID-layout position) -> split buffer (uint8, 1-D)."""
    E, n32, kc, u = wp.shape
    assert u == UNIT
    w_off, ws_off, size = sx_offsets(E, n32 * 32, kc * 128)
    dst = np.zeros(size, np.uint8)
    aw, asc = np.arange(W_UNIT), np.arange(S_UNIT)
    for ei in range(E):
        dst[(w_off[ei].reshape(-1, 1) + aw).reshape(-1)] = wp[ei, :, :, :W_UNIT].reshape(-1)
        dst[(ws_off[ei].reshape(-1, 1) + asc).reshape(-1)] = wp[ei, :, :, W_UNIT:].reshape(-1)
    return dst


def sx_selfcheck():
    for n, k in ((4096, 8192), (8192, 4096)):
        wb, wsr, sb, size = sx_geom(64, n, k)
        w_off, ws_off, sz = sx_offsets(64, n, k)
        assert sz == size == wsr + sb
        home = np.broadcast_to(np.arange(64).reshape(-1, 1, 1) & 1, w_off.shape).reshape(-1)
        cover = np.zeros(size >> 7, np.int32)  # 128-B lines
        for off, unit in ((w_off, W_UNIT), (ws_off, S_UNIT)):
            o = off.reshape(-1)
            assert (o % unit == 0).all() and ((o % 16384) + unit <= 16384).all()  # aligned, inside one granule
            g = o >> 14
            assert (((g ^ (g >> 3) ^ (g >> 6) ^ (g >> 9) ^ (g >> 12)) & 1) == home).all(), "home AID (phase 0)"
            np.add.at(cover, (o.reshape(-1, 1) + np.arange(0, unit, 128)).reshape(-1) >> 7, 1)
        assert (w_off < wb).all() and (ws_off >= wsr).all() and (ws_off < size).all()
        assert (cover[: wb >> 7] == 1).all() and (cover[wsr >> 7 :] == 1).all(), "every byte exactly once"
        print(f"split n {n} k {k}: W {wb} B, WS region at {wsr} ({sb} B), buffer {size} B ({size / 1e9:.4f} GB): "
              f"unique, granule-aligned, every byte homed on its expert's AID, no gaps")


# ---------------------------------------------------------------------------------------------------------------
# Column-split layout (track_cs: gen_moe_ksp.py SX=1 CS=1 / gen_moe_pf.py --sx --cs, packer mode 3). Same buffer
# [W region | WS region] (same size, same 2 MiB WSR, zero padding) and the same 128 KiB block / o14 half / 32 MiB phase
# convention as the split layout, but every expert's columns are split over both AIDs: 128-column block nb (n32 rows
# 4 nb .. 4 nb + 3) is homed on AID h = (nb >> 1) & 1 (runs of 256 columns alternate, so a pf 256-column tile is on one
# AID). No expert permutation: position = local expert e. It is the split layout of 2E virtual experts of N/2 columns:
# virtual position 2e + h, pair m = e, virtual block nb' = ((nb >> 2) << 1) | (nb & 1), virtual n32 row R' = 4 nb' + r:
#   W:  blk = ((e * N/256 + nb') * K/1024 + kc / 8) << 17,
#       w_off = blk + (h ^ par(blk)) << 14 + r << 15 + (kc % 8) << 11
#   WS: s = R' * K + kc * 128 (inside the virtual expert's N*K/64 B), G = s >> 14,
#       blk = WSR + (e * N*K/2^22 + G / 4) << 17, ws_off = blk + (h ^ par(blk)) << 14 + (G % 4) << 15 + (s & 16383)
# Requires N % 512 == 0, K % 4096 == 0.


def cs_offsets(E, n, k):
    """(w_off, ws_off) [E, n/32, k/128] int64 byte offsets (local expert e, n32 row, kc), and the buffer size."""
    assert n % 512 == 0
    _, wsr, _, size = sx_geom(E, n, k)
    nbv, kc_n = n // 256, k // 128
    e = np.arange(E).reshape(E, 1, 1).astype(np.int64)
    R = np.arange(n // 32).reshape(1, -1, 1)
    kc = np.arange(kc_n).reshape(1, 1, -1)
    nb, r = R >> 2, R & 3
    h = (nb >> 1) & 1
    nbp = ((nb >> 2) << 1) | (nb & 1)
    blk = (((e * nbv + nbp) * (kc_n // 8) + (kc >> 3)) << 17).astype(np.int64)
    w_off = blk + ((h ^ _par(blk)) << 14) + (r << 15) + ((kc & 7) << 11)
    s = (4 * nbp + r) * k + kc * 128
    G = s >> 14
    blk = (wsr + ((e * (n * k >> 22) + (G >> 2)) << 17)).astype(np.int64)
    ws_off = blk + ((h ^ _par(blk)) << 14) + ((G & 3) << 15) + (s & 16383)
    return np.broadcast_to(w_off, (E, n // 32, kc_n)), np.broadcast_to(ws_off, (E, n // 32, kc_n)), size


def cs_home(E, n):
    """home AID [E, n/32, 1] of every (e, n32 row): (nb >> 1) & 1."""
    R = np.arange(n // 32).reshape(1, -1, 1)
    return np.broadcast_to(((R >> 2) >> 1) & 1, (E, n // 32, 1))


def cs_virtual(wp):
    """plain packed [E, n/32, k/128, 2176] -> [2E, n/64, k/128, 2176]: virtual expert 2e + h = the n32 rows of expert e
    whose 128-column block has (nb >> 1) & 1 == h, in order (cs_pack(wp) == sx_pack(cs_virtual(wp)))."""
    E, n32, kc, u = wp.shape
    v = wp.reshape(E, n32 // 16, 2, 2, 4, kc, u)  # [e][nb >> 2][h][nb & 1][r]
    return np.ascontiguousarray(v.transpose(0, 2, 1, 3, 4, 5, 6)).reshape(2 * E, n32 // 2, kc, u)


def cs_pack(wp):
    """wp: plain packed [E, n/32, k/128, 2176] uint8 (index = local expert, no permutation) -> column-split buffer."""
    E, n32, kc, u = wp.shape
    assert u == UNIT
    w_off, ws_off, size = cs_offsets(E, n32 * 32, kc * 128)
    dst = np.zeros(size, np.uint8)
    aw, asc = np.arange(W_UNIT), np.arange(S_UNIT)
    for ei in range(E):
        dst[(w_off[ei].reshape(-1, 1) + aw).reshape(-1)] = wp[ei, :, :, :W_UNIT].reshape(-1)
        dst[(ws_off[ei].reshape(-1, 1) + asc).reshape(-1)] = wp[ei, :, :, W_UNIT:].reshape(-1)
    return dst


def cs_items(n_tiles, nblk, G=256):
    """workgroup_items of the CS kernels (ksp: G persistent WGs, nblk 128-column blocks): {(AID, rank): [(tile, nb)]},
    as gen_moe_ksp.py CS=1 walks them (AID a, rank r: i = r, r + G/2, ..., tile i % n, block = (i / n)-th of the AID)."""
    out = {}
    for a in (0, 1):
        blocks = [nb for nb in range(nblk) if (nb >> 1) & 1 == a]
        for r in range(G // 2):
            out[(a, r)] = [(i % n_tiles, blocks[i // n_tiles]) for i in range(r, n_tiles * nblk // 2, G // 2)]
    return out


def cs_selfcheck():
    for n, k in ((4096, 8192), (8192, 4096)):
        wb, wsr, sb, size = sx_geom(64, n, k)
        w_off, ws_off, sz = cs_offsets(64, n, k)
        assert sz == size == wsr + sb
        home = np.broadcast_to(cs_home(64, n), w_off.shape).reshape(-1)
        cover = np.zeros(size >> 7, np.int32)  # 128-B lines
        for off, unit in ((w_off, W_UNIT), (ws_off, S_UNIT)):
            o = off.reshape(-1)
            assert (o % unit == 0).all() and ((o % 16384) + unit <= 16384).all()  # aligned, inside one granule
            g = o >> 14
            assert (((g ^ (g >> 3) ^ (g >> 6) ^ (g >> 9) ^ (g >> 12)) & 1) == home).all(), "home AID (phase 0)"
            np.add.at(cover, (o.reshape(-1, 1) + np.arange(0, unit, 128)).reshape(-1) >> 7, 1)
        assert (w_off < wb).all() and (ws_off >= wsr).all() and (ws_off < size).all()
        assert (cover[: wb >> 7] == 1).all() and (cover[wsr >> 7 :] == 1).all(), "every byte exactly once"
        # TDM / async access pattern unchanged: a ksp wave step = 4 rows of one block at 32 KiB stride, a pf wave step
        # = 2 rows at 32 KiB; 8 consecutive kc in one granule; the 4 rows' WS of one kc in one 16 KiB granule run
        w4 = w_off.reshape(64, n // 128, 4, k // 128)
        assert (np.diff(w4, axis=2) == 32768).all() and (np.diff(w4.reshape(64, n // 128, 4, k // 1024, 8), axis=4) == 2048).all()
        # virtual-expert identity with the split layout
        wv, wsv, _ = sx_offsets(128, n // 2, k)
        R = np.arange(n // 32)
        nb, r = R >> 2, R & 3
        vp = (2 * np.arange(64)[:, None] + ((nb >> 1) & 1)[None, :])  # [e, R]
        vR = 4 * (((nb >> 2) << 1) | (nb & 1)) + r
        assert (wv[vp, vR[None, :]] == w_off).all() and (wsv[vp, vR[None, :]] == ws_off).all()
        print(f"column split n {n} k {k}: buffer {size} B (= split), unique, granule-aligned, every byte of block nb "
              f"homed on AID (nb >> 1) & 1, no gaps, TDM row stride 32 KiB, == sx_offsets of 128 virtual experts of {n // 2}")
    for n, k in ((4096, 8192), (8192, 4096)):  # cs_pack == sx_pack of the virtual experts (bytes, E = 2)
        wp = np.random.default_rng(0).integers(0, 256, (2, n // 32, k // 128, UNIT), dtype=np.uint8)
        assert np.array_equal(cs_pack(wp), sx_pack(cs_virtual(wp)))
    # item mapping: every (tile, nb) exactly once, per-AID counts equal, every item local, for any tile count
    for nblk in (32, 64):
        for nt in list(range(1, 40)) + [64, 82, 163, 200]:
            it = cs_items(nt, nblk)
            allv = [x for v in it.values() for x in v]
            assert sorted(allv) == [(t, b) for t in range(nt) for b in range(nblk)]
            for a in (0, 1):
                assert sum(len(v) for (aa, _), v in it.items() if aa == a) == nt * nblk // 2
                assert all((b >> 1) & 1 == a for (aa, _), v in it.items() if aa == a for _, b in v)
    # pf: WG rank r of AID a -> tile r / (NPID/2), pid_n 2 (r % (NPID/2)) + a (grid = max_tiles * NPID)
    for npid in (16, 32):
        for nt in (1, 7, 64, 163):
            got = sorted((r // (npid // 2), 2 * (r % (npid // 2)) + a) for a in (0, 1) for r in range(nt * npid // 2))
            assert got == [(t, p) for t in range(nt) for p in range(npid)]
    print("column split items: each (tile, block) once, per-AID counts equal, all local (ksp 32 / 64 blocks, pf 16 / 32 tiles)")


if __name__ == "__main__":  # self-check: offsets unique, units inside one granule, every unit homed on AID e & 1
    sx_selfcheck()
    cs_selfcheck()
    for n, k in ((4096, 8192), (8192, 4096)):
        off, size = unit_offsets(64, n, k)
        o = off.reshape(-1)
        assert len(np.unique(o)) == o.size and o.max() + UNIT <= size
        assert ((o % 16384) + UNIT <= 16384).all()
        home = ((o >> 14) ^ (o >> 17) ^ (o >> 20) ^ (o >> 23) ^ (o >> 26)) & 1
        assert (home == np.broadcast_to(np.arange(64).reshape(-1, 1, 1, 1) & 1, off.shape).reshape(-1)).all()
        print(f"n {n} k {k}: geom {geom(k)}, {o.size} units, {size / 1e9:.3f} GB, homes OK")
