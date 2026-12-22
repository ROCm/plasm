#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""gen_qkv_tiles.py: k_cb_qkv_tiles_mNNN_sS_ergo, the QKV GEMM, q/k RMSNorm, RoPE and paged KV write of a large step in one dispatch.

Usage: gen_qkv_tiles.py <out.asm> <rows a tile NNN: 128, 160, .. 256> <K slices S: 3 or 6>

Replaces the QKV GEMM (128-row tiles, one workgroup a tile and head: 160 workgroups for 256 CUs at 1,000 rows) and
k_cb_qkv_rope_paged_kv_fp8_ergo; the math is theirs. gen_qkv_fused.py does the same for up to 224 rows.

Launch: grid ceil(M / NNN) * 20 * S workgroups, block 128 (4 waves of 1,024 VGPRs), LDS min(8, 327680 / stage) * stage bytes with
stage = 18432 + 144 NNN. Best with 240 workgroups or a multiple of it: S = 12 / tiles. Kernarg, 128 bytes, as in gen_qkv_fused.py:
  +0x00 u64 x             bf16 [M, 8192]
  +0x08 u64 w             bf16 [2560, 8192]: 16 Q, 2 K and 2 V heads of 128
  +0x10 u64 partials      scratch, workgroups * NNN * 512 bytes
  +0x18 u32 M
  +0x1C u32 is_full_attn  0: RoPE
  +0x20 u64 tok_meta      u64 [M]: seq_pos, req_slot
  +0x28 u64 block_table   u32 [reqs, max_pages_req], 0xFFFFFFFF: no page, K and V of the row are not written
  +0x30 u32 max_pages_req
  +0x34 f32 q_scale
  +0x38 u64 q_out         f32 [M, 16, 128]
  +0x40 u64 k_pool, +0x48 u64 v_pool, +0x50 u64 k_scale_pool (0: BF16 pools), +0x58 u64 v_scale_pool
  +0x60 u64 q_norm_w, +0x68 u64 k_norm_w     f32 [128]
  +0x70 u64 counters      tiles * 20 * 128 bytes: zero before the first dispatch, then used by nothing else

