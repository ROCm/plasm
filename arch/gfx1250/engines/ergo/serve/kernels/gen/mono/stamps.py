# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""stamps.py: time stamps inside the monokernel (build.py --stamps, test images only).

A record of 128 B a wave lies in the free end of the slab: WS + BASE + ((seq & 31) << 19 | CU << 11 | loader << 10 | wave << 7), 32 x u32:
  0 'MST1'  1 (seq & 31) << 20 | CU << 4 | wave 0..15  2,3 REALTIME at begin  4 cycles at begin  5,6 REALTIME at end  7 cycles at end
  8 + n     cycles behind phase n
Every stamp is one posted store from lane 0; T[2], T[3] and the scratch of the macros are used."""
import os

from . import regs as R
from .asm import S

BASE = 0x0EC00000
T = R.T
CYC, P = S(T[12], 2), S(T[16], 2)


def _addr(a, ldr):
    """EXEC = lane 0, P = base, VS[0] = offset of the record; ldr: 0, 1 or the SGPR that holds it"""
    a.i(f"s_and_b32 {T[14]}, {R.SEQ}, 31")
    a.i(f"s_lshl_b32 {T[14]}, {T[14]}, 8")
    a.i(f"s_or_b32 {T[14]}, {T[14]}, {R.C}")
    a.i(f"s_lshl_b32 {T[14]}, {T[14]}, 1")
    a.i(f"s_or_b32 {T[14]}, {T[14]}, {ldr}")
    a.i(f"s_lshl_b32 {T[14]}, {T[14]}, 3")
    a.i(f"s_or_b32 {T[14]}, {T[14]}, {R.W}")
    a.i(f"s_lshl_b32 {T[15]}, {T[14]}, 7")
    a.add64(P, R.WS, BASE)
    a.exec_(1)
    a.i(f"v_mov_b32_e32 {R.VS[0]}, {T[15]}")


def _put(a, i, x):
    a.i(f"v_mov_b32_e32 {R.VS[1]}, {x}")
    a.store(R.VS[0], R.VS[1], P, 4 * i)


def begin(a, cfg, role):
    if not cfg.stamps:
        return
    a.i(f"s_get_shader_cycles_u64 {CYC}")
    _addr(a, role)
    _put(a, 0, "0x3154534d")
    _put(a, 1, T[14])
    _put(a, 2, T[2])
    _put(a, 3, T[3])
    _put(a, 4, CYC[0])
    a.exec_()


SUB = os.environ.get("MONO_SUB", "")                                # "top8": ids 18..23 are used inside top-8, not in P6 and P14


def sub(a, cfg, group, n, ldr=0):
    """a mark inside `group`, only in builds with MONO_SUB=group; ldr=1: in a loader wave"""
    if SUB == group:
        mark(a, cfg, n, True, ldr)


def mark(a, cfg, n, own=False, ldr=0):
    if not cfg.stamps or (SUB and n >= 18 and not own):
        return
    a.i(f"s_get_shader_cycles_u64 {CYC}")
    _addr(a, ldr)
    _put(a, 8 + n, CYC[0])
    a.exec_()


def end(a, cfg, ldr):
    if not cfg.stamps:
        return
    for w in ("tensor", "load", "store", "ds"):
        a.wait0(w)
    a.i(f"s_get_shader_cycles_u64 {CYC}")
    a.i(f"s_sendmsg_rtn_b64 {S(T[2], 2)}, sendmsg(MSG_RTN_GET_REALTIME)")
    a.wait0("km")
    _addr(a, ldr)
    _put(a, 5, T[2])
    _put(a, 6, T[3])
    _put(a, 7, CYC[0])
    a.exec_()
