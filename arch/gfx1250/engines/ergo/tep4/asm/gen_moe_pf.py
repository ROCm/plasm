#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""gen_moe_pf.py: prefill-tier MoE A8W4 GEMM (BM 64, BN 256, BK 256), agy's v3 3-WG/CU kernel
(gen/agy/gen_moe_{up,dn}_v3_3wg.py) ported to the ksp packed weight layout.

    gen_moe_pf.py OUT_DIR NAME up|dn [--no-splitbar] [--no-ovlp] [--no-prio] [--bk128] [--aid [--eperm]] ...

Kept from v3: 4 waves as 2x2 (wave tile 32 x 128), 2-stage TDM ring, one barrier per K step (split around the
last 6 WMMAs), kh1 W ds_loads overlapped with WMMAs, s_setprio during WMMA bursts, in-register epilogue,
256 VGPRs and ~105 KB LDS -> 3 WGs/CU.
Changed:
  W + WS   one packed unit (n32 row, k128 chunk) = [W n16 group 2r | group 2r+1 | WS 128 B] = 2176 B,
           layout [E][N/32][K/128] (moe_ksp_test.pack without the AID permutation). Per K step each wave TDMs
           2 n32 rows x 2 units (2 x 4352 B, one TDM op), the WS TDM is gone; WS is ds_loaded from unit + 2048.
  X, XS    pre-gathered in tile order (row tile*64 + r), up and down alike: X is a plain 2D TDM (16 rows a
           wave), XS a per-lane async load (no TileTok reads, no gather TDM).