Method: a workgroup computes one head of a tile over one of S slices of K, in stages of 64 K that arrive by tensor loads in an LDS
ring. A wave multiplies half of the rows by 64 columns and stores f32 partial sums. When all slices are in memory (see arrive())
the 4 S waves of the head share its rows: sum of the S partials, norm, RoPE, output.
"""
import os
import sys
from pathlib import Path

from gen_dsp_attn_bf16 import V
from wave_asm import WaveAsm

OUT, MT, S = Path(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
POLLS = int(os.environ.get("QT_POLLS", "4000"))   # polls before a wave leaves its rows to the last one (1: test builds)
NRB = MT // 16
R2, B2 = NRB // 2, 4                         # blocks of 16 rows and of 16 columns a wave
STR = 144                                    # LDS row: 128 bytes (64 K) + 16 of padding
WB = 128 * STR                               # weight part of a stage
STG = WB + MT * STR
RING = min(8, 327680 // STG)
NHEAD, NQ, NSTU = 20, 16, 128                # heads, Q heads, stages over all of K
NSMAX = -(-NSTU // S)
NWH = 4 * S                                  # waves a head
RMAX = -(-MT // NWH)                         # rows a wave has in the epilogue
assert MT % 32 == 0 and 128 <= MT <= 256 and NWH <= 48 and NSTU // S >= NSMAX - 1 and 4 <= RING < NSMAX - 3 and RMAX <= 22

# SGPRs
S_X, S_W, S_PART, S_M, S_FULL, S_META, S_BT, S_MPR, S_QSC, S_QOUT = 2, 4, 6, 8, 9, 10, 12, 14, 15, 16
S_KP, S_VP, S_KSC, S_VSC, S_QNW, S_KNW = 20, 22, 24, 26, 28, 30
S_D0, S_D1 = 32, 40                          # TDM descriptor: 32..35, 40..47
S_HEAD, S_SLICE, S_WAVE, S_NST, S_TH = 36, 37, 38, 39, 48
S_K0, S_SLOT, S_LEND, S_LEFT, S_CNT = 49, 50, 51, 52, 53
T0, T1, T2, T3, T4, T5 = 54, 55, 56, 57, 58, 59
S_PARTP, S_A, S_AD = 60, 62, 64              # partials of the wave, of the head's row 0 of the wave; output address
S_ST, S_OLD, S_TODO = 66, 68, 70
S_E, S_ROWB, S_RJ = 72, 73, 74               # wave of the head, first row of the tile, row
S_ABS, S_440, S_I440, S_XL, S_XH, S_E15, S_IDX, S_KVH = 75, 76, 77, 78, 79, 80, 81, 82
S_SCP = 84                                   # scale pool
S_END = 86                                   # end of the tile's rows

# VGPRs
V_L, V_R, V_H, V_BW, V_BX, V_ST, V_L16, V_L8, V_L4, V_Z = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
V_AW, V_AX = [12, 13], [14, 15]
V_ROW, V_PG, V_POS = 16, 17, 18              # row, page and (position, slot) of the lane-th row of the wave in the epilogue
V_NW = 20                                    # norm weight, 4
V_T = 24                                     # scratch 24..35
V_XX = 36                                    # a row of a head: 36..39
V_FQ = 40                                    # RoPE frequencies, 2
BUF = 64                                     # 4 buffers of a half stage: 4 weight and R2 activation fragments
NBUF = 8 * (B2 + R2)
ACC = [i for i in range(BUF + 4 * NBUF, 1024, 8) if not 512 <= i < 576][:R2 * B2]     # clear of the address registers in g1250_alu_hazards.py
PRT = 64                                     # epilogue: S * 4 a row, over the buffers
ROPE = max(ACC[-1] + 8, PRT + 4 * S * RMAX)
assert ROPE + 4 * RMAX <= 1024


def WR(p, kh, b): return BUF + NBUF * (2 * p + kh) + 8 * b
def XR(p, kh, r): return BUF + NBUF * (2 * p + kh) + 8 * (B2 + r)
def AR(r, b): return ACC[B2 * r + b]


a = WaveAsm()
s = a.s
DEV = "M_SCOPE_DEV"
s(f"G1250_KERNEL_DESC_FULL 0, 0, 128, 0x{0xE00F0000 | 63:08x}, 0x00000384, 0x00000010, 0x0408, 0x0000")
s("G1250_S_SETREG_IMM32_B32 HWREG(26, 0, 2), 0x2")
s(f"G1250_S_LOAD_B64 {S_X}, 0, 0")
s(f"G1250_S_LOAD_B256 {S_W}, 0, 8")
s(f"G1250_S_LOAD_B128 {S_BT}, 0, 40")
s(f"G1250_S_LOAD_B64 {S_QOUT}, 0, 56")
s(f"G1250_S_LOAD_B256 {S_KP}, 0, 64")
s(f"G1250_S_LOAD_B128 {S_QNW}, 0, 96")
s(f"G1250_S_LOAD_B64 {S_ST}, 0, 112")
a.smov(T0, (2 ** 32 + S - 1) // S)
s(f"G1250_S_MUL_HI_U32 {S_TH}, S_TTMP9, {T0}                 ; tile * 20 + head")
s(f"G1250_S_MUL_I32 {T1}, {S_TH}, S_LIT32, {S}")
s(f"R4_S_SUB_CO_U32 {S_SLICE}, S_TTMP9, {T1}                 ; K slice")
a.smov(T2, (2 ** 32 + NHEAD - 1) // NHEAD)
s(f"G1250_S_MUL_HI_U32 {S_ROWB}, {S_TH}, {T2}")
s(f"G1250_S_MUL_I32 {T1}, {S_ROWB}, S_LIT32, {NHEAD}")
s(f"R4_S_SUB_CO_U32 {S_HEAD}, {S_TH}, {T1}")
s(f"G1250_S_MUL_I32 {S_ROWB}, {S_ROWB}, S_LIT32, {MT}")
s(f"G1250_S_BFE_U32 {S_WAVE}, S_TTMP(8), 255, 0x50019")
s(f"G1250_S_LSHL2_ADD_U32 {S_E}, {S_SLICE}, {S_WAVE}")
# K range of the slice, in stages
s(f"R4_S_LSHL_B32 {T1}, {S_SLICE}, R_IMM({NSTU.bit_length() - 1})")
s(f"G1250_S_MUL_HI_U32 {S_K0}, {T1}, {T0}")
s(f"G1250_S_ADD_CO_I32 {T1}, {T1}, S_LIT32, {NSTU}")
s(f"G1250_S_MUL_HI_U32 {S_NST}, {T1}, {T0}")
s(f"G1250_S_SUB_CO_I32 {S_NST}, {S_NST}, {S_K0}")
# TDM descriptors: waves 0, 1 the weights (64 rows each), waves 2, 3 the activations (half the tile each)
s(f"R4_S_MOV_B32 {S_D0}, R_IMM(1)")
for i, x in enumerate((0x07100000, 128 << 16, 0, 128 << 16, 0, 16384, 0, 0)):
    a.smov(S_D1 + i, x)
s(f"R4_S_LSHL_B32 {T3}, {S_K0}, R_IMM(7)")
s("R4_S_WAIT_KMCNT 0")
s(f"R4_S_CMP_LT_U32 {S_WAVE}, R_IMM(2)")
a.br("R4_S_CBRANCH_SCC0 .d_x")
s(f"R4_S_LSHL_B32 {T0}, {S_HEAD}, R_IMM(1)")
s(f"R4_S_ADD_CO_U32 {T0}, {T0}, {S_WAVE}")
s(f"R4_S_LSHL_B32 {T0}, {T0}, R_IMM(20)                      ; 64 rows of 16 KB")
s(f"R4_S_ADD_CO_U32 {T0}, {T0}, {T3}")
a.add64(S_D0 + 2, S_W, T0)
s(f"G1250_S_MUL_I32 {S_D0 + 1}, {S_WAVE}, S_LIT32, {64 * STR}")
s(f"R4_S_MOV_B32 {S_D1 + 4}, R_IMM(64)")
a.br("R4_S_BRANCH .d_ok")
a.label(".d_x")
s(f"R4_S_SUB_CO_U32 {T2}, {S_WAVE}, R_IMM(2)")
s(f"G1250_S_MUL_I32 {T0}, {T2}, S_LIT32, {MT // 2}           ; first row in the tile")
s(f"G1250_S_MUL_I32 {S_D0 + 1}, {T0}, S_LIT32, {STR}")
s(f"G1250_S_ADD_CO_I32 {S_D0 + 1}, {S_D0 + 1}, S_LIT32, {WB}")
s(f"R4_S_ADD_CO_U32 {T0}, {T0}, {S_ROWB}")
s(f"R4_S_SUB_CO_U32 {T4}, {S_M}, R_IMM(1)")
s(f"G1250_S_MIN_U32 {T0}, {T0}, {T4}                         ; no rows: load the last one again (unused)")
s(f"R4_S_SUB_CO_U32 {T2}, {S_M}, {T0}")
a.smov(T1, MT // 2)
s(f"G1250_S_MIN_U32 {S_D1 + 4}, {T2}, {T1}")
s(f"R4_S_LSHR_B32 {T1}, {T0}, R_IMM(18)")
s(f"R4_S_LSHL_B32 {T0}, {T0}, R_IMM(14)")
s(f"R4_S_ADD_CO_U32 {T0}, {T0}, {T3}")
a.add64(S_D0 + 2, S_X, T0)
a.label(".d_ok")
s(f"R4_S_LSHL_B32 {S_D1 + 2}, {S_D1 + 4}, R_IMM(16)")
s(f"G1250_S_AND_B32 {S_D0 + 3}, {S_D0 + 3}, S_LIT32, 0x01ffffff")
s(f"G1250_S_BITSET1_B32 {S_D0 + 3}, R_IMM(31)")


def tdm():
    s(f"G1250_TENSOR_LOAD_TO_LDS {S_D0}, {S_D1}")
    s(f"G1250_S_ADD_CO_I32 {S_D0 + 1}, {S_D0 + 1}, S_LIT32, {STG}")
    s(f"G1250_S_ADD_NC_U64 {S_D0 + 2}, {S_D0 + 2}, S_LIT32, 128")


a.sadd(S_LEND, S_D0 + 1, RING * STG)         # end of the ring for this wave's part
for i in range(RING):
    tdm()
a.sadd(S_D0 + 1, S_D0 + 1, -RING * STG & 0xFFFFFFFF)
# ---- lane constants
a.v2("R4_V_AND_B32_E32", V_L, "R_IMM(31)", 0)
a.v2("R4_V_AND_B32_E32", V_R, "R_IMM(15)", V_L)
a.v2("R4_V_LSHRREV_B32_E32", V_H, "R_IMM(4)", V_L)
for r, n in ((V_L16, 4), (V_L8, 3), (V_L4, 2)):
    a.v2("R4_V_LSHLREV_B32_E32", r, f"R_IMM({n})", V_L)
a.v1("R4_V_MOV_B32_E32", V_Z, "R_IMM(0)")
a.smov(T0, STR)
a.v3("G1250_V_MUL_LO_U32", V_BX, V(V_R), T0)
a.v3("G1250_V_LSHL_ADD_U32", V_BX, V(V_H), "R_IMM(5)", V(V_BX))                    # r * 144 + half * 32
s(f"R4_S_AND_B32 {T1}, {S_WAVE}, R_IMM(1)")
s(f"G1250_S_MUL_I32 {T1}, {T1}, S_LIT32, {64 * STR}")
a.v2("R4_V_ADD_NC_U32_E32", V_BW, T1, V_BX)                                        # weights: the wave's 64 columns
s(f"R4_S_LSHR_B32 {T1}, {S_WAVE}, R_IMM(1)")
s(f"G1250_S_MUL_I32 {T1}, {T1}, S_LIT32, {MT // 2 * STR}")
s(f"G1250_S_ADD_CO_I32 {T1}, {T1}, S_LIT32, {WB}")
a.v2("R4_V_ADD_NC_U32_E32", V_BX, T1, V_BX)                                        # activations: its half of the rows
a.v2("R4_V_LSHLREV_B32_E32", V_ST, "R_IMM(12)", V_H)
a.v3("G1250_V_LSHL_ADD_U32", V_ST, V(V_R), "R_IMM(2)", V(V_ST))                    # partial store: half * 8 rows + column * 4
for r, x in ((S_ABS, 0x7FFFFFFF), (S_440, 0x43DC0000), (S_I440, 0x3B14F209), (S_XL, 0x76543210), (S_XH, 0xFEDCBA98)):
    a.smov(r, x)
FREQ = [0x3f800000, 0x3f4e4bad, 0x3f263de0, 0x3f05f6ee, 0x3ed7e89b, 0x3eadfd00, 0x3e8c3504, 0x3e61f836, 0x3e361888,
        0x3e12bd91, 0x3dec7fd7, 0x3dbe94c7, 0x3d99940e, 0x3d778513, 0x3d47763f, 0x3d20bc1f, 0x3d0186e3, 0x3cd0c1a7,
        0x3ca8398c, 0x3c879008, 0x3c5a7bf5, 0x3c301053, 0x3c0de12d, 0x3be4aa49, 0x3bb8449d, 0x3b947dae, 0x3b6f5211,
        0x3b40dac6, 0x3b1b690c, 0x3afa78ee, 0x3ac9d761, 0x3aa2a6f9, 0x3a831270, 0x3a533f28, 0x3a2a3b42, 0x3a092e06,
        0x39dd172a, 0x39b229fd, 0x398f9273, 0x39676491, 0x393a7759, 0x39164327, 0x38f22ce7, 0x38c327b7, 0x389d43a4,
        0x387d75d3, 0x384c3fc4, 0x382497ae, 0x3804a2b5, 0x37d5c443, 0x37ac431d, 0x378ad0f2, 0x375fba55, 0x37344a0a,
        0x371148e4, 0x36ea273c, 0x36bcb0c0, 0x36980e06, 0x3675106b, 0x36457bae, 0x361f23ec, 0x36003dec, 0x35ceaf80,
        0x35a68e49]                          # f32(1e6^(-2 i / 128)), as in k_cb_qkv_rope_paged_kv_fp8_ergo
assert len(FREQ) == 64


def rows_setup(P):
    """rows of wave S_E of the head: S_E + NWH * lane. Their positions and pages, and the RoPE factors of the first RMAX"""
    s(f"R4_S_ADD_CO_U32 {T0}, {S_ROWB}, {S_E}")
    a.v1("R4_V_MOV_B32_E32", V_T, NWH if NWH > 64 else f"R_IMM({NWH})")
    a.v3("G1250_V_MUL_LO_U32", V_ROW, V(V_L), V(V_T))
    a.v2("R4_V_ADD_NC_U32_E32", V_ROW, T0, V_ROW)
    s(f"R4_S_SUB_CO_U32 {T1}, {S_M}, R_IMM(1)")
    a.v2("G1250_V_MIN_U32_E32", V_ROW, T1, V_ROW)            # past the end: the last row (unused)
    a.v2("R4_V_LSHLREV_B32_E32", V_ROW, "R_IMM(3)", V_ROW)
    a.load(V_POS, V_ROW, S_META, 0, ("meta",), n=2)
    a.need(("meta",))
    s(f"R4_S_CMP_GE_U32 {S_HEAD}, R_IMM({NQ})")
    a.br(f"R4_S_CBRANCH_SCC0 .nopg_{P}")
    a.v3("G1250_V_MUL_LO_U32", V_T, V(V_POS + 1), S_MPR)
    a.v2("R4_V_LSHRREV_B32_E32", V_T + 1, "R_IMM(4)", V_POS)
    a.v2("R4_V_ADD_NC_U32_E32", V_T, V(V_T), V_T + 1)
    a.v2("R4_V_LSHLREV_B32_E32", V_T, "R_IMM(2)", V_T)
    a.load(V_PG, V_T, S_BT, 0, ("pg",), n=1)
    a.lq.clear()                             # waited for with the partials, before its first use
    a.label(f".nopg_{P}")
    s(f"R4_S_CMP_GE_U32 {S_HEAD}, R_IMM({NQ + 2})")
    a.br(f"R4_S_CBRANCH_SCC1 .norope_{P}")
    s(f"R4_S_CMP_EQ_U32 {S_FULL}, R_IMM(0)")
    a.br(f"R4_S_CBRANCH_SCC0 .norope_{P}")
    a.v1("R4_V_CVT_F32_U32_E32", V_T + 4, V(V_POS))
    for j in range(RMAX):
        c = ROPE + 4 * j
        a.rlane(T0, V_T + 4, f"R_IMM({j})")
        for k in range(2):
            a.v2("R4_V_MUL_F32_E32", V_T + k, T0, V_FQ + k)
            a.v2("R4_V_MUL_F32_E32", V_T + k, "R_INV2PI", V_T + k)
            a.v1("QT_V_FRACT_F32", V_T + k, V(V_T + k))
        for k in range(2):
            a.v1("R4_V_COS_F32_E32", c + 2 * k, V(V_T + k))
            a.v1("R4_V_SIN_F32_E32", c + 2 * k + 1, V(V_T + k))
    a.label(f".norope_{P}")


for i in range(64):
    a.valu(f"G1250_V_WRITELANE_B32 {V_FQ + (i & 1)}, 255, R_IMM({i >> 1}), 128, 0, {FREQ[i]:#x}", [V_FQ + (i & 1)], [])
s(f"R4_S_CMP_LT_U32 {S_HEAD}, R_IMM({NQ})")
s(f"G1250_S_CSELECT_B32 {T2}, {S_QNW}, {S_KNW}")
s(f"G1250_S_CSELECT_B32 {T3}, {S_QNW + 1}, {S_KNW + 1}")
a.load(V_NW, V_L16, T2, 0, ("nw",))
rows_setup("s")

# ---- GEMM. x = stages left after the current one; the registers of stage x are buffer pair x & 1
s(f"R4_S_MOV_B32 {S_SLOT}, R_IMM(0)")


def addr(p):
    """LDS addresses of the stage at S_SLOT; S_SLOT -> next slot"""
    a.v2("R4_V_ADD_NC_U32_E32", V_AW[p], S_SLOT, V_BW)
    a.v2("R4_V_ADD_NC_U32_E32", V_AX[p], S_SLOT, V_BX)
    s(f"G1250_S_ADD_CO_I32 {S_SLOT}, {S_SLOT}, S_LIT32, {STG}")
    s(f"G1250_S_CMP_EQ_U32 {S_SLOT}, S_LIT32, {RING * STG}")
    s(f"G1250_S_CSELECT_B32 {S_SLOT}, R_IMM(0), {S_SLOT}")


def loads(p, kh):
    for b in range(B2):
        for q in range(2):
            yield WR(p, kh, b) + 4 * q, V_AW[p], b * 16 * STR + kh * 64 + 16 * q, ("w", kh, b)
    for r in range(R2):
        for q in range(2):
            yield XR(p, kh, r) + 4 * q, V_AX[p], r * 16 * STR + kh * 64 + 16 * q, ("x", kh, r)


def mul(p, kh, nxt=(), acc=True):
    """half stage kh of stage p; loads of nxt go out between the matrix instructions"""
    nxt = iter(nxt)
    for r in range(R2):
        for b in range(B2):
            a.dneed(("w", kh, b))
            a.dneed(("x", kh, r))
            a.mul(AR(r, b), XR(p, kh, r), WR(p, kh, b), acc)
            for ld in [next(nxt, None)]:
                if ld:
                    a.lds(*ld)
    for ld in nxt:
        a.lds(*ld)


def wait_stage(n):
    s(f"G1250_S_WAIT_TENSORCNT {n}")
    s("G1250_S_BARRIER_SIGNAL R_NEG(1)")
    s("G1250_S_BARRIER_WAIT 0xffff")


def stage(p, left, refill, acc=True):
    """a stage whose first half is on its way to the registers; left: tensor loads that may still be under way for the next one"""
    addr(p ^ 1)
    mul(p, 0, loads(p, 1), acc)
    wait_stage(left)
    if refill:
        tdm()
        s(f"R4_S_CMP_EQ_U32 {S_D0 + 1}, {S_LEND}")
        s(f"G1250_S_CSELECT_B32 {T0}, S_LIT32, R_IMM(0), {RING * STG}")
        s(f"R4_S_SUB_CO_U32 {S_D0 + 1}, {S_D0 + 1}, {T0}")
    mul(p, 1, loads(p ^ 1, 0))


def start(x):
    a.dq.clear()
    wait_stage(RING - 1)
    addr(x & 1)
    for ld in loads(x & 1, 0):
        a.lds(*ld)
    stage(x & 1, RING - 2, False, False)
    a.smov(S_LEFT, x - 1)


LASTP = (RING - 1) & 1                       # parity of the last stage that refills the ring (x = RING - 1)
s(f"G1250_S_CMP_EQ_U32 {S_NST}, R_IMM({NSMAX})" if NSMAX <= 64 else f"G1250_S_CMP_EQ_U32 {S_NST}, S_LIT32, {NSMAX}")
a.br("R4_S_CBRANCH_SCC0 .short")
start(NSMAX - 1)
inflight = list(a.dq)
a.br(f"R4_S_BRANCH .p{NSMAX & 1}")
a.label(".short")
start(NSMAX - 2)
assert a.dq == inflight
a.br(f"R4_S_BRANCH .p{(NSMAX - 1) & 1}")
for p in (LASTP ^ 1, LASTP):
    a.label(f".p{p}")
    a.dq[:] = inflight
    stage(p, RING - 3, True)
    s(f"R4_S_SUB_CO_U32 {S_LEFT}, {S_LEFT}, R_IMM(1)")
    assert a.dq == inflight
s(f"R4_S_CMP_EQ_U32 {S_LEFT}, R_IMM({RING - 2})")
a.br(f"R4_S_CBRANCH_SCC0 .p{LASTP ^ 1}")
for x in range(RING - 2, 0, -1):
    stage(x & 1, x - 1, False)
mul(0, 0, loads(0, 1))
mul(0, 1)
# ---- partials [tile][head][slice][row][128]
s(f"G1250_S_MUL_I32 {T3}, S_TTMP9, S_LIT32, {MT * 512}")
s(f"R4_S_LSHR_B32 {T4}, {S_WAVE}, R_IMM(1)")
s(f"G1250_S_MUL_I32 {T4}, {T4}, S_LIT32, {MT // 2 * 512}")
s(f"R4_S_ADD_CO_U32 {T3}, {T3}, {T4}")
s(f"R4_S_AND_B32 {T4}, {S_WAVE}, R_IMM(1)")
s(f"R4_S_LSHL_B32 {T4}, {T4}, R_IMM(8)")
s(f"R4_S_ADD_CO_U32 {T3}, {T3}, {T4}")
a.add64(S_PARTP, S_PART, T3)
s("G1250_S_WAIT_ALU 0x0f9f")
for r in range(R2):
    for i in range(8):
        for b in range(B2):
            d = V(AR(r, b) + i)
            a.bank(None, V(V_ST), d)
            s(f"G1250_GLOBAL_STORE_B32 {V_ST}, {d & 255}, {S_PARTP}, {(r * 16 + i) * 512 + b * 64}, {DEV}")
a.bank0()
s("R4_S_WAIT_STORECNT 0")
a.wr, a.last = {}, {}


def atomic64(ret, vdata):
    """64-bit add to the head's word"""
    s("G1250_S_WAIT_ALU 0x0f9f")
    s(f"G1250_ENC_VGLOBAL 0x43, {ret or 0}, {V_Z}, {vdata}, {S_ST}, 0, {DEV}{'|M_TH(1)' if ret else ''}   ; global_atomic_add_u64")
    s("G1250_S_WAIT_ALU 0xff83")


