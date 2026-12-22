#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""gen_attn_swa_fused.py: k_cb_attn_swa_fused_pN_ergo, sliding-window attention of a small step in one dispatch.

Usage: gen_attn_swa_fused.py <out.asm> <N: key pages a split, 4 or 6>

Replaces k_cb_attn_bf16kvw_q8_ergo with split KV and k_cb_gqa_splitkv_merge_bf16_ergo; the math is theirs: BF16 queries, keys,
values and probabilities, f32 sums, softmax a key split, splits merged with weights 2^(m - max m), BF16 output.

Launch: block 32 (one wave), grid n_tiles * 2 * NWV workgroups, no LDS. Kernarg, 96 bytes (fields shared with the q8 kernel
keep its offsets):
  +0x00 u64 out           bf16 [M, 16, 128]
  +0x08 u64 partials      scratch, n_tiles * 2 * PB bytes
  +0x10 u64 q_rot         f32 [M, 16, 128]
  +0x18 u64 k_pool, +0x20 u64 v_pool     bf16 [pages, 16, 2, 128]
  +0x28 u64 counters      n_tiles * 2 * 128 bytes: zero before the first dispatch, then used by nothing else
  +0x38 u64 block_table   u32 [reqs, max_pages_req]
  +0x40 u64 tiles         {tok_offset, seq_pos, req_slot, tile_m <= 8} [n_tiles]
  +0x4C u32 max_pages_req
  +0x50 u32 window        1..512