Kernargs: ksp's (build_moe_ksp.py KARGS): y 0, ys 8, x 16, xs 24, w 32, ws 40, tilee 48, tiletok 56, meta 64,
max_tiles 72, n_x_rows 76, wphase 80, g 88, tilecnt 96 (down only). ys/ws/tiletok/n_x_rows/g unused; down writes only
the TileCnt[tile] live rows of a tile.
"""
import sys
from pathlib import Path

OUT_DIR, NAME, KIND = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
assert KIND in ("up", "dn")
UP = KIND == "up"
SPLITBAR = "--no-splitbar" not in sys.argv
OVLP = "--no-ovlp" not in sys.argv
PRIO = "--no-prio" not in sys.argv
NST = int(sys.argv[sys.argv.index("--nst") + 1]) if "--nst" in sys.argv else 2
ABL = [x[6:] for x in sys.argv if x.startswith("--abl-")]  # timing-only ablations (garbage output): nowmma, notdm, nods
AID = "--aid" in sys.argv            # W in the aid_pack.py layout (kernarg wphase)
AIDMAP = AID and "--noaidmap" not in sys.argv  # WGs take (tile, pid_n) items of their own AID's tile half
BK128 = "--bk128" in sys.argv        # BK 128 (one k128 unit a step), 4-stage ring, 3 WGs/CU
# --eperm (AID only): TileE e reads the W of AID-layout expert e' = ((e & 31) << 1) | (e >> 5) (gen_moe_ksp.py EPERM):
# experts 0..31 on AID 0, 32..63 on AID 1, so ascending tile order matches the AID tile split
EPERM = "--eperm" in sys.argv
assert not EPERM or AID
# --sx (AID, BK128): split W / WS layout (aid_pack.py sx_offsets, gen_moe_ksp.py SX=1): W TDM'd as 2 rows x 2048 B
# (row stride 32 KiB) a wave a step, LDS W rows 2048 B apart (8 x 2048 B), the 8 x 128 B scales of the step at
# OFF_WS = 16384 (X / XS / stage size unchanged), loaded by waves 2, 3 with one per-lane async op (32 lanes x 16 B:
# the 4 n32 rows of their 128-column block) from kernarg ws, while waves 0, 1 load XS: one async op a wave a step.
SX = "--sx" in sys.argv
# --bf (track_bf): barrier-free pair (the down pass is enqueued without the AQL barrier bit behind the up pass).
# Kernargs +104 flags (u32 [max_tiles][NPID_up][4] + error word at max_tiles * 256 B), +112 epoch (u32, new each layer,
# never 0, the same for the up and the down pass of a layer).
#   up   output stores at device scope; after s_wait_storecnt 0 every wave stores the epoch to flags[tile][pid_n][wave]
#   down after its first W TDM op, every wave polls the 64 flags of its tile (2 a lane, device-scope loads, s_sleep
#        between polls) until all hold the epoch, then loads X / XS. Bounded: after BF_POLLS polls it stores
#        0xdead0000 | tile to the error word and goes on (wrong output, no hang).
# No cache invalidate after the poll: the last reads of the up output (the down pass of the layer before) precede a
# barrier + agent-scope acquire, which precedes the up pass (as gen/gen_moe_df.py). Deadlock-free: one queue, in-order
# dispatch: every up workgroup is dispatched before the first down workgroup, and up waits for nothing.
BF = "--bf" in sys.argv
BF_POLLS = 1 << 18
# --cs (track_cs; --sx without --eperm): column-split layout (aid_pack.py cs_offsets, gen_moe_ksp.py CS=1, packer mode 3):
# 128-column block nb homed on AID (nb >> 1) & 1, so the 256-column tile pid_n lives on AID pid_n & 1. Layout = the SX
# layout of 2E virtual experts (p = 2e + h, pair m = e, block nb' = ((nb >> 2) << 1) | (nb & 1)). WGs of AID a (rank r)
# take tile r / (NPID/2), pid_n 2 (r % (NPID/2)) + a over all tiles: NPID/2 items a tile on each AID for any routing.
CS = "--cs" in sys.argv
assert not CS or (SX and AIDMAP)
assert not SX or (AID and BK128 and (EPERM != CS) and "--bm128" not in sys.argv)
if BK128:
    NST, OVLP = 4, False
assert NST in (2, 3) or (BK128 and NST == 4)

BM128 = "--bm128" in sys.argv        # BM 128: 8 waves as 4 x 2 (same 32 x 128 wave tile), 2 WGs/CU (BK128 only)
assert not BM128 or BK128
BM, BN, BK = (128 if BM128 else 64), 256, (128 if BK128 else 256)
NWV = BM // 16                                    # waves: 4 | 8
RW = 8 // NWV                                     # n32 W rows a wave TDMs: 2 | 1
N_DIM, K_DIM = (4096, 8192) if UP else (8192, 4096)
WR_M, WR_N = 32, BN // 2                          # wave tile 32 x 128 (waves 2 | 4 along M, 2 along N)
MI, NJ, NK = WR_M // 16, WR_N // 16, K_DIM // BK  # 2, 8, 32|16
NPID = N_DIM // BN                                # 16|32 N tiles per M tile

UNIT = 2176                                       # packed (n32, k128) unit
UNIT2 = 2 * UNIT                                  # one n32 row's K step (2 units)
KC = K_DIM // 128
# aid_pack.geom: steps (k128 units) a K quarter, full 7-slot sets a quarter, tail units a quarter, quarters a tail set
LNS = (K_DIM // 4) // 128
LF, LR = LNS // 7, LNS % 7
LQ = 7 // LR if LR else 4
NSETS = 4 * LF + (-(-4 // LQ) if LR else 0)
if SX:  # 8 steps of 2048 B a granule: block = pair block + kc / 8, slot kc % 8
    NSETS = KC // 8
    GPE, BPP = K_DIM // 4096, N_DIM * K_DIM >> 21  # WS granules an (expert, 128-col block); WS blocks a pair
WU = 2048 if SX else UNIT  # LDS / TDM bytes of one (n32 row, k128) W unit
OFF_WS = 8 * 2048  # SX: scales of the step's 8 n32 rows
TPS = 3 if AID and not BK128 else 2                             # TDM ops a stage a wave (AID: one per k128 unit + X)
assert NST * TPS <= 8
ROWB = KC * UNIT                                  # bytes per n32 row of one expert
ESTR = (N_DIM // 32) * ROWB                       # bytes per expert
W_BYTES = (BN // 32) * UNIT * (BK // 128)         # 34816 | 17408 (W + WS)
if BK128:  # X rows of 128 B, PAD256 adds 16 B after every 2 rows: row r at r*128 + (r>>1)*16 (conflict-free b128 reads)
    X_STR, X_BYTES = None, BM * 128 + (BM // 2) * 16  # 8704
    SBK, XS_BYTES = 8, BM * 8                     # XS: the 8 B of a step pair (2 x 4 scales) a row, in every stage
else:
    X_STR, X_BYTES = BK + 16, BM * (BK + 16)      # 272, 17408
    SBK, XS_BYTES = BK // 32, BM * (BK // 32)     # 8, 512
OFF_W = 0
OFF_X = OFF_W + W_BYTES                           # 34816
OFF_XS = OFF_X + X_BYTES                          # 52224
STAGE = OFF_XS + XS_BYTES                         # 52736
LDS = NST * STAGE                                 # NST 2: 105472 B, 3 WGs/CU; NST 3: 158208 B, 2; BK128: 106496 B, 3
assert LDS <= 160 * 1024 and (NST == 3 or BM128 or 3 * LDS <= 320 * 1024)

TDM_DW0_NOPAD = 0x00000000
TDM_DW0_PAD256 = 0x07500000

W_REG, X_REG, WS_REG, XS_REG = 16, 80, 112, 116
# stage 0 reads straight from the base registers v3..v6 (free after setup), stages 1, 2 from v118..v125
V_W_ST, V_X_ST, V_WS_ST, V_XS_ST = [3, 118, 119], [4, 120, 121], [5, 122, 123], [6, 124, 125]
if BK128:  # stages 0, 1 off v3..v6, stages 2, 3 off v118..v121 (= base + 2 * STAGE); the odd stage adds STAGE to the offset
    V_W_ST, V_X_ST, V_WS_ST, V_XS_ST = [3, 3, 118, 118], [4, 4, 119, 119], [5, 5, 120, 120], [6, 6, 121, 121]
    if BM128:  # XS offsets would pass 64 KiB in odd stages: one XS base a stage (v122 = +STAGE, v123 = +3 STAGE)
        V_XS_ST = [6, 122, 121, 123]


def soff(st):
    return (st % 2) * STAGE if BK128 else 0
ACC = 128
VGPRS = 256
SCOPE = ", M_SCOPE_DEV" if BF else ""
# --bf down: XS loads at device scope. An XS row (128 B) holds the scales of all 16 up column tiles, written 8 B at a
# time by 16 workgroups on several XCCs: a partial-line store can leave the line in the writer's L2 merged with the
# bytes of that moment, which a down workgroup on that XCC could hit (seen in the ksp pair); the barrier's acquire
# would drop it. (--bf-xsn: normal scope, experiment.)
XS_SCOPE = ", M_SCOPE_DEV" if BF and not UP and "--bf-xs-dev" in sys.argv else ""
# --xsl: inter scales as [tile][pid_n (16)][64 rows][8 B] (the up's YS, the down's XS), so every 128-B line (16 rows of
# one up column tile) is written by one up workgroup only: no line holds bytes of workgroups on other XCCs. The down
# reads step pair kp at block kp (+512 B a pair instead of +8). Same bytes in all, only the order differs.
XSL = "--xsl" in sys.argv
assert not XSL or (BK128 and not BM128 and BN == 256)

S_Y, S_YS, S_X, S_XS = 4, 6, 8, 10
S_W, S_WS, S_TILEE = 12, 14, 16
S_META, S_MAXT, S_NX = 20, 22, 23
S_CNT = 31                      # down: TileCnt[tile]
S_TCNT = 78                     # down: tilecnt pointer s[78:79]
S_WAVE, S_WM, S_WN = 24, 25, 26
S_TILE, S_PIDN, S_EXPT, S_KI = 27, 28, 29, 30
S_DW0, S_DW1 = 32, 36
S_DX0, S_DX1 = 44, 48
S_LDS_W, S_LDS_X = 68, 69
S_T0, S_T1, S_T2, S_T3 = 72, 73, 74, 75
S_X16_LO, S_X16_HI = 76, 77
S_DU = 80                       # AID: second W TDM op's DW0 group s[80:83]
S_PB, S_EH, S_ROW, S_LK = 84, 85, 86, 87   # AID: pair-block offset, e & 1, wave's row offset, next step to load
S_PH = 88                       # AID: s[88:89] chunk-phase mask (u64)
S_WPH = 90                      # AID: s[90:91] kernarg wphase
S_U0, S_U1, S_A, S_B = 92, 93, 94, 95

out = []


def e(s=""):
    out.append(s)


def acc_reg(i, j):
    return ACC + 8 * (i * NJ + j)


# LDS W region of wave-half wn = the loads of waves 2wn, 2wn+1 (8704 B each). Plain: a wave's 2 n32 rows x 2 units
# (row-major). AID: [kh][row] (each TDM op brings one k128 unit of both rows, rows 32 KiB apart in HBM).
def w_off(j, kh):   # n16 group j of the wave-half's 8, k half kh
    if SX:
        return j * 1024
    if BK128:       # 8 n32 rows x 1 unit, row-major (wave w's TDM brings rows 2w, 2w+1)
        return (j // 2) * UNIT + (j % 2) * 1024
    if AID:
        return (j // 4) * 2 * UNIT2 + kh * UNIT2 + ((j // 2) % 2) * UNIT + (j % 2) * 1024
    return (j // 2) * UNIT2 + kh * UNIT + (j % 2) * 1024


def ws_off(js, kh):
    if SX:
        return js * 128
    if BK128:
        return js * UNIT
    if AID:
        return (js // 2) * 2 * UNIT2 + kh * UNIT2 + (js % 2) * UNIT
    return js * UNIT2 + kh * UNIT


WAIT_VA_VDST0 = "    G1250_S_WAIT_ALU 0x0f9f"
WAIT_VM_VSRC0 = "    G1250_S_WAIT_ALU 0xff83"


def emit_pk_mul(vdst, v0, v1):
    e(f"    dd 0x{0xCC284000 | vdst:08x}, 0x{0x1A000000 | (256 + v0) | ((256 + v1) << 9):08x}")


def emit_pk_bcast_mul(vdst, vscalar, vvec):
    e(f"    dd 0x{0xCC284000 | vdst:08x}, 0x{0x12000000 | (256 + vscalar) | ((256 + vvec) << 9):08x}")


def emit_max3(vdst, v0, v1, v2):
    e(f"    dd 0x{0xD62A0000 | vdst:08x}, 0x{(256 + v0) | ((256 + v1) << 9) | ((256 + v2) << 18):08x}")


def emit_max_num(vdst, v0, v1):
    e(f"    dd 0x{0x2C000000 | (vdst << 17) | (v1 << 9) | (256 + v0):08x}")


def emit_x16(vdst, vsrc):
    e(f"    dd 0x{0xD65C0000 | vdst:08x}, 0x{(256 + vsrc) | (S_X16_LO << 9) | (S_X16_HI << 18):08x}")


def emit_unit_off_sx(dst, k):
    """SX: dst = W offset of k128 step k of this wave's first n32 row: block = PB + (k >> 3) << 17, half = (e' & 1) ^
    parity(block & 0x4920000) ^ phase bit (block >> 25), + row + (k & 7) * 2048."""
    T1, T2, A = S_T1, S_T2, S_A
    e(f"    R4_S_LSHR_B32 {A}, {k}, R_IMM(3)")
    e(f"    R4_S_LSHL_B32 {A}, {A}, R_IMM(17)")
    e(f"    R4_S_ADD_CO_U32 {A}, {A}, {S_PB}")
    e(f"    R4_S_MOV_B32_LIT {T1}, 0x4920000")
    e(f"    R4_S_AND_B32 {T1}, {A}, {T1}")
    e(f"    G1250_S_BCNT1_I32_B32 {T1}, {T1}")
    e(f"    R4_S_XOR_B32 {T1}, {T1}, {S_EH}")
    e(f"    R4_S_LSHR_B32 {T2}, {A}, R_IMM(25)")
    e(f"    G1250_S_LSHR_B64 {T2}, {S_PH}, {T2}")
    e(f"    R4_S_XOR_B32 {T1}, {T1}, {T2}")
    e(f"    R4_S_AND_B32 {T1}, {T1}, R_IMM(1)")
    e(f"    R4_S_LSHL_B32 {T1}, {T1}, R_IMM(14)")
    e(f"    R4_S_ADD_CO_U32 {A}, {A}, {T1}")
    e(f"    R4_S_AND_B32 {T1}, {k}, R_IMM(7)")
    e(f"    R4_S_LSHL_B32 {T1}, {T1}, R_IMM(11)")
    e(f"    R4_S_ADD_CO_U32 {A}, {A}, {T1}")
    e(f"    R4_S_ADD_CO_U32 {dst}, {A}, {S_ROW}")


def emit_unit_off(dst, k):
    """dst = byte offset from W of k128 unit k (SGPR) of this wave's first n32 row (aid_pack.unit_offsets):
    quarter q = k / LNS, j = k % LNS; full: set q*LF + j/7, slot j%7; tail: set 4*LF + q/LQ, slot (q%LQ)*LR + j-7*LF;
    block = PB + set << 17; half = (e & 1) ^ parity(block & 0x4920000) ^ phase bit (block >> 25); + row + slot."""
    T1, T2, T3, A, B = S_T1, S_T2, S_T3, S_A, S_B
    e(f"    R4_S_LSHR_B32 {T1}, {k}, R_IMM({LNS.bit_length() - 1})")   # q
    e(f"    R4_S_AND_B32 {T2}, {k}, R_IMM({LNS - 1})")                 # j
    # tail candidate: A = set, B = slot
    e(f"    R4_S_CMP_GE_U32 {T1}, R_IMM({LQ})")
    e(f"    G1250_S_CSELECT_B32 {T3}, R_IMM(1), R_IMM(0)")              # q >= LQ
    e(f"    R4_S_ADD_CO_U32 {A}, {T3}, R_IMM({4 * LF})")
    e(f"    R4_S_MUL_I32 {T3}, {T3}, R_IMM({LQ})")
    e(f"    R4_S_SUB_CO_U32 {B}, {T1}, {T3}")                           # q % LQ
    e(f"    R4_S_MUL_I32 {B}, {B}, R_IMM({max(LR, 1)})")
    e(f"    R4_S_ADD_CO_U32 {B}, {B}, {T2}")
    e(f"    R4_S_SUB_CO_U32 {B}, {B}, R_IMM({7 * LF})")
    # full candidate: T1 = set, T3 = slot
    if LF == 1:
        e(f"    R4_S_MOV_B32 {T3}, {T2}")
    else:
        e(f"    R4_S_CMP_GE_U32 {T2}, R_IMM(7)")
        e(f"    G1250_S_CSELECT_B32 {T3}, R_IMM(1), R_IMM(0)")
        e(f"    R4_S_MUL_I32 {T1}, {T1}, R_IMM({LF})")
        e(f"    R4_S_ADD_CO_U32 {T1}, {T1}, {T3}")
        e(f"    R4_S_MUL_I32 {T3}, {T3}, R_IMM(7)")
        e(f"    R4_S_SUB_CO_U32 {T3}, {T2}, {T3}")
    e(f"    R4_S_CMP_LT_U32 {T2}, R_IMM({7 * LF})")
    e(f"    G1250_S_CSELECT_B32 {A}, {T1}, {A}")
    e(f"    G1250_S_CSELECT_B32 {B}, {T3}, {B}")
    e(f"    R4_S_MOV_B32_LIT {T1}, {UNIT}")
    e(f"    R4_S_MUL_I32 {B}, {B}, {T1}")
    e(f"    R4_S_LSHL_B32 {A}, {A}, R_IMM(17)")
    e(f"    R4_S_ADD_CO_U32 {A}, {A}, {S_PB}")                          # block offset
    e(f"    R4_S_MOV_B32_LIT {T1}, 0x4920000")
    e(f"    R4_S_AND_B32 {T1}, {A}, {T1}")
    e(f"    G1250_S_BCNT1_I32_B32 {T1}, {T1}")
    e(f"    R4_S_XOR_B32 {T1}, {T1}, {S_EH}")
    e(f"    R4_S_LSHR_B32 {T2}, {A}, R_IMM(25)")
    e(f"    G1250_S_LSHR_B64 {T2}, {S_PH}, {T2}")                       # s[T2:T3] = mask >> chunk
    e(f"    R4_S_XOR_B32 {T1}, {T1}, {T2}")
    e(f"    R4_S_AND_B32 {T1}, {T1}, R_IMM(1)")
    e(f"    R4_S_LSHL_B32 {T1}, {T1}, R_IMM(14)")
    e(f"    R4_S_ADD_CO_U32 {A}, {A}, {T1}")
    e(f"    R4_S_ADD_CO_U32 {A}, {A}, {B}")
    e(f"    R4_S_ADD_CO_U32 {dst}, {A}, {S_ROW}")


def emit_set_addr(d, off):  # TDM DW0 global address = W + off
    e(f"    R4_S_ADD_CO_U32    {d + 2}, {S_W},     {off}")
    e(f"    R4_S_ADD_CO_CI_U32 {d + 3}, {S_W + 1}, R_IMM(0)")
    emit_global_hi_fix(d)


def emit_tdm_stage(st, tag):
    if "notdm" in ABL:
        return
    st_off = st * STAGE
    if AID and BK128:
        (emit_unit_off_sx if SX else emit_unit_off)(S_U0, S_LK)
        e(f"    R4_S_ADD_CO_U32 {S_LK}, {S_LK}, R_IMM(1)")
        e("    G1250_S_WAIT_XCNT 0")
        emit_set_addr(S_DW0, S_U0)
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {st_off}")
        e(f"    R4_S_ADD_CO_U32 {S_DW0 + 1}, {S_LDS_W}, {S_T0}")
        if "now" not in ABL:
            e(f"    G1250_TENSOR_LOAD_TO_LDS {S_DW0}, {S_DW1}")
    elif AID:
        e(f"    R4_S_LSHL_B32 {S_U1}, {S_LK}, R_IMM(1)")
        emit_unit_off(S_U0, S_U1)
        e(f"    R4_S_LSHL_B32 {S_U1}, {S_LK}, R_IMM(1)")
        e(f"    R4_S_ADD_CO_U32 {S_U1}, {S_U1}, R_IMM(1)")
        emit_unit_off(S_U1, S_U1)
        e(f"    R4_S_ADD_CO_U32 {S_LK}, {S_LK}, R_IMM(1)")
        e("    G1250_S_WAIT_XCNT 0")
        emit_set_addr(S_DW0, S_U0)
        emit_set_addr(S_DU, S_U1)
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {st_off}")
        e(f"    R4_S_ADD_CO_U32 {S_DW0 + 1}, {S_LDS_W}, {S_T0}")
        e(f"    R4_S_MOV_B32_LIT {S_T1}, {UNIT2}")
        e(f"    R4_S_ADD_CO_U32 {S_DU + 1}, {S_DW0 + 1}, {S_T1}")
        e(f"    G1250_TENSOR_LOAD_TO_LDS {S_DW0}, {S_DW1}")
        e(f"    G1250_TENSOR_LOAD_TO_LDS {S_DU}, {S_DW1}")
    else:
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {st_off}")
        e(f"    R4_S_ADD_CO_U32 {S_DW0 + 1}, {S_LDS_W}, {S_T0}")
        if "now" not in ABL:
            e(f"    G1250_TENSOR_LOAD_TO_LDS {S_DW0}, {S_DW1}")
        e(f"    R4_S_MOV_B32_LIT {S_T1}, {UNIT * (BK // 128)}")
        e(f"    R4_S_ADD_CO_U32 {S_DW0 + 2}, {S_DW0 + 2}, {S_T1}")
        e(f"    R4_S_ADD_CO_CI_U32 {S_DW0 + 3}, {S_DW0 + 3}, R_IMM(0)")
    if BF and not UP and tag == "pro" and st == 0:
        emit_bf_poll()
    e(f"    R4_S_ADD_CO_U32 {S_DX0 + 1}, {S_LDS_X}, {S_T0}")
    if "nox" not in ABL:
        e(f"    G1250_TENSOR_LOAD_TO_LDS {S_DX0}, {S_DX1}")
    e(f"    R4_S_MOV_B32_LIT {S_T1}, {BK}")
    e(f"    R4_S_ADD_CO_U32 {S_DX0 + 2}, {S_DX0 + 2}, {S_T1}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_DX0 + 3}, {S_DX0 + 3}, R_IMM(0)")
    # XS: waves 0 and 1 load 32 rows each, 8 B (one K step) a lane
    e(f"    R4_S_CMP_LT_U32 {S_WAVE}, R_IMM({BM // 32})")
    e(f"    R4_S_CBRANCH_SCC0 .{'ws' if SX else 'xs_skip'}_{tag}_{st}")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {st_off + OFF_XS}")
    e(f"    R4_V_ADD_NC_U32_E32 11, {S_T0}, 7")
    e(WAIT_VA_VDST0)
    e(f"    G1250_GLOBAL_LOAD_ASYNC_TO_LDS_B64 11, 8, S_NULL, 0{XS_SCOPE}")
    e("    G1250_S_WAIT_XCNT 0")
    e(WAIT_VM_VSRC0)
    if XSL and not UP and st % 2 == 1:  # next pair: next up column tile's block
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {BM * 8}")
        e(f"    R4_S_MOV_B32 {S_T1}, R_IMM(0)")
        e(f"    G1250_V_ADD_NC_U64_E32 8, {S_T0}, 8")
    elif not BK128 or st % 2 == 1:   # BK128: even and odd step of a pair load the same 8 B
        e(f"    G1250_V_ADD_NC_U64_E32 8, R_IMM({SBK}), 8")
    if SX:  # waves 2, 3: the step's scales of their 128-column block (v[8:9] = WS address of the lane, +128 a step)
        e(f"    R4_S_BRANCH .xs_skip_{tag}_{st}")
        e(f".ws_{tag}_{st}:")
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {st_off + OFF_WS}")
        e(f"    R4_V_ADD_NC_U32_E32 11, {S_T0}, 7")
        e(WAIT_VA_VDST0)
        e("    G1250_GLOBAL_LOAD_ASYNC_TO_LDS_B128 11, 8, S_NULL, 0")
        e("    G1250_S_WAIT_XCNT 0")
        e(WAIT_VM_VSRC0)
        e(f"    R4_S_MOV_B32_LIT {S_T0}, 128")
        e(f"    R4_S_MOV_B32 {S_T1}, R_IMM(0)")
        e(f"    G1250_V_ADD_NC_U64_E32 8, {S_T0}, 8")             # s[T0:T1] = 128
    e(f".xs_skip_{tag}_{st}:")


def emit_bf_poll():
    """Down (--bf): wait until flags[tile][0..NPID_up-1][0..3] (64 u32, 256 B) all hold the epoch s98. v0 = lane;
    v16..v18 (W operand registers, unused before the first ds_load) and s99..s101 are free here. Keeps VCC; SCC dead."""
    assert NPID == 32  # down: 4096 / 256 = 16 up column tiles x 4 waves = 64 flags, 2 a lane
    e("    R4_S_MOV_B32 101, S_VCC_LO")
    e(f"    R4_S_LSHL_B32 99, {S_TILE}, R_IMM(8)")
    e("    R4_V_LSHLREV_B32_E32 18, R_IMM(3), 0")
    e("    R4_V_ADD_NC_U32_E32 18, 99, 18")
    e(f"    R4_S_MOV_B32_LIT 100, {BF_POLLS}")
    e(WAIT_VA_VDST0)
    e(".bf_poll:")
    e("    G1250_GLOBAL_LOAD_B64 16, 18, 96, 0, M_SCOPE_DEV")
    e("    G1250_S_WAIT_LOADCNT 0")
    e("    G1250_V_XOR_B32_E32 16, 98, 16")
    e("    G1250_V_XOR_B32_E32 17, 98, 17")
    e("    R4_V_OR_B32_E32 16, R_VSRC(16), 17")
    e("    R4_V_CMP_NE_U32_E32 R_IMM(0), 16")
    e(WAIT_VA_VDST0)
    e("    R4_S_CBRANCH_VCCZ .bf_go")
    e("    R4_S_CMP_EQ_U32 100, R_IMM(0)")
    e("    R4_S_CBRANCH_SCC1 .bf_timeout")
    e("    R4_S_SUB_CO_U32 100, 100, R_IMM(1)")
    e("    R4_COLL_S_SLEEP 2")
    e("    R4_S_BRANCH .bf_poll")
    e(".bf_timeout:")                                 # flags + max_tiles * 256 B <- 0xdead0000 | tile
    e(f"    R4_S_LSHL_B32 99, {S_MAXT}, R_IMM(8)")
    e("    R4_S_MOV_B32 S_EXEC_LO, R_IMM(1)")
    e(f"    R4_S_MOV_B32_LIT 100, 0xDEAD0000")
    e(f"    R4_S_OR_B32 100, 100, {S_TILE}")
    e("    R4_V_MOV_B32_E32 16, 100")
    e("    R4_V_MOV_B32_E32 17, 99")
    e(WAIT_VA_VDST0)
    e("    G1250_GLOBAL_STORE_B32 17, 16, 96, 0, M_SCOPE_DEV")
    e("    R4_S_MOV_B32 S_EXEC_LO, R_NEG(1)")
    e(".bf_go:")
    e("    R4_S_MOV_B32 S_VCC_LO, 101")


def emit_ds_x_scales(kh, st):
    if "nods" in ABL:
        return
    so = soff(st)
    for i in range(MI):
        base_off = so + (i * 2176 if BK128 else i * 16 * X_STR + kh * 128)
        r = X_REG + 16 * i
        for h in range(4):
            e(f"    R4_DS_LOAD_B128 {r + 4 * h}, {V_X_ST[st]}, {base_off + h * 32}")
    for i in range(MI):
        xo = (st % 2) * 4 if BK128 else kh * 4
        e(f"    R4_DS_LOAD_B32 {XS_REG + i}, {V_XS_ST[st]}, {(0 if BM128 else so) + i * 16 * SBK + xo}")
    for js in range(NJ // 2):
        e(f"    R4_DS_LOAD_B32 {WS_REG + js}, {V_WS_ST[st]}, {so + ws_off(js, kh)}")


def _chk_off(o):
    assert 0 <= o < 65536, f"ds offset {o} out of range"
    return o


def emit_ds_w(j, kh, st):
    if "nods" in ABL:
        return
    r = W_REG + 8 * j
    e(f"    R4_DS_LOAD_B128 {r}, {V_W_ST[st]}, {soff(st) + w_off(j, kh)}")
    e(f"    R4_DS_LOAD_B128 {r + 4}, {V_W_ST[st]}, {soff(st) + w_off(j, kh) + 512}")


def emit_ds_w_all(kh, st):
    for j in range(NJ):
        emit_ds_w(j, kh, st)


def emit_wmma_ij(i, j, smods):
    if "nowmma" in ABL:
        return
    r = acc_reg(i, j)
    sm_str = "|".join(smods) if smods else "0"
    e(f"    G1250_V_WMMA_SCALE_F32_16X16X128_F8F6F4 {r}, R_VSRC({W_REG + 8 * j}), R_VSRC({X_REG + 16 * i}), R_VSRC({r}), "
      f"R_VSRC({WS_REG + j // 2}), R_VSRC({XS_REG + i}), WMMA_A_FMT(MATRIX_FMT_FP4), {sm_str}")


def prio(p):
    if PRIO:
        e(f"    dd 0x{0xBFB50000 | p:08x} ; s_setprio {p}")


def emit_kh0_wmmas(st):
    prio(1)
    for j in range(NJ):
        e(f"    R4_S_WAIT_DSCNT {2 * (NJ - 1 - j)}")
        smods = []
        if j % 2 == 1: smods.append("WS_A_SCALE_ROW1")
        smods.append("WS_B_REUSE" if j < NJ - 1 else "WS_A_REUSE")
        emit_wmma_ij(0, j, smods)
    # i=1: j=7..0; with OVLP, kh1's W[j+2] is loaded after the WMMA two steps past the one that read it (WAR)
    for idx_j, j in enumerate(range(NJ - 1, -1, -1)):
        smods = []
        if j % 2 == 1: smods.append("WS_A_SCALE_ROW1")
        if idx_j < NJ - 1: smods.append("WS_B_REUSE")
        emit_wmma_ij(1, j, smods)
        if OVLP and idx_j >= 2:
            emit_ds_w(j + 2, 1, st)
    prio(0)
    if OVLP:
        for jp in (1, 0):
            emit_ds_w(jp, 1, st)


def emit_stage_wait(tag, st):
    """before the step barrier (S_KI already = k+1): stage k+1 must have landed. NST 3: stage k+2 may still be
    in flight (2 TDM ops a wave, 1 XS async on waves 0, 1) iff it was issued, i.e. k+2 < NK."""
    if NST == 4:  # stages k+2, k+3 may be in flight (issued iff < NK)
        e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_KI}, R_IMM(2)")
        e(f"    R4_S_CMP_LT_U32 {S_T0}, R_IMM({NK})")
        e(f"    R4_S_CBRANCH_SCC0 .w1_{tag}_{st}")
        e(f"    G1250_S_WAIT_TENSORCNT {2 * TPS}")
        e("    G1250_S_WAIT_ASYNCCNT 2")
        e(f"    R4_S_BRANCH .wd_{tag}_{st}")
        e(f".w1_{tag}_{st}:")
    if NST >= 3:
        e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_KI}, R_IMM(1)")
        e(f"    R4_S_CMP_LT_U32 {S_T0}, R_IMM({NK})")
        e(f"    R4_S_CBRANCH_SCC0 .wz_{tag}_{st}")
        e(f"    G1250_S_WAIT_TENSORCNT {TPS}")
        e("    G1250_S_WAIT_ASYNCCNT 1")
        e(f"    R4_S_BRANCH .wd_{tag}_{st}")
        e(f".wz_{tag}_{st}:")
    e("    G1250_S_WAIT_TENSORCNT 0")
    e("    G1250_S_WAIT_ASYNCCNT 0")
    if NST >= 3:
        e(f".wd_{tag}_{st}:")


def emit_kh1_wmmas_and_barrier(st, tag):
    emit_ds_x_scales(1, st)
    if OVLP:
        e("    R4_S_WAIT_DSCNT 0")
    else:
        emit_ds_w_all(1, st)
    prio(1)
    for j in range(NJ):
        if not OVLP:
            e(f"    R4_S_WAIT_DSCNT {2 * (NJ - 1 - j)}")
        smods = []
        if j % 2 == 1: smods.append("WS_A_SCALE_ROW1")
        smods.append("WS_B_REUSE" if j < NJ - 1 else "WS_A_REUSE")
        emit_wmma_ij(0, j, smods)
    if SPLITBAR:
        for j in (7, 6):
            smods = ["WS_B_REUSE"]
            if j % 2 == 1: smods.append("WS_A_SCALE_ROW1")
            emit_wmma_ij(1, j, smods)
        prio(0)
        e(f"    R4_S_ADD_CO_U32 {S_KI}, {S_KI}, R_IMM(1)")
        e(f"    R4_S_CMP_LT_U32 {S_KI}, R_IMM({NK})")
        e(f"    R4_S_CBRANCH_SCC0 .tail_{tag}_{st}")
        emit_stage_wait(tag, st)
        e("    G1250_S_BARRIER_SIGNAL R_NEG(1)")
        prio(1)
        for j in (5, 4, 3, 2, 1, 0):
            smods = []
            if j % 2 == 1: smods.append("WS_A_SCALE_ROW1")
            if j > 0: smods.append("WS_B_REUSE")
            emit_wmma_ij(1, j, smods)
        prio(0)
        e("    G1250_S_BARRIER_WAIT 0xffff")
    else:
        for idx_j, j in enumerate(range(NJ - 1, -1, -1)):
            smods = []
            if j % 2 == 1: smods.append("WS_A_SCALE_ROW1")
            if idx_j < NJ - 1: smods.append("WS_B_REUSE")
            emit_wmma_ij(1, j, smods)
        prio(0)
        e(f"    R4_S_ADD_CO_U32 {S_KI}, {S_KI}, R_IMM(1)")
        e(f"    R4_S_CMP_LT_U32 {S_KI}, R_IMM({NK})")
        e("    R4_S_CBRANCH_SCC0 .epilogue")
        emit_stage_wait(tag, st)
        e("    G1250_S_BARRIER_SIGNAL R_NEG(1)")
        e("    G1250_S_BARRIER_WAIT 0xffff")


def emit_global_hi_fix(s):  # TDM DW0 global address hi: 25 bits + valid bit
    e(f"    R4_S_MOV_B32_LIT {S_T0}, 0x01FFFFFF")
    e(f"    R4_S_AND_B32 {s + 3}, {s + 3}, {S_T0}")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, 0x80000000")
    e(f"    R4_S_OR_B32  {s + 3}, {s + 3}, {S_T0}")


def emit_add64_mul(dst, base, sreg, const):  # dst = base + sreg * const (64-bit)
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {const}")
    e(f"    G1250_S_MUL_HI_U32 {S_T1}, {sreg}, {S_T0}")
    e(f"    R4_S_MUL_I32       {S_T2}, {sreg}, {S_T0}")
    e(f"    R4_S_ADD_CO_U32    {dst},     {base},     {S_T2}")
    e(f"    R4_S_ADD_CO_CI_U32 {dst + 1}, {base + 1}, {S_T1}")


# ---- kernel ----
e(f"; {NAME}.asm - MoE A8W4 {'up' if UP else 'down'} BM {BM} BN {BN} BK {BK}, {(320 * 1024) // LDS} WGs/CU, packed W"
  f"{' (AID layout' + (', expert permutation e -> ((e & 31) << 1) | (e >> 5)' if EPERM else '') + (', split W / WS regions' if SX else '') + ')' if AID else ''} (tep4/asm/gen_moe_pf.py)")
e("bits 64")
e('%include "gfx1250_ext.inc"')
KARG = 120 if BF else (96 if UP else 104)
rsrc1 = 0xC00F0000 | (VGPRS // 16 - 1)
e(f"    G1250_KERNEL_DESC_FULL {LDS}, 0, {KARG}, 0x{rsrc1:08x}, 0x00000384, 0x00000520, 0x0408, 0x0000")
e("    G1250_S_SETREG_IMM32_B32 HWREG(26, 0, 2), 0x2")
e("    G1250_S_SETREG_IMM32_B32 HWREG(26, 2, 1), 0x1")
e("    R4_S_MOV_B32 2, S_TTMP9")
e(f"    R4_S_LOAD_B256 {S_Y},    0, 0")
e(f"    R4_S_LOAD_B256 {S_W},    0, 32")
e(f"    R4_S_LOAD_B128 {S_META}, 0, 64")
if not UP:
    e(f"    R4_S_LOAD_B64 {S_TCNT}, 0, 96")
if AID:
    e(f"    R4_S_LOAD_B64 {S_WPH}, 0, 80")
if BF:  # s[96:97] = flags, s98 = epoch (s96..s105 are free in this kernel)
    e("    R4_S_LOAD_B64 96, 0, 104")
    e("    R4_S_LOAD_B32 98, 0, 112")
e("    R4_S_WAIT_KMCNT 0")
e(f"    R4_S_LOAD_B32 {S_T0}, {S_META}, 0")
e("    R4_S_WAIT_KMCNT 0")
sh = NPID.bit_length() - 1
if AID:
    e(f"    R4_S_LOAD_B64 {S_PH}, {S_WPH}, 0")
if AIDMAP:
    # AID a = bit 2 of the virtual XCC id; rank r = (wg >> 3) * 4 + (vxcc & 3) among the AID's G/2 WGs (every aligned
    # group of 8 WGs covers the 8 XCCs once: G % 8 == 0). AID 0 takes tiles [0, m), AID 1 [m, Meta[0]), m = ceil(Meta[0]/2)
    # (tiles of even experts come first, so mostly experts homed on that AID); item r -> tile base + r / NPID, pid_n r % NPID.
    e(f"    dd 0x{0xBE804C87 | (70 << 16):08x} ; s_sendmsg_rtn_b32 s70, sendmsg(MSG_RTN_GET_SE_AID_ID)")
    e("    R4_S_WAIT_KMCNT 0")
    e(f"    G1250_S_BFE_U32 70, 70, S_LIT32, 0x30010")                 # vxcc
    e(f"    R4_S_LSHR_B32 71, 70, R_IMM(2)")                          # AID
    e(f"    R4_S_AND_B32 70, 70, R_IMM(3)")
    e(f"    R4_S_LSHR_B32 {S_T1}, 2, R_IMM(3)")
    e(f"    R4_S_LSHL_B32 {S_T1}, {S_T1}, R_IMM(2)")
    e(f"    R4_S_ADD_CO_U32 70, 70, {S_T1}")                           # rank
    if CS:  # tile r / (NPID/2), pid_n = 2 (r % (NPID/2)) + AID; end tile = Meta[0] (S_T0)
        e(f"    R4_S_LSHR_B32 {S_TILE}, 70, R_IMM({sh - 1})")
        e(f"    R4_S_AND_B32  {S_PIDN}, 70, R_IMM({NPID // 2 - 1})")
        e(f"    R4_S_LSHL_B32 {S_PIDN}, {S_PIDN}, R_IMM(1)")
        e(f"    R4_S_ADD_CO_U32 {S_PIDN}, {S_PIDN}, 71")
    else:
        e(f"    R4_S_ADD_CO_U32 {S_T1}, {S_T0}, R_IMM(1)")
        e(f"    R4_S_LSHR_B32 {S_T1}, {S_T1}, R_IMM(1)")                    # m
        e(f"    R4_S_CMP_EQ_U32 71, R_IMM(0)")
        e(f"    G1250_S_CSELECT_B32 {S_T2}, R_IMM(0), {S_T1}")              # base
        e(f"    G1250_S_CSELECT_B32 {S_T0}, {S_T1}, {S_T0}")                # end
        e(f"    R4_S_LSHR_B32 {S_TILE}, 70, R_IMM({sh})")
        e(f"    R4_S_ADD_CO_U32 {S_TILE}, {S_TILE}, {S_T2}")
        e(f"    R4_S_AND_B32  {S_PIDN}, 70, R_IMM({NPID - 1})")
else:
    e(f"    R4_S_LSHR_B32 {S_TILE}, 2, R_IMM({sh})")
    e(f"    R4_S_AND_B32  {S_PIDN}, 2, R_IMM({NPID - 1})")
e(f"    R4_S_CMP_LT_U32 {S_TILE}, {S_T0}")
e("    R4_S_CBRANCH_SCC1 .active_tile")
e("    R4_S_ENDPGM")
e(".active_tile:")
e(f"    R4_S_LSHL_B32 {S_T0}, {S_TILE}, R_IMM(2)")
e(f"    R4_S_ADD_CO_U32 {S_T2}, {S_TILEE}, {S_T0}")
e(f"    R4_S_ADD_CO_CI_U32 {S_T3}, {S_TILEE + 1}, R_IMM(0)")
e(f"    R4_S_LOAD_B32 {S_EXPT}, {S_T2}, 0")
if not UP:
    e(f"    R4_S_ADD_CO_U32 {S_T2}, {S_TCNT}, {S_T0}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_T3}, {S_TCNT + 1}, R_IMM(0)")
    e(f"    R4_S_LOAD_B32 {S_CNT}, {S_T2}, 0")
e("    R4_S_WAIT_KMCNT 0")
e(f"    G1250_S_BFE_U32 {S_WAVE}, S_TTMP(8), S_LIT32, 0x50019")
e(f"    R4_S_LSHR_B32 {S_WM}, {S_WAVE}, R_IMM(1)")
e(f"    R4_S_AND_B32  {S_WN}, {S_WAVE}, R_IMM(1)")
e("    R4_V_AND_B32_E32 1, R_IMM(15), 0")
e("    R4_V_LSHRREV_B32_E32 2, R_IMM(4), 0")
e("    R4_V_AND_B32_E32 2, R_IMM(1), 2")
e("    R4_V_AND_B32_E32 0, R_IMM(31), 0")

# W TDM: this wave's 2 n32 rows (pid_n*8 + wave*2 + 0..1), 2 units (one K step) each, contiguous in LDS
if AID:
    # pair-block offset ((e >> 1) * N/128 + pid_n * 2 + wave / 2) * NSETS << 17; row offset (wave & 1) * 2 * 32 KiB
    if CS:  # pair m = e, N/256 virtual blocks a pair; nb' = (pid_n & ~1) + wave block; home = pid_n & 1
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {N_DIM // 256}")
        e(f"    R4_S_MUL_I32 {S_PB}, {S_EXPT}, {S_T0}")
        e(f"    R4_S_LSHR_B32 {S_T1}, {S_PIDN}, R_IMM(1)")
        e(f"    R4_S_LSHL_B32 {S_T1}, {S_T1}, R_IMM(1)")
    else:
        if EPERM:  # e' >> 1 = e & 31, e' & 1 = e >> 5
            e(f"    R4_S_AND_B32 {S_PB}, {S_EXPT}, R_IMM(31)")
        else:
            e(f"    R4_S_LSHR_B32 {S_PB}, {S_EXPT}, R_IMM(1)")
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {N_DIM // 128}")
        e(f"    R4_S_MUL_I32 {S_PB}, {S_PB}, {S_T0}")
        e(f"    R4_S_LSHL_B32 {S_T1}, {S_PIDN}, R_IMM(1)")
    e(f"    R4_S_ADD_CO_U32 {S_PB}, {S_PB}, {S_T1}")
    e(f"    R4_S_LSHR_B32 {S_T1}, {S_WAVE}, R_IMM({(4 // RW).bit_length() - 1})")   # block of the wave's first row
    e(f"    R4_S_ADD_CO_U32 {S_PB}, {S_PB}, {S_T1}")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {NSETS}")
    e(f"    R4_S_MUL_I32 {S_PB}, {S_PB}, {S_T0}")
    e(f"    R4_S_LSHL_B32 {S_PB}, {S_PB}, R_IMM(17)")
    if CS:
        e(f"    R4_S_AND_B32 {S_EH}, {S_PIDN}, R_IMM(1)")
    elif EPERM:
        e(f"    R4_S_LSHR_B32 {S_EH}, {S_EXPT}, R_IMM(5)")
    else:
        e(f"    R4_S_AND_B32 {S_EH}, {S_EXPT}, R_IMM(1)")
    e(f"    R4_S_AND_B32 {S_ROW}, {S_WAVE}, R_IMM({4 // RW - 1})")
    e(f"    R4_S_LSHL_B32 {S_ROW}, {S_ROW}, R_IMM({15 + RW - 1})")      # first row * 32 KiB
    e(f"    R4_S_MOV_B32 {S_LK}, R_IMM(0)")
    e(f"    R4_S_MOV_B32 {S_DW0}, R_IMM(1)")
    e(f"    R4_S_MOV_B32 {S_DU}, R_IMM(1)")
    e(f"    R4_S_MOV_B32_LIT {S_DW1},     0x{TDM_DW0_NOPAD:08x}")
    e(f"    R4_S_MOV_B32_LIT {S_DW1 + 1}, {WU << 16}")
    e(f"    R4_S_MOV_B32_LIT {S_DW1 + 2}, {RW << 16}")
    e(f"    R4_S_MOV_B32_LIT {S_DW1 + 3}, {WU << 16}")
    e(f"    R4_S_MOV_B32_LIT {S_DW1 + 4}, {RW}")
    e(f"    R4_S_MOV_B32_LIT {S_DW1 + 5}, 32768")
    e(f"    R4_S_MOV_B32     {S_DW1 + 6}, R_IMM(0)")
    e(f"    R4_S_MOV_B32     {S_DW1 + 7}, R_IMM(0)")
else:
  emit_add64_mul(S_W, S_W, S_EXPT, ESTR)
  e(f"    R4_S_MOV_B32_LIT {S_T0}, {(BN // 32) * ROWB}")
  e(f"    R4_S_MUL_I32 {S_T1}, {S_PIDN}, {S_T0}")
  e(f"    R4_S_MOV_B32_LIT {S_T0}, {RW * ROWB}")
  e(f"    R4_S_MUL_I32 {S_T2}, {S_WAVE}, {S_T0}")
  e(f"    R4_S_ADD_CO_U32 {S_T1}, {S_T1}, {S_T2}")
  e(f"    R4_S_ADD_CO_U32    {S_DW0 + 2}, {S_W},     {S_T1}")
  e(f"    R4_S_ADD_CO_CI_U32 {S_DW0 + 3}, {S_W + 1}, R_IMM(0)")
  e(f"    R4_S_MOV_B32 {S_DW0}, R_IMM(1)")
  emit_global_hi_fix(S_DW0)
  e(f"    R4_S_MOV_B32_LIT {S_DW1},     0x{TDM_DW0_NOPAD:08x}")
  e(f"    R4_S_MOV_B32_LIT {S_DW1 + 1}, {(ROWB << 16) & 0xFFFFFFFF}")
  e(f"    R4_S_MOV_B32_LIT {S_DW1 + 2}, {(RW << 16) | (ROWB >> 16)}")
  e(f"    R4_S_MOV_B32_LIT {S_DW1 + 3}, {(UNIT * (BK // 128)) << 16}")
  e(f"    R4_S_MOV_B32_LIT {S_DW1 + 4}, {RW}")
  e(f"    R4_S_MOV_B32_LIT {S_DW1 + 5}, {ROWB}")
  e(f"    R4_S_MOV_B32     {S_DW1 + 6}, R_IMM(0)")
  e(f"    R4_S_MOV_B32     {S_DW1 + 7}, R_IMM(0)")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {RW * WU * (BK // 128)}")
e(f"    R4_S_MUL_I32 {S_LDS_W}, {S_WAVE}, {S_T0}")

# X TDM: rows tile*64 + wave*16 .. +15 of the pre-gathered X
X_ROWS_W = BM // NWV
e(f"    R4_S_MOV_B32_LIT {S_T0}, {BM * K_DIM}")
e(f"    R4_S_MUL_I32 {S_T1}, {S_TILE}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {X_ROWS_W * K_DIM}")
e(f"    R4_S_MUL_I32 {S_T2}, {S_WAVE}, {S_T0}")
e(f"    R4_S_ADD_CO_U32 {S_T1}, {S_T1}, {S_T2}")
e(f"    R4_S_ADD_CO_U32    {S_DX0 + 2}, {S_X},     {S_T1}")
e(f"    R4_S_ADD_CO_CI_U32 {S_DX0 + 3}, {S_X + 1}, R_IMM(0)")
e(f"    R4_S_MOV_B32 {S_DX0}, R_IMM(1)")
emit_global_hi_fix(S_DX0)
e(f"    R4_S_MOV_B32_LIT {S_DX1},     0x{TDM_DW0_PAD256:08x}")
e(f"    R4_S_MOV_B32_LIT {S_DX1 + 1}, {(K_DIM << 16) & 0xFFFFFFFF}")
e(f"    R4_S_MOV_B32_LIT {S_DX1 + 2}, {(X_ROWS_W << 16) | (K_DIM >> 16)}")
e(f"    R4_S_MOV_B32_LIT {S_DX1 + 3}, {BK << 16}")
e(f"    R4_S_MOV_B32_LIT {S_DX1 + 4}, {X_ROWS_W}")
e(f"    R4_S_MOV_B32_LIT {S_DX1 + 5}, {K_DIM}")
e(f"    R4_S_MOV_B32     {S_DX1 + 6}, R_IMM(0)")
e(f"    R4_S_MOV_B32     {S_DX1 + 7}, R_IMM(0)")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {2176 if BK128 else X_ROWS_W * X_STR}")
e(f"    R4_S_MUL_I32 {S_T1}, {S_WAVE}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {OFF_X}")
e(f"    R4_S_ADD_CO_U32 {S_LDS_X}, {S_T0}, {S_T1}")

# XS (waves 0, 1): v[8:9] = XS + (tile*64 + wave*32 + lane) * K/32; LDS v7 = OFF_XS(stage) + wave*256 + lane*8
e(f"    R4_S_MOV_B32_LIT {S_T0}, {BM * (K_DIM // 32)}")
e(f"    R4_S_MUL_I32 {S_T1}, {S_TILE}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {32 * (8 if XSL and not UP else K_DIM // 32)}")
e(f"    R4_S_MUL_I32 {S_T2}, {S_WAVE}, {S_T0}")
e(f"    R4_S_ADD_CO_U32 {S_T1}, {S_T1}, {S_T2}")
e(f"    R4_S_ADD_CO_U32    {S_T2}, {S_XS},     {S_T1}")
e(f"    R4_S_ADD_CO_CI_U32 {S_T3}, {S_XS + 1}, R_IMM(0)")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {8 if XSL and not UP else K_DIM // 32}")
e(f"    R4_V_MUL_LO_U32 12, R_VSRC(0), {S_T0}")
e("    R4_V_MOV_B32_E32 13, R_IMM(0)")
e(f"    R4_V_MOV_B32_E32 8, {S_T2}")
e(f"    R4_V_MOV_B32_E32 9, {S_T3}")
e("    G1250_V_ADD_NC_U64_E32 8, R_VSRC(8), 12")
e(f"    R4_S_LSHL_B32 {S_T0}, {S_WAVE}, R_IMM(8)")
e("    R4_V_LSHLREV_B32_E32 7, R_IMM(3), 0")
e(f"    R4_V_ADD_NC_U32_E32 7, {S_T0}, 7")
if SX:
    # waves 2, 3 load the scales of 128-column block nb = pid_n * 2 + (wave & 1) instead of XS: v7 = (wave & 1) * 512
    # + lane * 16 (row lane / 8, chunk lane % 8), v[8:9] = ws address of the lane (aid_pack.sx_offsets): block
    # (WSR + (m * BPP + nb * GPE / 4) << 17), half home ^ parity ^ chunk phase, granule (nb * GPE) % 4 at 32 KiB,
    # lane: t = row * K -> t + (t & ~16383) + chunk * 16
    e(f"    R4_S_CMP_LT_U32 {S_WAVE}, R_IMM({BM // 32})")
    e("    R4_S_CBRANCH_SCC1 .ws_setup_done")
    if CS:  # pair m = e (BPP / 2 blocks), block nb' = (pid_n & ~1) + (wave & 1)
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {BPP // 2}")
        e(f"    R4_S_MUL_I32 {S_A}, {S_EXPT}, {S_T0}")
        e(f"    R4_S_LSHR_B32 {S_B}, {S_PIDN}, R_IMM(1)")
        e(f"    R4_S_LSHL_B32 {S_B}, {S_B}, R_IMM(1)")
    else:
        e(f"    R4_S_AND_B32 {S_A}, {S_EXPT}, R_IMM(31)")
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {BPP}")
        e(f"    R4_S_MUL_I32 {S_A}, {S_A}, {S_T0}")
        e(f"    R4_S_LSHL_B32 {S_B}, {S_PIDN}, R_IMM(1)")
    e(f"    R4_S_AND_B32 {S_T0}, {S_WAVE}, R_IMM(1)")
    e(f"    R4_S_ADD_CO_U32 {S_B}, {S_B}, {S_T0}")                       # nb
    e(f"    R4_S_LSHR_B32 {S_T0}, {S_B}, R_IMM({(4 // GPE).bit_length() - 1})")
    e(f"    R4_S_ADD_CO_U32 {S_A}, {S_A}, {S_T0}")
    e(f"    R4_S_LSHL_B32 {S_A}, {S_A}, R_IMM(17)")
    e(f"    R4_S_SUB_CO_U32 {S_T0}, {S_WS}, {S_W}")                      # WS region offset (ws - w)
    e(f"    R4_S_ADD_CO_U32 {S_A}, {S_A}, {S_T0}")                       # block offset in the buffer
    e(f"    R4_S_MOV_B32_LIT {S_T1}, 0x4920000")
    e(f"    R4_S_AND_B32 {S_T1}, {S_A}, {S_T1}")
    e(f"    G1250_S_BCNT1_I32_B32 {S_T1}, {S_T1}")
    e(f"    R4_S_XOR_B32 {S_T1}, {S_T1}, {S_EH}")
    e(f"    R4_S_LSHR_B32 {S_T2}, {S_A}, R_IMM(25)")
    e(f"    G1250_S_LSHR_B64 {S_T2}, {S_PH}, {S_T2}")
    e(f"    R4_S_XOR_B32 {S_T1}, {S_T1}, {S_T2}")
    e(f"    R4_S_AND_B32 {S_T1}, {S_T1}, R_IMM(1)")
    e(f"    R4_S_LSHL_B32 {S_T1}, {S_T1}, R_IMM(14)")
    e(f"    R4_S_ADD_CO_U32 {S_A}, {S_A}, {S_T1}")
    if GPE < 4:
        e(f"    R4_S_AND_B32 {S_T0}, {S_B}, R_IMM({4 // GPE - 1})")
        e(f"    R4_S_LSHL_B32 {S_T0}, {S_T0}, R_IMM({15 + GPE.bit_length() - 1})")
        e(f"    R4_S_ADD_CO_U32 {S_A}, {S_A}, {S_T0}")
    e(f"    R4_S_ADD_CO_U32    {S_T2}, {S_W},     {S_A}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_T3}, {S_W + 1}, R_IMM(0)")
    e("    R4_V_LSHRREV_B32_E32 12, R_IMM(3), 0")
    e(f"    R4_V_LSHLREV_B32_E32 12, R_IMM({K_DIM.bit_length() - 1}), 12")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, 0xFFFFC000")
    e(f"    R4_V_AND_B32_E32 13, {S_T0}, 12")
    e("    R4_V_ADD_NC_U32_E32 12, R_VSRC(12), 13")
    e("    R4_V_AND_B32_E32 13, R_IMM(7), 0")
    e("    R4_V_LSHLREV_B32_E32 13, R_IMM(4), 13")
    e("    R4_V_ADD_NC_U32_E32 12, R_VSRC(12), 13")
    e("    R4_V_MOV_B32_E32 13, R_IMM(0)")
    e(f"    R4_V_MOV_B32_E32 8, {S_T2}")
    e(f"    R4_V_MOV_B32_E32 9, {S_T3}")
    e("    G1250_V_ADD_NC_U64_E32 8, R_VSRC(8), 12")
    e(f"    R4_S_AND_B32 {S_T0}, {S_WAVE}, R_IMM(1)")
    e(f"    R4_S_LSHL_B32 {S_T0}, {S_T0}, R_IMM(9)")
    e("    R4_V_LSHLREV_B32_E32 7, R_IMM(4), 0")
    e(f"    R4_V_ADD_NC_U32_E32 7, {S_T0}, 7")
    e(".ws_setup_done:")

# LDS read bases: v3 = W (wn's 4 n32 rows) + lane*16, v4 = X, v5 = WS (unit + 2048) + lane*4, v6 = XS
e(f"    R4_S_MOV_B32_LIT {S_T0}, {(NJ // 2) * WU * (BK // 128)}")
e(f"    R4_S_MUL_I32 {S_T0}, {S_WN}, {S_T0}")
e("    R4_V_LSHLREV_B32_E32 3, R_IMM(4), 0")
e(f"    R4_V_ADD_NC_U32_E32 3, {S_T0}, 3")
if SX:  # v5 = OFF_WS + wn * 4 rows * 128 B + lane * 4
    e(f"    R4_S_LSHL_B32 {S_T0}, {S_WN}, R_IMM(9)")
    e(f"    R4_S_MOV_B32_LIT {S_T1}, {OFF_WS}")
else:
    e(f"    R4_S_MOV_B32_LIT {S_T1}, 2048")
e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_T0}, {S_T1}")
e("    R4_V_LSHLREV_B32_E32 5, R_IMM(2), 0")
e(f"    R4_V_ADD_NC_U32_E32 5, {S_T0}, 5")

if BK128:   # row wm*32 + lr at row*128 + (row >> 1)*16, + half*16
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {32 * 128 + 16 * 16}")
    e(f"    R4_S_MUL_I32 {S_T0}, {S_WM}, {S_T0}")
    e("    R4_V_LSHLREV_B32_E32 4, R_IMM(7), 1")
    e("    R4_V_LSHRREV_B32_E32 11, R_IMM(1), 1")
    e("    R4_V_LSHLREV_B32_E32 11, R_IMM(4), 11")
    e("    R4_V_ADD_NC_U32_E32 4, R_VSRC(4), 11")
else:
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {WR_M * X_STR}")
    e(f"    R4_S_MUL_I32 {S_T0}, {S_WM}, {S_T0}")
    e(f"    R4_S_MOV_B32_LIT {S_T1}, {X_STR}")
    e(f"    R4_V_MUL_LO_U32 4, R_VSRC(1), {S_T1}")
e("    R4_V_LSHLREV_B32_E32 11, R_IMM(4), 2")
e("    R4_V_ADD_NC_U32_E32 4, R_VSRC(4), 11")
e(f"    R4_V_ADD_NC_U32_E32 4, {S_T0}, 4")
e(f"    R4_S_MOV_B32_LIT {S_T0}, {OFF_X}")
e(f"    R4_V_ADD_NC_U32_E32 4, {S_T0}, 4")

e(f"    R4_S_MOV_B32_LIT {S_T0}, {WR_M * SBK}")
e(f"    R4_S_MUL_I32 {S_T0}, {S_WM}, {S_T0}")
e(f"    R4_S_MOV_B32_LIT {S_T1}, {OFF_XS}")
e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_T0}, {S_T1}")
e("    R4_V_LSHLREV_B32_E32 6, R_IMM(3), 1")
e(f"    R4_V_ADD_NC_U32_E32 6, {S_T0}, 6")

if BM128:
    for st in (1, 3):
        e(f"    R4_S_MOV_B32_LIT {S_T0}, {st * STAGE}")
        e(f"    R4_V_ADD_NC_U32_E32 {V_XS_ST[st]}, {S_T0}, 6")
for st in ([2] if BK128 else range(1, NST)):
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {st * STAGE}")
    e(f"    R4_V_ADD_NC_U32_E32 {V_W_ST[st]},  {S_T0}, 3")
    e(f"    R4_V_ADD_NC_U32_E32 {V_X_ST[st]},  {S_T0}, 4")
    e(f"    R4_V_ADD_NC_U32_E32 {V_WS_ST[st]}, {S_T0}, 5")
    e(f"    R4_V_ADD_NC_U32_E32 {V_XS_ST[st]}, {S_T0}, 6")

for r in range(ACC, ACC + 128):
    e(f"    R4_V_MOV_B32_E32 {r}, R_IMM(0)")

for st in range(NST - 1):  # NK >= 16: stages 0 .. NST-2 always exist
    emit_tdm_stage(st, "pro")
e(WAIT_VA_VDST0)
e(f"    G1250_S_WAIT_TENSORCNT {TPS * (NST - 2)}")
e(f"    G1250_S_WAIT_ASYNCCNT {NST - 2}")
e("    G1250_S_BARRIER_SIGNAL R_NEG(1)")
e("    G1250_S_BARRIER_WAIT 0xffff")
e(f"    R4_S_MOV_B32 {S_KI}, R_IMM(0)")

for st in range(NST):
    e(f".k{st}:")
    e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_KI}, R_IMM({NST - 1})")
    e(f"    R4_S_CMP_LT_U32 {S_T0}, R_IMM({NK})")
    e(f"    R4_S_CBRANCH_SCC0 .notdm_{st}")
    emit_tdm_stage((st + NST - 1) % NST, f"lp{st}")
    e(f".notdm_{st}:")
    if not BK128:  # BK128: a step is one k128 unit (the kh1 half below, which ds_loads its own operands)
        emit_ds_x_scales(0, st)
        emit_ds_w_all(0, st)
        emit_kh0_wmmas(st)
    emit_kh1_wmmas_and_barrier(st, "lp")
e("    R4_S_BRANCH .k0")

if SPLITBAR:
    for st in range(NST):
        e(f".tail_lp_{st}:")
        for j in (5, 4, 3, 2, 1, 0):
            smods = []
            if j % 2 == 1: smods.append("WS_A_SCALE_ROW1")
            if j > 0: smods.append("WS_B_REUSE")
            emit_wmma_ij(1, j, smods)
        e("    R4_S_BRANCH .epilogue")

e(".epilogue:")
if UP:
    # relu^2 + MXFP8 (ceil e8m0 of amax/448) in registers; Y [rows, N] fp8, YS [rows, N/32] e8m0
    e(WAIT_VA_VDST0)
    e(f"    R4_S_MOV_B32_LIT {S_X16_LO}, 0x76543210")
    e(f"    R4_S_MOV_B32_LIT {S_X16_HI}, 0xFEDCBA98")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {BM}")
    e(f"    R4_S_MUL_I32 {S_T0}, {S_TILE}, {S_T0}")
    e(f"    R4_S_MOV_B32_LIT {S_T1}, {WR_M}")
    e(f"    R4_S_MUL_I32 {S_T1}, {S_WM}, {S_T1}")
    e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_T0}, {S_T1}")
    e(f"    R4_S_LSHL_B32 {S_T2}, {S_T0}, R_IMM(12)")
    e(f"    R4_S_LSHR_B32 {S_T3}, {S_T0}, R_IMM(20)")
    e(f"    R4_S_ADD_CO_U32    {S_Y},     {S_Y},     {S_T2}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_Y + 1}, {S_Y + 1}, {S_T3}")
    e(f"    R4_S_LSHL_B32 {S_T1}, {S_PIDN}, R_IMM(8)")
    e(f"    R4_S_LSHL_B32 {S_T2}, {S_WN},   R_IMM(7)")
    e(f"    R4_S_ADD_CO_U32 {S_T1}, {S_T1}, {S_T2}")
    e(f"    R4_S_ADD_CO_U32    {S_Y},     {S_Y},     {S_T1}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_Y + 1}, {S_Y + 1}, R_IMM(0)")
    if XSL:  # YS + tile*BM*128 + pid_n*BM*8 + (wm*WR_M)*8 + wn*4; lanes + row*8
        e(f"    R4_S_MOV_B32_LIT {S_T1}, {BM}")
        e(f"    R4_S_MUL_I32 {S_T1}, {S_TILE}, {S_T1}")
        e(f"    R4_S_LSHL_B32 {S_T2}, {S_T1}, R_IMM(7)")
        e(f"    R4_S_LSHR_B32 {S_T3}, {S_T1}, R_IMM(25)")
        e(f"    R4_S_ADD_CO_U32    {S_YS},     {S_YS},     {S_T2}")
        e(f"    R4_S_ADD_CO_CI_U32 {S_YS + 1}, {S_YS + 1}, {S_T3}")
        e(f"    R4_S_MOV_B32_LIT {S_T1}, {WR_M * 8}")
        e(f"    R4_S_MUL_I32 {S_T1}, {S_WM}, {S_T1}")
        e(f"    R4_S_ADD_CO_U32    {S_YS},     {S_YS},     {S_T1}")
        e(f"    R4_S_ADD_CO_CI_U32 {S_YS + 1}, {S_YS + 1}, R_IMM(0)")
        e(f"    R4_S_MOV_B32_LIT {S_T2}, {BM * 8}")
        e(f"    R4_S_MUL_I32 {S_T1}, {S_PIDN}, {S_T2}")
    else:
        e(f"    R4_S_LSHL_B32 {S_T2}, {S_T0}, R_IMM(7)")
        e(f"    R4_S_LSHR_B32 {S_T3}, {S_T0}, R_IMM(25)")
        e(f"    R4_S_ADD_CO_U32    {S_YS},     {S_YS},     {S_T2}")
        e(f"    R4_S_ADD_CO_CI_U32 {S_YS + 1}, {S_YS + 1}, {S_T3}")
        e(f"    R4_S_LSHL_B32 {S_T1}, {S_PIDN}, R_IMM(3)")
    e(f"    R4_S_LSHL_B32 {S_T2}, {S_WN},   R_IMM(2)")
    e(f"    R4_S_ADD_CO_U32 {S_T1}, {S_T1}, {S_T2}")
    e(f"    R4_S_ADD_CO_U32    {S_YS},     {S_YS},     {S_T1}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_YS + 1}, {S_YS + 1}, R_IMM(0)")
    e("    R4_V_LSHLREV_B32_E32 10, R_IMM(12), 1")
    e("    R4_V_LSHLREV_B32_E32 11, R_IMM(3), 2")
    e("    R4_V_ADD_NC_U32_E32 10, R_VSRC(10), 11")
    e("    R4_V_MOV_B32_E32 11, R_IMM(0)")
    e(f"    R4_V_MOV_B32_E32 20, {S_Y}")
    e(f"    R4_V_MOV_B32_E32 21, {S_Y + 1}")
    e("    G1250_V_ADD_NC_U64_E32 20, R_VSRC(20), 10")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {16 * N_DIM}")
    e(f"    R4_V_MOV_B32_E32 10, {S_T0}")
    e("    R4_V_MOV_B32_E32 11, R_IMM(0)")
    e("    G1250_V_ADD_NC_U64_E32 22, R_VSRC(20), 10")
    e(f"    R4_V_LSHLREV_B32_E32 10, R_IMM({3 if XSL else 7}), 1")
    e("    R4_V_MOV_B32_E32 11, R_IMM(0)")
    e(f"    R4_V_MOV_B32_E32 24, {S_YS}")
    e(f"    R4_V_MOV_B32_E32 25, {S_YS + 1}")
    e("    G1250_V_ADD_NC_U64_E32 24, R_VSRC(24), 10")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {16 * (8 if XSL else N_DIM // 32)}")
    e(f"    R4_V_MOV_B32_E32 10, {S_T0}")
    e("    R4_V_MOV_B32_E32 11, R_IMM(0)")
    e("    G1250_V_ADD_NC_U64_E32 26, R_VSRC(24), 10")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, 0x3B124925")   # 1/448
    e(f"    R4_S_MOV_B32_LIT {S_T1}, 0x007FFFFF")
    e(f"    R4_S_MOV_B32_LIT {S_T2}, 0x7F000000")
    e("    R4_V_MOV_B32_E32 60, R_IMM(0)")
    for i in range(MI):
        y_addr, ys_addr = 20 + i * 2, 24 + i * 2
        e("    R4_V_MOV_B32_E32 30, R_IMM(0)")
        for b in range(4):
            r0, r1 = acc_reg(i, 2 * b), acc_reg(i, 2 * b + 1)
            for r in (r0, r1):
                for v in range(8):
                    emit_max_num(r + v, r + v, 60)
            for r in (r0, r1):
                for v in range(0, 8, 2):
                    emit_pk_mul(r + v, r + v, r + v)
            emit_max3(32, r0 + 0, r0 + 1, r0 + 2)
            emit_max3(33, r0 + 3, r0 + 4, r0 + 5)
            emit_max3(34, r0 + 6, r0 + 7, r1 + 0)
            emit_max3(35, r1 + 1, r1 + 2, r1 + 3)
            emit_max3(32, 32, r1 + 4, r1 + 5)
            emit_max3(33, 33, r1 + 6, r1 + 7)
            emit_max_num(32, 32, 34)
            emit_max_num(33, 33, 35)
            emit_max_num(32, 32, 33)
            emit_x16(33, 32)
            emit_max_num(32, 32, 33)
            e(f"    R4_V_MUL_F32_E32 32, {S_T0}, 32")
            e("    R4_V_LSHRREV_B32_E32 33, R_IMM(23), 32")
            e(f"    R4_S_MOV_B32_LIT {S_T3}, 0xFF")
            e(f"    R4_V_AND_B32_E32 33, {S_T3}, 33")
            e(f"    R4_V_AND_B32_E32 34, {S_T1}, 32")
            e("    R4_V_CMP_NE_U32_E32 R_IMM(0), 34")
            e("    R4_S_MOV_B32 68, S_VCC_LO")
            e(f"    R4_S_MOV_B32_LIT {S_T3}, 254")
            e(f"    R4_V_CMP_GT_U32_E32 {S_T3}, 33")
            e("    R4_S_AND_B32 S_VCC_LO, 68, S_VCC_LO")
            e("    R4_V_ADD_NC_U32_E32 34, R_IMM(1), 33")
            e("    R4_V_CNDMASK_B32_E32 33, R_VSRC(33), 34")
            e("    G1250_V_MAX_U32_E32 33, R_IMM(1), 33")
            if b == 0:
                e("    R4_V_MOV_B32_E32 30, R_VSRC(33)")
            else:
                e(f"    R4_V_LSHLREV_B32_E32 34, R_IMM({b * 8}), 33")
                e("    R4_V_OR_B32_E32 30, R_VSRC(30), 34")
            e("    R4_V_LSHLREV_B32_E32 35, R_IMM(23), 33")
            e(f"    G1250_V_SUB_NC_U32_E32 36, {S_T2}, 35")
            for r in (r0, r1):
                for v in range(0, 8, 2):
                    emit_pk_bcast_mul(r + v, 36, r + v)
            dst = 40 + (b & 1) * 4
            if b >= 2:
                e(WAIT_VM_VSRC0)
            e(f"    G1250_V_CVT_SCALEF32_PK8_FP8_F32 {dst},     R_VSRC({r0}), R_F1, R_IMM(0)")
            e(f"    G1250_V_CVT_SCALEF32_PK8_FP8_F32 {dst + 2}, R_VSRC({r1}), R_F1, R_IMM(0)")
            e(WAIT_VA_VDST0)
            e(f"    G1250_GLOBAL_STORE_B64 {y_addr}, {dst},     S_NULL, {b * 32}{SCOPE}")
            e(f"    G1250_GLOBAL_STORE_B64 {y_addr}, {dst + 2}, S_NULL, {b * 32 + 16}{SCOPE}")
        e(WAIT_VM_VSRC0)
        e("    R4_V_CMP_EQ_U32_E32 R_IMM(0), 2")
        e("    R4_S_AND_SAVEEXEC_B32 69, S_VCC_LO")
        e(WAIT_VA_VDST0)
        e(f"    G1250_GLOBAL_STORE_B32 {ys_addr}, 30, S_NULL, 0{SCOPE}")
        e(WAIT_VM_VSRC0)
        e("    R4_S_MOV_B32 S_EXEC_LO, 69")
else:
    # bf16 Y [rows, N]
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {BM}")
    e(f"    R4_S_MUL_I32 {S_T0}, {S_TILE}, {S_T0}")
    e(f"    R4_S_MOV_B32_LIT {S_T1}, {WR_M}")
    e(f"    R4_S_MUL_I32 {S_T1}, {S_WM}, {S_T1}")
    e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_T0}, {S_T1}")
    e(f"    R4_S_MOV_B32_LIT {S_T1}, {N_DIM * 2}")
    e(f"    G1250_S_MUL_HI_U32 {S_T2}, {S_T0}, {S_T1}")
    e(f"    R4_S_MUL_I32       {S_T3}, {S_T0}, {S_T1}")
    e(f"    R4_S_ADD_CO_U32    {S_Y},     {S_Y},     {S_T3}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_Y + 1}, {S_Y + 1}, {S_T2}")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {BN * 2}")
    e(f"    R4_S_MUL_I32 {S_T0}, {S_PIDN}, {S_T0}")
    e(f"    R4_S_MOV_B32_LIT {S_T1}, {WR_N * 2}")
    e(f"    R4_S_MUL_I32 {S_T1}, {S_WN}, {S_T1}")
    e(f"    R4_S_ADD_CO_U32 {S_T0}, {S_T0}, {S_T1}")
    e(f"    R4_S_ADD_CO_U32    {S_Y},     {S_Y},     {S_T0}")
    e(f"    R4_S_ADD_CO_CI_U32 {S_Y + 1}, {S_Y + 1}, R_IMM(0)")
    e(f"    R4_S_MOV_B32_LIT {S_T0}, {N_DIM * 2}")
    e(f"    R4_V_MUL_LO_U32 10, R_VSRC(1), {S_T0}")
    e("    R4_V_LSHLREV_B32_E32 11, R_IMM(4), 2")
    e("    R4_V_ADD_NC_U32_E32 10, R_VSRC(10), 11")
    e(WAIT_VA_VDST0)
    # live rows: row wm*32 + i*16 + lr of the tile is stored iff it is < TileCnt[tile]
    e(f"    R4_S_LSHL_B32 {S_T1}, {S_WM}, R_IMM(5)")
    e(f"    R4_S_SUB_CO_U32 {S_CNT}, {S_CNT}, {S_T1}")      # live rows left from this wave's first row
    for i in range(MI):
        if i > 0:
            e(f"    R4_S_MOV_B32_LIT {S_T0}, {16 * N_DIM * 2}")
            e(f"    R4_S_ADD_CO_U32    {S_Y},     {S_Y},     {S_T0}")
            e(f"    R4_S_ADD_CO_CI_U32 {S_Y + 1}, {S_Y + 1}, R_IMM(0)")
            e(f"    R4_S_SUB_CO_U32 {S_CNT}, {S_CNT}, R_IMM(16)")
        e(f"    G1250_V_CMP_GT_I32_E32 {S_CNT}, 1")             # vcc = cnt_left > lr
        e("    R4_S_AND_SAVEEXEC_B32 69, S_VCC_LO")
        for j in range(NJ):
            r = acc_reg(i, j)
            dst = 16 + (j & 1) * 4
            if j >= 2:
                e(WAIT_VM_VSRC0)
            for q in range(4):
                e(f"    G1250_V_CVT_PK_BF16_F32 {dst + q}, R_VSRC({r + 2 * q}), R_VSRC({r + 2 * q + 1})")
            e(WAIT_VA_VDST0)
            e(f"    G1250_GLOBAL_STORE_B128 10, {dst}, {S_Y}, {j * 32}")
        e(WAIT_VM_VSRC0)
        e("    R4_S_MOV_B32 S_EXEC_LO, 69")

e("    R4_S_WAIT_STORECNT 0")
if BF and UP:  # the wave's output is visible device-wide: flags[(tile * NPID + pid_n) * 4 + wave] <- epoch
    e(f"    R4_S_LSHL_B32 99, {S_TILE}, R_IMM({NPID.bit_length() - 1})")
    e(f"    R4_S_ADD_CO_U32 99, 99, {S_PIDN}")
    e("    R4_S_LSHL_B32 99, 99, R_IMM(2)")
    e(f"    R4_S_ADD_CO_U32 99, 99, {S_WAVE}")
    e("    R4_S_LSHL_B32 99, 99, R_IMM(2)")
    e("    R4_S_MOV_B32 S_EXEC_LO, R_IMM(1)")
    e("    R4_V_MOV_B32_E32 16, 98")
    e("    R4_V_MOV_B32_E32 17, 99")
    e(WAIT_VA_VDST0)
    e("    G1250_GLOBAL_STORE_B32 17, 16, 96, 0, M_SCOPE_DEV")
e("    R4_S_ENDPGM")
e("    times 4096 dd 0xBF800000")

import re as _re
for _l in out:  # ds offsets are 16 bits
    _m = _re.match(r"\s*R4_DS_LOAD_B\d+ \d+, \d+, (\d+)", _l)
    assert not _m or int(_m.group(1)) < 65536, _l
OUT_DIR.mkdir(parents=True, exist_ok=True)
(OUT_DIR / f"{NAME}.asm").write_text("\n".join(out) + "\n")
P = NAME.upper()
ka = dict(Y=0, YS=8, X=16, XS=24, W=32, WS=40, TILEE=48, TILETOK=56, META=64, MAX_TILES=72, N_X_ROWS=76, WPHASE=80, G=88)
if not UP:
    ka["TILECNT"] = 96
if BF:
    ka["FLAGS"], ka["EPOCH"] = 104, 112
inc = [f"%define {P}_BLOCK_X {32 * NWV}", f"%define {P}_LDS {LDS}", f"%define {P}_KARG_SIZE {KARG}", f"%define {P}_VGPRS {VGPRS}"]
inc += [f"%define {P}_KA_{k} {v}" for k, v in ka.items()]
(OUT_DIR / f"{NAME}.inc").write_text("\n".join(inc) + "\n")
print(f"{NAME}: {KIND} AID {int(AID)}{'+map' if AIDMAP else ''} NST {NST} LDS {LDS} VGPRs {VGPRS} splitbar {SPLITBAR} ovlp {OVLP} prio {PRIO}")