def pair(lo, hi):
    a.v1("R4_V_MOV_B32_E32", V_T, lo)
    a.v1("R4_V_MOV_B32_E32", V_T + 1, hi)


def rfl(d, v):
    a.valu(f"R4_V_READFIRSTLANE_B32 {d}, {v}", [], [v])


def arrive():
    """The slices of a head meet on one 64-bit word: bits 15:0 count arrivals (64 a dispatch, so bits 15:6 change when the last wave
    has stored its partials), bit 16 + e says that wave e left. A wave that has polled POLLS times leaves; the last one to arrive then
    does the rows of those as well. So the result does not depend on all workgroups running at once."""
    extra = (64 - NWH) // 4
    assert extra * 4 == 64 - NWH
    s(f"R4_S_CMP_EQ_U32 {S_SLICE}, R_IMM(0)")
    s(f"G1250_S_CSELECT_B32 {T0}, R_IMM({1 + extra}), R_IMM(1)")
    s(f"R4_S_LSHL_B32 {T1}, {S_TH}, R_IMM(7)")
    a.add64(S_ST, S_ST, T1)
    a.smov(S_TODO, 0)
    a.smov(S_TODO + 1, 0)
    pair(T0, "R_IMM(0)")
    s("R4_S_MOV_B32 S_EXEC_LO, R_IMM(1)")
    atomic64(V_T + 2, V_T)
    s("R4_S_WAIT_LOADCNT 0")
    rfl(S_OLD, V_T + 2)
    rfl(S_OLD + 1, V_T + 3)
    s(f"R4_S_ADD_CO_U32 {T1}, {S_OLD}, {T0}")
    s(f"R4_S_XOR_B32 {T2}, {T1}, {S_OLD}")
    s(f"R4_S_CMP_GE_U32 {T2}, R_IMM(64)")
    a.br("R4_S_CBRANCH_SCC1 .last")
    a.smov(S_CNT, POLLS)
    a.label(".poll")
    s("G1250_S_WAIT_ALU 0x0f9f")
    s(f"G1250_GLOBAL_LOAD_B32 {V_T + 2}, {V_Z}, {S_ST}, 0, {DEV}")
    s("R4_S_WAIT_LOADCNT 0")
    rfl(T1, V_T + 2)
    s(f"R4_S_XOR_B32 {T1}, {T1}, {S_OLD}")
    s(f"G1250_S_AND_B32 {T1}, {T1}, S_LIT32, 0xffc0")
    a.br("R4_S_CBRANCH_SCC1 .go")
    s(f"R4_S_SUB_CO_U32 {S_CNT}, {S_CNT}, R_IMM(1)")
    s(f"R4_S_CMP_EQ_U32 {S_CNT}, R_IMM(0)")
    a.br("R4_S_CBRANCH_SCC0 .poll")
    # leave, unless the last wave came in between (it did not see this bit then: take it back)
    s(f"R4_S_ADD_CO_U32 {T0}, {S_E}, R_IMM(16)")
    s(f"G1250_S_LSHL_B64 {T2}, R_IMM(1), {T0}")
    pair(T2, T3)
    atomic64(V_T + 2, V_T)
    s("R4_S_WAIT_LOADCNT 0")
    rfl(T1, V_T + 2)
    s(f"R4_S_XOR_B32 {T1}, {T1}, {S_OLD}")
    s(f"G1250_S_AND_B32 {T1}, {T1}, S_LIT32, 0xffc0")
    a.br("R4_S_CBRANCH_SCC1 .neg")
    s("R4_S_ENDPGM")
    # last wave: clear what it saw, keep the count within 7 bits
    a.label(".last")
    s(f"G1250_S_LSHR_B64 {S_TODO}, {S_OLD}, R_IMM(16)")
    s(f"G1250_S_AND_B32 {T2}, {S_OLD}, S_LIT32, 0xffff0000")
    s(f"G1250_S_AND_B32 {T1}, {T1}, S_LIT32, 128")
    s(f"R4_S_OR_B32 {T2}, {T2}, {T1}")
    s(f"R4_S_MOV_B32 {T3}, {S_OLD + 1}")
    s(f"R4_S_OR_B32 {T1}, {T2}, {T3}")
    a.br("R4_S_CBRANCH_SCC0 .go")
    a.label(".neg")
    s(f"R4_S_SUB_CO_U32 {T2}, R_IMM(0), {T2}")
    s(f"dd 0x{0x82800000 | (T3 << 16) | (T3 << 8) | 0x80:08x}   ; s_sub_co_ci_u32 T3, 0, T3")
    pair(T2, T3)
    atomic64(None, V_T)
    a.label(".go")
    s("R4_S_MOV_B32 S_EXEC_LO, R_NEG(1)")