Method: the 64 rows (8 tokens x 8 heads) and up to 34 key pages of a (tile, kv head) are cut into NH row halves and NS key splits
of CP pages, a wave each. A wave loads its keys, values and queries straight into VGPRs, all at once, and stores f32 partial
sums. When all waves of the (tile, kv head) have done so (arrive()), they share its rows: merge, BF16, output.
"""
import os
import sys

OUT = sys.argv[1]
CP = int(sys.argv[2])                        # pages a key split (even)
NS = -(-34 // CP)                            # key splits
NH = 2                                       # row halves of the tile
POLLS = int(os.environ.get("AF_POLLS", "4000"))
PROF = int(os.environ.get("AF_PROF", "0"))   # 1: 100 MHz time stamps of every wave to counters + 512 KiB + wave * 64
NB = 4 // NH                                 # 16-row blocks a wave
NWV = NS * NH                                # waves a (tile, kv head)
RMAX = -(-64 // NWV)                         # rows a wave merges
OB = NS * 32768                              # partial sums a (tile, kv head); then (m, l): 128 bytes a row
PB = OB + 8192
assert NS * CP >= 34 and NWV <= 48 and CP % 2 == 0 and NS <= 17
MLS = 8 * NS if NS <= 16 else 136            # (m, l) bytes a row
PB = OB + 64 * MLS

S_OUT, S_PART, S_Q, S_K, S_V, S_CNTB, S_BT, S_TILES, S_MPR, S_WIN = 4, 6, 8, 10, 12, 14, 18, 20, 23, 24
S_PAIR, S_W, S_SPLIT, S_HALF, S_KVH, S_NC = 28, 29, 30, 31, 32, 33
S_TOK0, S_POS0, S_SLOT, S_TILEM = 36, 37, 38, 39
S_LOPG, S_HIPG, S_PG0, S_KEY0 = 40, 41, 42, 43
T0, T1, T2, T3, T4, T5 = 44, 45, 46, 47, 48, 49
S_ST, S_OLD, S_TODO, S_CNT, S_MASK = 50, 52, 54, 56, 57
S_PB, S_A = 58, 60
S_XL, S_XH, S_C, S_NEG, S_NINF = 62, 63, 64, 65, 66
S_KP, S_VP = 68, 68 + 2 * CP                  # page bases: 2 CP each
S_PID = S_VP + CP                            # page ids (overwritten as the bases are formed)
S_ROW, S_ML = 100, 102
assert S_VP + 2 * CP <= S_ROW

V_L, V_R, V_H, V_KA, V_VA, V_L16, V_L8, V_Z = 0, 1, 2, 3, 4, 5, 6, 7
V_QA = [8, 9, 10, 11]                        # query address of row block b, then its partial address
V_C, V_NM, V_T = 12, 14, 16                  # C_ATT, scratch 16..63
V_M = [64, 65, 66, 67]
V_LS = [68, 69, 70, 71]
V_LO, V_HI = 22, 23
K0 = 128
V0 = K0 + 32 * CP
Q0 = V0 + 32 * CP
S0 = Q0 + 64 * NB
O0 = S0 + 8 * CP * NB
VG = O0 + 64 * NB
assert VG <= 1024 and K0 + RMAX * NS * 6 <= 1024


def KR(p, w): return K0 + 32 * p + 8 * w
def VR(g, d): return V0 + 64 * g + 8 * d
def QR(b, w): return Q0 + 64 * b + 8 * w
def SR(b, p): return S0 + 8 * CP * b + 8 * p
def OR(b, d): return O0 + 64 * b + 8 * d


out, cur = [], 0


def e(s=""):
    out.append(s)


def need(dst=None, s0=None, s1=None, s2=None):
    global cur
    mask = val = 0
    for sh, r in ((0, s0), (2, s1), (4, s2), (6, dst)):
        if r is not None:
            mask |= 3 << sh
            val |= (r >> 8) << sh
    if (cur & mask) != val:
        new = (cur & ~mask) | val
        e(f"    G1250_S_SET_VGPR_MSB 0x{(cur << 8) | new:x}")
        cur = new


def mode0():
    global cur
    if cur:
        e(f"    G1250_S_SET_VGPR_MSB 0x{cur << 8:x}")
        cur = 0


def label(n):
    mode0()
    e(f"{n}:")


def br(s):
    mode0()
    e(f"    {s}")


def lo(r): return r & 255


VA, VS = "    G1250_S_WAIT_ALU 0x0f9f", "    G1250_S_WAIT_ALU 0xff83"


def vop3p(op, vd, a, b, c=None, mods=0x1A000000, hi=0x4000):
    need(vd, a, b, c)
    w1 = mods | (256 + lo(a)) | ((256 + lo(b)) << 9) | ((256 + lo(c)) << 18 if c is not None else 0)
    e(f"    dd 0x{op | hi | lo(vd):08x}, 0x{w1:08x}")


def pk_add(vd, a, b): vop3p(0xCC290000, vd, a, b)
def pk_fma_scale_shift(vd, s1, vec, s2): vop3p(0xCC1F0000, vd, s1, vec, s2, mods=0x10000000, hi=0)


def max3(vd, a, b, c):
    need(vd, a, b, c)
    e(f"    dd 0x{0xD62A0000 | lo(vd):08x}, 0x{(256 + lo(a)) | ((256 + lo(b)) << 9) | ((256 + lo(c)) << 18):08x}")


def max_num(vd, a, b):
    need(vd, a, b)
    e(f"    R4_V_MAX_NUM_F32_E32 {lo(vd)}, R_VSRC({lo(a)}), {lo(b)}")


def x16(vd, vs):
    need(vd, vs)
    e(f"    dd 0x{0xD65C0000 | lo(vd):08x}, 0x{(256 + lo(vs)) | (S_XL << 9) | (S_XH << 18):08x}")


def v1(mn, vd, a):
    need(vd, a)
    e(f"    {mn} {lo(vd)}, R_VSRC({lo(a)})")


def vs1(vd, s):
    need(vd)
    e(f"    R4_V_MOV_B32_E32 {lo(vd)}, {s}")


def v2(mn, vd, a, b):
    need(vd, a, b)
    e(f"    {mn} {lo(vd)}, R_VSRC({lo(a)}), {lo(b)}")


def v2s(mn, vd, s, b):
    need(vd, None, b)
    e(f"    {mn} {lo(vd)}, {s}, {lo(b)}")


def cvt(vd, a, b):
    need(vd, a, b)
    e(f"    G1250_V_CVT_PK_BF16_F32 {lo(vd)}, R_VSRC({lo(a)}), R_VSRC({lo(b)})")


def wmma(vd, a, b, acc):
    need(vd, a, b, vd if acc else None)
    e(f"    dd 0x{0xCC620000 | lo(vd):08x}, 0x{0x18000000 | ((256 + lo(vd) if acc else 0x80) << 18) | ((256 + lo(b)) << 9) | (256 + lo(a)):08x}")


class LQ:
    """global loads return in order: need(tag) waits until tag has arrived"""
    q = []

    def need(self, t):
        if t in self.q:
            i = len(self.q) - 1 - self.q[::-1].index(t)
            e(f"    R4_S_WAIT_LOADCNT {min(63, len(self.q) - i - 1)}")
            self.q = self.q[i + 1:]


L = LQ()


def gl(vd, va, sb, off, tag, tr=False, w=128):
    need(vd, va)
    if tr:
        e(f"    G1250_ENC_VGLOBAL 0x57, {lo(vd)}, {va}, 0, {sb}, {off}, 0   ; global_load_tr16_b128")
    else:
        e(f"    G1250_GLOBAL_LOAD_B{w} {lo(vd)}, {va}, {sb}, {off}, {'M_SCOPE_DEV' if tag[0] == 'p' else '0'}")
    L.q.append(tag)


def lit(s, v):
    e(f"    R4_S_MOV_B32_LIT {s}, {v:#x}" if v > 64 else f"    R4_S_MOV_B32 {s}, R_IMM({v})")


def add64(d, a, b32):
    e(f"    R4_S_ADD_CO_U32 {d}, {a}, {b32}")
    e(f"    R4_S_ADD_CO_CI_U32 {d + 1}, {a + 1}, R_IMM(0)")


S_STAMP = [25, 26, 27, 34, 35, 67, 104, 105, 22]


def stamp(i):
    if PROF:
        mode0()
        e("    dd 0xBE824D83                                      ; s_sendmsg_rtn_b64 s[2:3], REALTIME")
        e("    R4_S_WAIT_KMCNT 0")
        e(f"    R4_S_MOV_B32 {S_STAMP[i]}, 2")


# ------------------------------------------------------------------------------------------------ prologue
e("; Copyright (C) 2026 Advanced Micro Devices, Inc.")
e("; SPDX-License-Identifier: MIT")
e(f"; k_cb_attn_swa_fused_p{CP}_ergo.asm: sliding-window attention of a small step, key splits and their merge in one dispatch.")
e(f"; Generated: python3 gen/gen_attn_swa_fused.py <this file> {CP} (contract and method: see there).")
e("bits 64")
e('%include "gfx1250_ext.inc"')
e("    dd 0, 0, 96, 0")
e("    dq 256")
e("    times 20 db 0")
e("    dd 0x00000010")
e(f"    dd 0x{0xE00F0000 | ((VG + 15) // 16 - 1):08x}")
e("    dd 0x00000384")
e("    dw 0x0408, 0")
e("    dd 0")
e("    times (256 - 64) db 0")
e("    G1250_S_SETREG_IMM32_B32 HWREG(26, 0, 2), 0x2")
e("    G1250_S_SETREG_IMM32_B32 HWREG(26, 2, 1), 0x1")
if PROF:
    for i in range(1, 9):
        if i != 8:
            e(f"    R4_S_MOV_B32 {S_STAMP[i]}, R_IMM(0)")
    stamp(0)
e(f"    G1250_S_LOAD_B256 {S_OUT}, 0, 0")
e(f"    G1250_S_LOAD_B256 {S_V}, 0, 32")
e(f"    G1250_S_LOAD_B128 {S_TILES}, 0, 64")
e(f"    G1250_S_LOAD_B32 {S_WIN}, 0, 80")
lit(T0, (2**32 + NWV - 1) // NWV)
e(f"    G1250_S_MUL_HI_U32 {S_PAIR}, S_TTMP9, {T0}                 ; tile * 2 + kv head")
e(f"    G1250_S_MUL_I32 {T1}, {S_PAIR}, S_LIT32, {NWV}")
e(f"    R4_S_SUB_CO_U32 {S_W}, S_TTMP9, {T1}                       ; wave of the pair")
e(f"    R4_S_CMP_GE_U32 {S_W}, R_IMM({NS})")
e(f"    G1250_S_CSELECT_B32 {S_HALF}, R_IMM(1), R_IMM(0)")
e(f"    G1250_S_CSELECT_B32 {T0}, R_IMM({NS}), R_IMM(0)")
e(f"    R4_S_SUB_CO_U32 {S_SPLIT}, {S_W}, {T0}")
e(f"    R4_S_AND_B32 {S_KVH}, {S_PAIR}, R_IMM(1)")
e(f"    R4_S_LSHR_B32 {T0}, {S_PAIR}, R_IMM(1)")
e(f"    R4_S_LSHL_B32 {T0}, {T0}, R_IMM(4)")
e(f"    R4_S_MOV_B32 {S_ROW}, {S_W}")
lit(S_XL, 0x76543210), lit(S_XH, 0xFEDCBA98), lit(S_C, 0x3E0293EE), lit(S_NEG, 0xF149F2CA), lit(S_NINF, 0xFF800000)
e(f"    R4_V_AND_B32_E32 {V_L}, R_IMM(31), 0")
e(f"    R4_V_AND_B32_E32 {V_R}, R_IMM(15), {V_L}")
e(f"    R4_V_LSHRREV_B32_E32 {V_H}, R_IMM(4), {V_L}")
e(f"    R4_V_LSHLREV_B32_E32 {V_L16}, R_IMM(4), {V_L}")
e(f"    R4_V_LSHLREV_B32_E32 {V_L8}, R_IMM(3), {V_L}")
e(f"    R4_V_MOV_B32_E32 {V_Z}, R_IMM(0)")
e(f"    R4_V_LSHLREV_B32_E32 {V_KA}, R_IMM(9), {V_R}")
e(f"    G1250_V_LSHL_ADD_U32 {V_KA}, R_VSRC({V_H}), R_IMM(5), R_VSRC({V_KA})      ; K: key * 512 + half * 32")
e(f"    R4_V_AND_B32_E32 {V_VA}, R_IMM(7), {V_L}")
e(f"    G1250_V_LSHL_ADD_U32 {V_VA}, R_VSRC({V_H}), R_IMM(3), R_VSRC({V_VA})")
e(f"    R4_V_LSHLREV_B32_E32 {V_VA}, R_IMM(9), {V_VA}")
e(f"    R4_V_LSHRREV_B32_E32 {V_T}, R_IMM(3), {V_L}")
e(f"    R4_V_AND_B32_E32 {V_T}, R_IMM(1), {V_T}")
e(f"    G1250_V_LSHL_ADD_U32 {V_VA}, R_VSRC({V_T}), R_IMM(4), R_VSRC({V_VA})      ; V: (lane & 7 + 8 half) * 512 + 16 * bit 3")
e(f"    R4_V_MOV_B32_E32 {V_C}, {S_C}")
e("    R4_S_WAIT_KMCNT 0")
e(f"    G1250_S_LOAD_B128 {S_TOK0}, {S_TILES}, 0, {T0}")
# partials and (m, l) of the pair
e(f"    G1250_S_MUL_HI_U32 {T1}, {S_PAIR}, S_LIT32, {PB}")
e(f"    G1250_S_MUL_I32 {T0}, {S_PAIR}, S_LIT32, {PB}")
e(f"    R4_S_ADD_CO_U32 {S_PB}, {S_PART}, {T0}")
e(f"    R4_S_ADD_CO_CI_U32 {S_PB + 1}, {S_PART + 1}, {T1}")
lit(T0, OB)
add64(S_ML, S_PB, T0)
e(f"    R4_S_LSHL_B32 {T0}, {S_PAIR}, R_IMM(7)")
add64(S_ST, S_CNTB, T0)
e("    R4_S_WAIT_KMCNT 0")
# ---- key pages: from the window start of the first row to the last row
e(f"    R4_S_ADD_CO_U32 {T0}, {S_POS0}, R_IMM(1)")
e(f"    R4_S_SUB_CO_U32 {T1}, {T0}, {S_WIN}")
e(f"    R4_S_CMP_LT_U32 {S_WIN}, {T0}")
e(f"    G1250_S_CSELECT_B32 {T1}, {T1}, R_IMM(0)")
e(f"    R4_S_LSHR_B32 {S_LOPG}, {T1}, R_IMM(4)")
e(f"    R4_S_ADD_CO_U32 {T2}, {S_POS0}, {S_TILEM}                  ; end")
e(f"    R4_S_SUB_CO_U32 {T3}, {T2}, R_IMM(1)")
e(f"    R4_S_LSHR_B32 {S_HIPG}, {T3}, R_IMM(4)")
e(f"    R4_S_SUB_CO_U32 {T0}, {S_HIPG}, {S_LOPG}")
if CP in (2, 4, 8):
    e(f"    R4_S_LSHR_B32 {T0}, {T0}, R_IMM({CP.bit_length() - 1})")
else:
    lit(T1, (2**32 + CP - 1) // CP)
    e(f"    G1250_S_MUL_HI_U32 {T0}, {T0}, {T1}")
e(f"    R4_S_ADD_CO_U32 {S_NC}, {T0}, R_IMM(1)                     ; key splits in use")
e(f"    R4_S_CMP_LT_U32 {S_SPLIT}, {S_NC}")
br("R4_S_CBRANCH_SCC0 .arrive")
if NH == 2:
    e(f"    R4_S_LSHL_B32 {T0}, {S_HALF}, R_IMM(2)")
    e(f"    R4_S_CMP_LT_U32 {T0}, {S_TILEM}                        ; second half: tokens 4..7")
    br("R4_S_CBRANCH_SCC0 .arrive")
e(f"    G1250_S_MUL_I32 {T0}, {S_SPLIT}, S_LIT32, {CP}")
e(f"    R4_S_ADD_CO_U32 {S_PG0}, {S_LOPG}, {T0}")
e(f"    R4_S_LSHL_B32 {S_KEY0}, {S_PG0}, R_IMM(4)")
e(f"    R4_S_MUL_I32 {T4}, {S_SLOT}, {S_MPR}")
for p in range(CP):
    if p:
        e(f"    R4_S_ADD_CO_U32 {T0}, {S_PG0}, R_IMM({p})")
    e(f"    G1250_S_MIN_U32 {T0}, {T0 if p else S_PG0}, {S_HIPG}")
    e(f"    R4_S_ADD_CO_U32 {T0}, {T0}, {T4}")
    e(f"    R4_S_LSHL_B32 {T0}, {T0}, R_IMM(2)")
    e(f"    G1250_S_LOAD_B32 {S_PID + p}, {S_BT}, 0, {T0}")
# mask needed: keys before the window of the last row, or after the first row
e(f"    R4_S_SUB_CO_U32 {T1}, {T2}, {S_WIN}")
e(f"    R4_S_CMP_LT_U32 {S_WIN}, {T2}")
e(f"    G1250_S_CSELECT_B32 {T1}, {T1}, R_IMM(0)")
e(f"    R4_S_CMP_LT_U32 {S_KEY0}, {T1}")
e(f"    G1250_S_CSELECT_B32 {S_MASK}, R_IMM(1), R_IMM(0)")
e(f"    G1250_S_ADD_CO_I32 {T0}, {S_KEY0}, S_LIT32, {16 * CP - 1}")
e(f"    R4_S_CMP_LT_U32 {S_POS0}, {T0}")
e(f"    G1250_S_CSELECT_B32 {S_MASK}, R_IMM(1), {S_MASK}")
# ---- queries: row = half * 16 NB + 16 b + lane & 15 = token * 8 + head
e(f"    R4_S_SUB_CO_U32 {T1}, {S_TILEM}, R_IMM(1)")
e(f"    R4_S_LSHL_B32 {T5}, {S_KVH}, R_IMM(3)")
for b in range(NB):
    e(f"    G1250_S_MUL_I32 {T0}, {S_HALF}, S_LIT32, {16 * NB}")
    e(f"    R4_S_ADD_CO_U32 {T0}, {T0}, R_IMM({16 * b})")
    e(f"    R4_V_ADD_NC_U32_E32 {V_T}, {T0}, {V_R}")
    e(f"    R4_V_LSHRREV_B32_E32 {V_T + 1}, R_IMM(3), {V_T}")
    e(f"    R4_V_AND_B32_E32 {V_T + 2}, R_IMM(7), {V_T}")
    e(f"    G1250_V_MIN_U32_E32 {V_T + 1}, {T1}, {V_T + 1}         ; rows past the tile: its last token again (unused)")
    e(f"    R4_V_ADD_NC_U32_E32 {V_T + 1}, {S_TOK0}, {V_T + 1}")
    e(f"    G1250_V_LSHL_ADD_U32 {V_T + 1}, R_VSRC({V_T + 1}), R_IMM(4), R_VSRC({V_T + 2})")
    e(f"    R4_V_ADD_NC_U32_E32 {V_T + 1}, {T5}, {V_T + 1}")
    e(f"    R4_V_LSHLREV_B32_E32 {V_QA[b]}, R_IMM(9), {V_T + 1}")
    e(f"    G1250_V_LSHL_ADD_U32 {V_QA[b]}, R_VSRC({V_H}), R_IMM(6), R_VSRC({V_QA[b]})")
e(VA)
for b in range(NB):
    for w in range(4):
        for g in range(4):
            gl(QR(b, 0) + 16 * w + 4 * g, V_QA[b], S_Q, w * 128 + g * 16, ("q", b))
mode0()
e("    R4_S_WAIT_KMCNT 0")
stamp(1)
e(f"    R4_S_LSHL_B32 {T5}, {S_KVH}, R_IMM(8)")
for p in range(CP):
    e(f"    R4_S_LSHL_B32 {T0}, {S_PID + p}, R_IMM(13)")
    e(f"    R4_S_LSHR_B32 {T1}, {S_PID + p}, R_IMM(19)")
    e(f"    R4_S_OR_B32 {T0}, {T0}, {T5}                            ; page * 8192 + kv head * 256")
    for d, base in ((S_KP, S_K), (S_VP, S_V)):
        e(f"    R4_S_ADD_CO_U32 {d + 2 * p}, {base}, {T0}")
        e(f"    R4_S_ADD_CO_CI_U32 {d + 2 * p + 1}, {base + 1}, {T1}")
for p in range(CP):
    for w in range(4):
        for i in range(2):
            gl(KR(p, w) + 4 * i, V_KA, S_KP + 2 * p, w * 64 + 16 * i, ("k", p))
for g in range(CP // 2):
    for d in range(8):
        for i in range(2):
            gl(VR(g, d) + 4 * i, V_VA, S_VP + 2 * (2 * g + i), d * 32, ("v", g, d), tr=True)
# ---- S^T = K . Q^T
for b in range(NB):
    L.need(("q", b))
    for w in range(4):
        for i in range(8):
            cvt(QR(b, w) + i, QR(b, 0) + 16 * w + 2 * i, QR(b, 0) + 16 * w + 2 * i + 1)
stamp(2)
for p in range(CP):
    L.need(("k", p))
    if p == CP - 1:
        stamp(3)
    for b in range(NB):
        for w in range(4):
            wmma(SR(b, p), KR(p, w), QR(b, w), w > 0)
# ---- mask: key 16 p + 8 half + i of the split, valid in [first key of the row - KEY0, its position - KEY0]
mode0()
e(f"    R4_S_CMP_EQ_U32 {S_MASK}, R_IMM(0)")
br("R4_S_CBRANCH_SCC1 .nomask")
e(f"    R4_V_MOV_B32_E32 {V_T + 4}, {S_NINF}")
for b in range(NB):
    mode0()
    e(f"    G1250_S_MUL_I32 {T0}, {S_HALF}, S_LIT32, {16 * NB}")
    e(f"    R4_S_ADD_CO_U32 {T0}, {T0}, R_IMM({16 * b})")
    e(f"    R4_V_ADD_NC_U32_E32 {V_T}, {T0}, {V_R}")
    e(f"    R4_V_LSHRREV_B32_E32 {V_T}, R_IMM(3), {V_T}")
    e(f"    R4_V_ADD_NC_U32_E32 {V_HI}, {S_POS0}, {V_T}                ; position of the row")
    e(f"    R4_V_ADD_NC_U32_E32 {V_LO}, R_IMM(1), {V_HI}")
    e(f"    R4_V_CMP_GT_U32_E32 {S_WIN}, {V_LO}")
    e(f"    G1250_V_SUBREV_NC_U32_E32 {V_LO}, {S_WIN}, {V_LO}")
    e(f"    R4_V_CNDMASK_B32_E32 {V_LO}, R_VSRC({V_LO}), {V_Z}         ; its first key")
    e(f"    R4_V_LSHLREV_B32_E32 {V_T + 1}, R_IMM(3), {V_H}")
    e(f"    R4_V_ADD_NC_U32_E32 {V_T + 1}, {S_KEY0}, {V_T + 1}")
    e(f"    G1250_V_SUB_NC_U32_E32 {V_LO}, R_VSRC({V_LO}), {V_T + 1}")
    e(f"    G1250_V_SUB_NC_U32_E32 {V_HI}, R_VSRC({V_HI}), {V_T + 1}")
    for p in range(CP):
        for i in range(8):
            c = 16 * p + i
            src = f"R_IMM({c})"
            if c > 64:
                lit(T0, c)
                src = f"{T0}"
            mode0()
            e(f"    G1250_V_CMP_LT_I32_E32 {src}, {V_LO}")
            v2("R4_V_CNDMASK_B32_E32", SR(b, p) + i, SR(b, p) + i, V_T + 4)
            mode0()
            e(f"    G1250_V_CMP_GT_I32_E32 {src}, {V_HI}")
            v2("R4_V_CNDMASK_B32_E32", SR(b, p) + i, SR(b, p) + i, V_T + 4)
label(".nomask")
# ---- softmax over the split: m = log2-domain maximum, P = 2^(S C - m), l = sum P
for b in range(NB):
    t = V_T + 8
    for i in range(4):
        vs1(t + i, S_NEG)
    for n in range(4 * CP):
        max3(t + (n & 3), t + (n & 3), SR(b, 0) + 2 * n, SR(b, 0) + 2 * n + 1)
    max_num(t, t, t + 1), max_num(t + 2, t + 2, t + 3), max_num(t, t, t + 2)
    x16(t + 1, t)
    max_num(t, t, t + 1)
    v2("R4_V_MUL_F32_E32", V_M[b], t, V_C)
    mode0()
    e(f"    R4_S_MOV_B32_LIT {T0}, 0x80000000")
    v2s("R4_V_XOR_B32_E32", V_NM, T0, V_M[b])
    for n in range(0, 8 * CP, 2):
        pk_fma_scale_shift(SR(b, 0) + n, V_C, SR(b, 0) + n, V_NM)
    for n in range(8 * CP):
        v1("R4_V_EXP_F32_E32", SR(b, 0) + n, SR(b, 0) + n)
    for i in range(8):
        v1("R4_V_MOV_B32_E32", t + i, SR(b, 0) + i)
    for n in range(8, 8 * CP, 2):
        pk_add(t + (n & 7), t + (n & 7), SR(b, 0) + n)
    pk_add(t, t, t + 2), pk_add(t + 4, t + 4, t + 6), pk_add(t, t, t + 4)
    v2("R4_V_ADD_F32_E32", t, t, t + 1)
    x16(t + 1, t)
    v2("R4_V_ADD_F32_E32", V_LS[b], t, t + 1)
    for n in range(4 * CP):                   # P of key group g at SR(b, 2 g) .. + 7
        g, i = n // 8, n % 8
        cvt(SR(b, 2 * g) + i, SR(b, 2 * g) + 2 * i, SR(b, 2 * g) + 2 * i + 1)
# ---- O^T = V^T . P^T
for g in range(CP // 2):
    for d in range(8):
        L.need(("v", g, d))
        for b in range(NB):
            wmma(OR(b, d), VR(g, d), SR(b, 2 * g), g > 0)
# ---- partials: O [split][row][128], (m, l) [row][split]
mode0()
if PROF:
    e(VA)
stamp(4)
e(f"    R4_S_LSHL_B32 {T0}, {S_SPLIT}, R_IMM(15)")
add64(S_A, S_PB, T0)
e(f"    R4_S_LSHL_B32 {T4}, {S_SPLIT}, R_IMM(3)")
for b in range(NB):
    mode0()
    e(f"    G1250_S_MUL_I32 {T0}, {S_HALF}, S_LIT32, {16 * NB}")
    e(f"    R4_S_ADD_CO_U32 {T0}, {T0}, R_IMM({16 * b})")
    e(f"    R4_V_ADD_NC_U32_E32 {V_T}, {T0}, {V_R}")
    e(f"    R4_V_LSHLREV_B32_E32 {V_QA[b]}, R_IMM(9), {V_T}")
    e(f"    G1250_V_LSHL_ADD_U32 {V_QA[b]}, R_VSRC({V_H}), R_IMM(5), R_VSRC({V_QA[b]})")
    lit(T1, MLS)
    e(f"    G1250_V_MUL_LO_U32 {V_T + 16 + b}, R_VSRC({V_T}), {T1}")
    e(f"    R4_V_ADD_NC_U32_E32 {V_T + 16 + b}, {T4}, {V_T + 16 + b}")
    v1("R4_V_MOV_B32_E32", V_T + 24 + 2 * b, V_M[b])
    v1("R4_V_MOV_B32_E32", V_T + 25 + 2 * b, V_LS[b])
mode0()
e(VA)
for b in range(NB):
    for d in range(8):
        for i in range(2):
            need(None, V_QA[b], OR(b, d))
            e(f"    G1250_GLOBAL_STORE_B128 {V_QA[b]}, {lo(OR(b, d) + 4 * i)}, {S_A}, {d * 64 + 16 * i}, M_SCOPE_DEV")
mode0()
e("    R4_S_MOV_B32_LIT S_EXEC_LO, 0xffff")
for b in range(NB):
    e(f"    G1250_GLOBAL_STORE_B64 {V_T + 16 + b}, {V_T + 24 + 2 * b}, {S_ML}, 0, M_SCOPE_DEV")
e("    R4_S_MOV_B32 S_EXEC_LO, R_NEG(1)")
e("    R4_S_WAIT_STORECNT 0")
stamp(5)


def atomic64(vdst, vdata):
    e(f"    G1250_ENC_VGLOBAL 0x43, {vdst or 0}, {V_Z}, {vdata}, {S_ST}, 0, M_SCOPE_DEV{'|M_TH(1)' if vdst else ''}   ; global_atomic_add_u64")
    e(VS)


def arrive():
    """The waves of a (tile, kv head) meet on one 64-bit word: bits 15:0 count arrivals (64 a dispatch, so bits 15:6 change when
    the last wave has stored its partials), bit 16 + w says that wave w left. A wave that has polled POLLS times leaves; the last
    one to arrive then does the rows of those as well. So the result does not depend on all workgroups running at once."""
    label(".arrive")
    e(f"    R4_S_CMP_EQ_U32 {S_W}, R_IMM(0)")
    e(f"    G1250_S_CSELECT_B32 {T0}, R_IMM({65 - NWV}), R_IMM(1)")
    e(f"    R4_S_MOV_B32 {S_TODO}, R_IMM(0)")
    e(f"    R4_S_MOV_B32 {S_TODO + 1}, R_IMM(0)")
    e(VS)
    e(f"    R4_V_MOV_B32_E32 {V_T}, {T0}")
    e(f"    R4_V_MOV_B32_E32 {V_T + 1}, R_IMM(0)")
    e("    R4_S_MOV_B32 S_EXEC_LO, R_IMM(1)")
    e(VA)
    atomic64(V_T + 2, V_T)
    e("    R4_S_WAIT_LOADCNT 0")
    e(f"    R4_V_READFIRSTLANE_B32 {S_OLD}, {V_T + 2}")
    e(f"    R4_V_READFIRSTLANE_B32 {S_OLD + 1}, {V_T + 3}")
    e(f"    R4_S_ADD_CO_U32 {T1}, {S_OLD}, {T0}")
    e(f"    R4_S_XOR_B32 {T2}, {T1}, {S_OLD}")
    e(f"    R4_S_CMP_GE_U32 {T2}, R_IMM(64)")
    br("R4_S_CBRANCH_SCC1 .last")
    lit(S_CNT, POLLS)
    label(".poll")
    e(f"    G1250_GLOBAL_LOAD_B32 {V_T + 2}, {V_Z}, {S_ST}, 0, M_SCOPE_DEV")
    e("    R4_S_WAIT_LOADCNT 0")
    e(f"    R4_V_READFIRSTLANE_B32 {T1}, {V_T + 2}")
    e(f"    R4_S_XOR_B32 {T1}, {T1}, {S_OLD}")
    e(f"    G1250_S_AND_B32 {T1}, {T1}, S_LIT32, 0xffc0")
    br("R4_S_CBRANCH_SCC1 .go")
    e(f"    R4_S_SUB_CO_U32 {S_CNT}, {S_CNT}, R_IMM(1)")
    e(f"    R4_S_CMP_EQ_U32 {S_CNT}, R_IMM(0)")
    br("R4_S_CBRANCH_SCC0 .poll")
    # leave, unless the last wave came in between (it did not see this bit then: take it back)
    e(f"    R4_S_ADD_CO_U32 {T0}, {S_W}, R_IMM(16)")
    e(f"    G1250_S_LSHL_B64 {T2}, R_IMM(1), {T0}")
    e(f"    R4_V_MOV_B32_E32 {V_T}, {T2}")
    e(f"    R4_V_MOV_B32_E32 {V_T + 1}, {T3}")
    e(VA)
    atomic64(V_T + 2, V_T)
    e("    R4_S_WAIT_LOADCNT 0")
    e(f"    R4_V_READFIRSTLANE_B32 {T1}, {V_T + 2}")
    e(f"    R4_S_XOR_B32 {T1}, {T1}, {S_OLD}")
    e(f"    G1250_S_AND_B32 {T1}, {T1}, S_LIT32, 0xffc0")
    br("R4_S_CBRANCH_SCC1 .neg")
    e("    R4_S_ENDPGM")
    # last wave: clear what it saw, keep the count within 7 bits
    label(".last")
    e(f"    G1250_S_LSHR_B64 {S_TODO}, {S_OLD}, R_IMM(16)")
    e(f"    G1250_S_AND_B32 {T2}, {S_OLD}, S_LIT32, 0xffff0000")
    e(f"    G1250_S_AND_B32 {T1}, {T1}, S_LIT32, 128")
    e(f"    R4_S_OR_B32 {T2}, {T2}, {T1}")
    e(f"    R4_S_MOV_B32 {T3}, {S_OLD + 1}")
    e(f"    R4_S_OR_B32 {T1}, {T2}, {T3}")
    br("R4_S_CBRANCH_SCC0 .go")
    label(".neg")
    e(f"    R4_S_SUB_CO_U32 {T2}, R_IMM(0), {T2}")
    e(f"    dd 0x{0x82800000 | (T3 << 16) | (T3 << 8) | 0x80:08x}   ; s_sub_co_ci_u32 T3, 0, T3")
    e(f"    R4_V_MOV_B32_E32 {V_T}, {T2}")
    e(f"    R4_V_MOV_B32_E32 {V_T + 1}, {T3}")
    e(VA)
    atomic64(None, V_T)
    label(".go")
    e("    R4_S_MOV_B32 S_EXEC_LO, R_NEG(1)")
    stamp(6)


arrive()
# ------------------------------------------------------------------------------------------------ merge: rows S_ROW + NWV j
label(".rows")
e(f"    R4_S_LSHL_B32 {T5}, {S_TILEM}, R_IMM(3)                    ; rows of the tile")
L.q = []


def PO(j, s): return K0 + j * NS * 6 + 4 * s
def PM(j, s): return K0 + j * NS * 6 + 4 * NS + 2 * s


for j in range(RMAX):                         # (m, l) first: they are needed first
    mode0()
    e(f"    G1250_S_ADD_CO_I32 {T4}, {S_ROW}, S_LIT32, {NWV * j}")
    e(f"    R4_S_CMP_LT_U32 {T4}, {T5}")
    br("R4_S_CBRANCH_SCC0 .ld")
    e(f"    G1250_S_MUL_I32 {T0}, {T4}, S_LIT32, {MLS}")
    add64(T2, S_ML, T0)
    e(f"    R4_S_LSHL_B32 {T0}, {T4}, R_IMM(9)")
    add64(S_A, S_PB, T0)
    for s in range(NS):
        if s:
            mode0()
            e(f"    R4_S_CMP_LT_U32 R_IMM({s}), {S_NC}")
            br(f"R4_S_CBRANCH_SCC0 .ln{j}")
        gl(PM(j, s), V_Z, T2, 8 * s, ("p",), w=64)
        gl(PO(j, s), V_L16, S_A, 32768 * s, ("p",))
    label(f".ln{j}")
label(".ld")
e("    R4_S_WAIT_LOADCNT 0")
stamp(7)
for j in range(RMAX):
    mode0()
    e(f"    G1250_S_ADD_CO_I32 {T4}, {S_ROW}, S_LIT32, {NWV * j}")
    e(f"    R4_S_CMP_LT_U32 {T4}, {T5}")
    br("R4_S_CBRANCH_SCC0 .end")
    mx, wt, ls, ac = V_T, V_T + 1, V_T + 2, V_T + 4
    v1("R4_V_MOV_B32_E32", mx, PM(j, 0))
    for s in range(1, NS):
        mode0()
        e(f"    R4_S_CMP_LT_U32 R_IMM({s}), {S_NC}")
        br(f"R4_S_CBRANCH_SCC0 .mx{j}")
        max_num(mx, PM(j, s), mx)
    label(f".mx{j}")
    e(VS)
    for i in range(5):
        vs1((ls, ac, ac + 1, ac + 2, ac + 3)[i], "R_IMM(0)")
    for s in range(NS):
        if s:
            mode0()
            e(f"    R4_S_CMP_LT_U32 R_IMM({s}), {S_NC}")
            br(f"R4_S_CBRANCH_SCC0 .ac{j}")
        v2("R4_V_SUB_F32_E32", wt, PM(j, s), mx)
        v1("R4_V_EXP_F32_E32", wt, wt)
        v2("R4_V_FMAC_F32_E32", ls, PM(j, s) + 1, wt)
        for i in range(4):
            v2("R4_V_FMAC_F32_E32", ac + i, PO(j, s) + i, wt)
    label(f".ac{j}")
    v1("R4_V_RCP_F32_E32", ls, ls)
    for i in range(4):
        v2("R4_V_MUL_F32_E32", ac + i, ac + i, ls)
    cvt(ac, ac, ac + 1), cvt(ac + 1, ac + 2, ac + 3)
    mode0()
    e(f"    R4_S_LSHR_B32 {T0}, {T4}, R_IMM(3)")
    e(f"    R4_S_ADD_CO_U32 {T0}, {T0}, {S_TOK0}")
    e(f"    R4_S_LSHL_B32 {T0}, {T0}, R_IMM(1)")
    e(f"    R4_S_ADD_CO_U32 {T0}, {T0}, {S_KVH}")
    e(f"    R4_S_LSHL_B32 {T0}, {T0}, R_IMM(3)")
    e(f"    R4_S_AND_B32 {T1}, {T4}, R_IMM(7)")
    e(f"    R4_S_ADD_CO_U32 {T0}, {T0}, {T1}                        ; token * 16 + kv head * 8 + head")
    e(f"    R4_S_LSHL_B32 {T0}, {T0}, R_IMM(8)")
    add64(T2, S_OUT, T0)
    e(VA)
    e(f"    G1250_GLOBAL_STORE_B64 {V_L8}, {ac}, {T2}, 0")
label(".end")
# the last wave goes on with the rows of a wave that left
e(f"    R4_S_OR_B32 {T0}, {S_TODO}, {S_TODO + 1}")
br("R4_S_CBRANCH_SCC1 .take")
e("    R4_S_WAIT_STORECNT 0")
if PROF:
    stamp(8)
    e(f"    R4_S_LSHL_B32 {T0}, S_TTMP9, R_IMM(6)")
    e(f"    G1250_S_ADD_CO_I32 {T0}, {T0}, S_LIT32, {512 << 10}")
    add64(T2, S_CNTB, T0)
    e(VS)
    for i in range(9):
        vs1(V_T + i, S_STAMP[i])
    vs1(V_T + 9, S_W), vs1(V_T + 10, S_SPLIT), vs1(V_T + 11, S_NC)
    e("    R4_S_MOV_B32 S_EXEC_LO, R_IMM(1)")
    e(VA)
    for i in range(3):
        e(f"    G1250_GLOBAL_STORE_B128 {V_Z}, {V_T + 4 * i}, {T2}, {16 * i}")
    e("    R4_S_WAIT_STORECNT 0")
e("    R4_S_ENDPGM")
label(".take")
e(VS)
e(f"    dd 0x{0xBE800900 | (S_ROW << 16) | S_TODO:08x}   ; s_ctz_i32_b64")
e(f"    dd 0x{0xBE801100 | (S_TODO << 16) | S_ROW:08x}   ; s_bitset0_b64")
br("R4_S_BRANCH .rows")
e("    times 4096 dd 0xBF800000   ; prefetch pad")
open(OUT, "w").write("\n".join(out) + "\n")
print(f"CP {CP} NS {NS} NH {NH}: {NWV} waves a (tile, kv head), {VG} VGPRs, {PB} bytes of partials each, up to {RMAX} merged rows a wave")