arrive()
# ---- epilogue: the rows of wave S_E of the head
a.label(".rows")
s(f"G1250_S_MUL_I32 {T0}, {S_TH}, S_LIT32, {S * MT * 512}")
s(f"R4_S_LSHL_B32 {T1}, {S_E}, R_IMM(9)")
s(f"R4_S_ADD_CO_U32 {T0}, {T0}, {T1}")
a.add64(S_A, S_PART, T0)
s(f"R4_S_ADD_CO_U32 {S_RJ}, {S_ROWB}, {S_E}")
s(f"G1250_S_ADD_CO_I32 {S_END}, {S_ROWB}, S_LIT32, {MT}")
s(f"G1250_S_MIN_U32 {S_END}, {S_END}, {S_M}")
s("R4_S_WAIT_LOADCNT 0                      ; norm weight, pages")
a.lq.clear()
for j in range(RMAX):
    s(f"R4_S_CMP_LT_U32 {S_RJ}, {S_END}")
    a.br("R4_S_CBRANCH_SCC0 .loaded")
    for k in range(S):
        a.load(PRT + 4 * (j * S + k), V_L16, S_A, j * NWH * 512 + k * MT * 512, ("part", j))
    s(f"R4_S_ADD_CO_U32 {S_RJ}, {S_RJ}, R_IMM({NWH})")
a.label(".loaded")
a.lq.clear()
s("R4_S_WAIT_LOADCNT 0")
s(f"R4_S_ADD_CO_U32 {S_RJ}, {S_ROWB}, {S_E}")
s(f"R4_S_AND_B32 {S_KVH}, {S_HEAD}, R_IMM(1)                 ; kv head")


def dpp_all(op, t):
    """the lanes of v[t] folded into one value in every lane"""
    for ctl in (0x00B1, 0x004E, 0x0164, 0x0168):
        a.valu(f"dd 0x{op | 0xFA | (t << 17) | (t << 9):08x}, 0x{0xFF000000 | (ctl << 8) | t:08x}   ; dpp", [t], [t])
    a.v3("G1250_V_PERMLANEX16_B32", t + 1, V(t), S_XL, S_XH)


ADD, MAX = 0x06000000, 0x2C000000            # v_add_f32, v_max_num_f32


def epilogue(j):
    x, t, u, c = V_XX, V_T, V_T + 1, ROPE + 4 * j
    for i in range(4):
        r = [V(PRT + 4 * (j * S + k) + i) for k in range(S)]
        a.v2("R4_V_ADD_F32_E32", x + i, r[1], r[0])
        for k in range(2, S):
            a.v2("R4_V_ADD_F32_E32", x + i, r[k], x + i)
    s(f"R4_S_CMP_GE_U32 {S_HEAD}, R_IMM({NQ + 2})")
    a.br(f"R4_S_CBRANCH_SCC1 .kv{j}")
    a.v2("R4_V_MUL_F32_E32", t, V(x), x)
    for i in range(1, 4):
        a.bank(V(t), V(x + i), V(x + i))
        a.valu(f"R4_V_FMAC_F32_E32 {t}, R_VSRC({x + i}), {x + i}", [t], [t, x + i])
    dpp_all(ADD, t)
    a.v2("R4_V_ADD_F32_E32", t, V(t), t + 1)
    rfl(T3, t)
    a.v1("R4_V_MOV_B32_E32", t, T3)
    a.valu(f"R4_V_MUL_F32_LIT {t}, 0x3C000000, {t}", [t], [t])
    a.valu(f"R4_V_ADD_F32_LIT {t}, 0x2B8CBCCC, {t}", [t], [t])
    a.v1("R4_V_RSQ_F32_E32", t, V(t))
    for i in range(4):
        a.v2("R4_V_MUL_F32_E32", x + i, V(x + i), t)
    for i in range(4):
        a.v2("R4_V_MUL_F32_E32", x + i, V(x + i), V_NW + i)
    s(f"R4_S_CMP_EQ_U32 {S_FULL}, R_IMM(0)")
    a.br(f"R4_S_CBRANCH_SCC0 .nr{j}")
    for k in range(2):
        p, q, co, si = x + 2 * k, x + 2 * k + 1, V(c + 2 * k), V(c + 2 * k + 1)
        a.v2("R4_V_MUL_F32_E32", t, co, p)
        a.v2("R4_V_MUL_F32_E32", u, si, q)
        a.v2("R4_V_SUB_F32_E32", t, V(t), u)
        a.v2("R4_V_MUL_F32_E32", u, si, p)
        a.bank(V(u), co, V(q))
        a.valu(f"R4_V_FMAC_F32_E32 {u}, R_VSRC({co & 255}), {q}", [u], [u, co, q])
        a.v1("R4_V_MOV_B32_E32", p, V(t))
        a.v1("R4_V_MOV_B32_E32", q, V(u))
    a.label(f".nr{j}")
    s(f"R4_S_CMP_LT_U32 {S_HEAD}, R_IMM({NQ})")
    a.br(f"R4_S_CBRANCH_SCC0 .kv{j}")
    for i in range(4):
        a.v2("R4_V_MUL_F32_E32", x + i, S_QSC, x + i)
    s(f"G1250_S_LSHL_B32 {T3}, {S_RJ}, R_IMM(4)")
    s(f"R4_S_ADD_CO_U32 {T3}, {T3}, {S_HEAD}")
    s(f"R4_S_LSHL_B32 {T3}, {T3}, R_IMM(9)")
    a.add64(S_AD, S_QOUT, T3)
    a.g_store(V_L16, x, S_AD, 0)
    s("G1250_S_WAIT_ALU 0xff83")
    a.rd = {}
    a.br(f"R4_S_BRANCH .nx{j}")
    # K or V
    a.label(f".kv{j}")
    a.rlane(T2, V_PG, f"R_IMM({j})")
    a.rlane(T1, V_POS, f"R_IMM({j})")
    s(f"G1250_S_CMP_EQ_U32 {T2}, R_NEG(1)")
    a.br(f"R4_S_CBRANCH_SCC1 .nx{j}")
    s(f"R4_S_CMP_GE_U32 {S_HEAD}, R_IMM({NQ + 2})")
    for q in range(2):
        s(f"G1250_S_CSELECT_B32 {S_AD + q}, {S_VP + q}, {S_KP + q}")
        s(f"G1250_S_CSELECT_B32 {S_SCP + q}, {S_VSC + q}, {S_KSC + q}")
    s(f"R4_S_AND_B32 {S_E15}, {T1}, R_IMM(15)")
    s(f"R4_S_LSHL_B32 {S_IDX}, {T2}, R_IMM(4)")
    s(f"R4_S_ADD_CO_U32 {S_IDX}, {S_IDX}, {S_E15}")
    s(f"G1250_S_LSHL1_ADD_U32 {S_IDX}, {S_IDX}, {S_KVH}             ; (page * 16 + slot) * 2 + kv head")
    s(f"G1250_S_OR_B32 {T3}, {S_KSC}, {S_KSC + 1}")
    s(f"R4_S_CMP_EQ_U32 {T3}, R_IMM(0)")
    a.br(f"R4_S_CBRANCH_SCC0 .fp8_{j}")
    s(f"R4_S_LSHR_B32 {T3}, {S_IDX}, R_IMM(24)")
    s(f"R4_S_LSHL_B32 {S_IDX}, {S_IDX}, R_IMM(8)")
    s(f"R4_S_ADD_CO_U32 {S_AD}, {S_AD}, {S_IDX}")
    s(f"R4_S_ADD_CO_CI_U32 {S_AD + 1}, {S_AD + 1}, {T3}")
    a.v3("G1250_V_CVT_PK_BF16_F32", t, V(x), V(x + 1))
    a.v3("G1250_V_CVT_PK_BF16_F32", t + 1, V(x + 2), V(x + 3))
    a.g_store(V_L8, t, S_AD, 0, 2)
    s("G1250_S_WAIT_ALU 0xff83")
    a.rd = {}
    a.br(f"R4_S_BRANCH .nx{j}")
    a.label(f".fp8_{j}")
    a.v2("R4_V_AND_B32_E32", t, S_ABS, x)
    for i in range(1, 4):
        a.v2("R4_V_AND_B32_E32", u, S_ABS, x + i)
        a.v2("R4_V_MAX_NUM_F32_E32", t, V(t), u)
    dpp_all(MAX, t)
    a.v2("R4_V_MAX_NUM_F32_E32", t, V(t), t + 1)
    a.cmp("R4_V_CMP_EQ_U32_E32", "R_IMM(0)", t)
    a.v2("R4_V_MUL_F32_E32", t + 2, S_I440, t)
    a.v1("R4_V_MOV_B32_E32", t + 3, "R_F1")
    a.v2("R4_V_CNDMASK_B32_E32", t + 2, V(t + 2), t + 3)     # scale
    a.v1("R4_V_RCP_F32_E32", t + 4, V(t))
    a.v2("R4_V_MUL_F32_E32", t + 4, S_440, t + 4)
    a.v2("R4_V_CNDMASK_B32_E32", t + 4, V(t + 4), t + 3)     # 1 / scale
    for i in range(4):
        a.v2("R4_V_MUL_F32_E32", x + i, V(x + i), t + 4)
    for hi, p, q in ((0xD7690000, x, x + 1), (0xD7694000, x + 2, x + 3)):
        a.valu(f"dd 0x{hi | (t + 5):08x}, 0x{0x02000000 | ((256 + q) << 9) | (256 + p):08x}   ; v_cvt_pk_fp8_f32", [t + 5], [t + 5, p, q])
    # scale[(page * 2 + kv head) * 16 + slot]
    s(f"R4_S_LSHL_B32 {T3}, {T2}, R_IMM(1)")
    s(f"R4_S_ADD_CO_U32 {T3}, {T3}, {S_KVH}")
    s(f"R4_S_LSHL_B32 {T3}, {T3}, R_IMM(4)")
    s(f"R4_S_ADD_CO_U32 {T3}, {T3}, {S_E15}")
    s(f"R4_S_LSHL_B32 {T3}, {T3}, R_IMM(2)")
    a.add64(S_SCP, S_SCP, T3)
    s(f"R4_S_LSHR_B32 {T3}, {S_IDX}, R_IMM(25)")
    s(f"R4_S_LSHL_B32 {S_IDX}, {S_IDX}, R_IMM(7)")
    s(f"R4_S_ADD_CO_U32 {S_AD}, {S_AD}, {S_IDX}")
    s(f"R4_S_ADD_CO_CI_U32 {S_AD + 1}, {S_AD + 1}, {T3}")
    a.g_store(V_L4, t + 5, S_AD, 0, 1)
    s("R4_S_MOV_B32 S_EXEC_LO, R_IMM(1)")
    a.g_store(V_Z, t + 2, S_SCP, 0, 1)
    s("R4_S_MOV_B32 S_EXEC_LO, R_NEG(1)")
    s("G1250_S_WAIT_ALU 0xff83")
    a.rd = {}
    a.label(f".nx{j}")


for j in range(RMAX):
    s(f"R4_S_CMP_LT_U32 {S_RJ}, {S_END}")
    a.br("R4_S_CBRANCH_SCC0 .end")
    epilogue(j)
    s(f"R4_S_ADD_CO_U32 {S_RJ}, {S_RJ}, R_IMM({NWH})")
a.label(".end")
# the last wave goes on with the rows of a wave that left
s(f"R4_S_OR_B32 {T0}, {S_TODO}, {S_TODO + 1}")
a.br("R4_S_CBRANCH_SCC1 .take")
s("R4_S_ENDPGM")
a.label(".take")
s(f"dd 0x{0xBE800900 | (S_E << 16) | S_TODO:08x}   ; s_ctz_i32_b64")
s(f"dd 0x{0xBE801100 | (S_TODO << 16) | S_E:08x}   ; s_bitset0_b64")
rows_setup("t")
a.br("R4_S_BRANCH .rows")
s("times 4096 dd 0xBF800000            ; instruction prefetch reads past s_endpgm")
a.write(OUT, f"""; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; k_cb_qkv_tiles_m{MT}_s{S}_ergo.asm: QKV GEMM, q/k norm, RoPE and paged KV write in one dispatch, tiles of {MT} rows, {S} K slices.
; Generated: python3 gen/gen_qkv_tiles.py <this file> {MT} {S} (contract and method: see there).
bits 64
%include "gfx1250_ext.inc"
%macro QT_V_FRACT_F32 2
    G1250_ENC_VOP1 0x20, %1, %2, 0
%endmacro
""")
print(f"rows {MT} slices {S}: ring {RING}, lds {RING * STG}, stages {NSMAX - 1}..{NSMAX}, {RMAX} rows a wave")
