# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""gen_moe_ksp.py - generator of the hand-written Ergo MoE expert GEMMs (asm/ergo_asm_moe_up, ergo_asm_moe_dn).

Shipped configurations (built by build_moe_ksp.py; every other flag below is an experiment / ablation, default off):
  up   (symbol moe_up_ksp3): PK=1 BK=128 BURST=1 PRE=1 WTH=NT NS=4 AID=1
  down (symbol moe_dn_ksp) : PK=1 BK=128 PRE=1 WTH=NT NS=4 CNT=1 DSKIP=1 MSKIP=1 MZERO=0 DN=1 AID=1
Without AID=1 they are the AID-unaware kernels of 2026-12-22 (W in the plain packed layout, items in grid order).
The serve-engine images ergo_asm_moe_{up,dn}_sv are the same configurations + EPERM=1 (ascending tile order).
Developed as gen_up_ksp3.py (the history below refers to its predecessors gen_up_ks.py / gen_up_ksp.py).

Persistent variant of gen_up_ks.py: hand-written gfx1250 Ergo routed-expert up GEMM, intra-WG K-split,
wave-private (A8W4: MXFP8 X x MXFP4 W, relu^2 -> MXFP8 out).

Same kernargs as tep4's ergo_moe_up_* (96 B) except the last slot: +88 holds G, the grid size (the
Triton profile-scratch pointer, unused). Launch G workgroups of 128 (G = 256: one per CU). Work items
(tile, 128-column block) i = g, g + G, ... < Meta[0] * 32, tile = i % Meta[0], block = i / Meta[0]. With AID=1
the WGs of AID a (G/2 of them, rank r) take i = r, r + G/2, ... over their tile range only (see AID below).

Per item, wave w accumulates the 32 x 128 fp32 partial over its own K quarter (see gen_up_ks.py). The TDM
stream never drains between items: after consuming step s a wave refills that slot with its own step
s + NS, or, at the end of the item, with the NEXT item's step 0..NS-1 (always issued; with no next item
it re-loads the current item's bytes, so the static tensorcnt counts hold on every path). The next item's
TileE / TileTok are loaded at the start of the item and swapped into the live registers right after the
item's last own TDM. Epilogue per item: barrier (WAR on the partial region), partial -> LDS, barrier,
reduce + relu^2 + MXFP8 + stores, overlapping the next item's loads already in flight.
TDM in flight per wave <= 4 * NS <= 8 (more than 10 can hang gfx1250).

usage: python3 gen_up_ksp.py [BK=128] [NS=2] [LA=3] [KINT=0] [OUT=up_ksp.s] [DBG=0] [NOMATH=0]
"""

import sys

P = {"BK": 128, "NS": 2, "LA": 3, "KINT": 0, "FULLBAR": 1, "OUT": "up_ksp3.s"}
for a in sys.argv[1:]:
    k, v = a.split("=")
    P[k] = v if k in ("OUT", "STH", "WTH", "XTH") else int(v)
BK, NS, LA, KINT = P["BK"], P["NS"], P["LA"], P["KINT"]

DN = P.get("DN", 0)  # down projection: Y[rows, 8192] bf16 = inter[rows, 4096] (MXFP8, tile order) x Wd^T (MXFP4)
N, K, BM, BN, WAVES = (8192, 4096, 32, 128, 4) if DN else (4096, 8192, 32, 128, 4)
BM = P.get("BM", BM)  # rows a tile: 32 (shipped) or 64 (two 32-row accumulator sets a wave, one acc bank)
assert BM in (32, 64) or (BM == 16 and not DN)  # BM=16 up (GX, ROLL=2)
SYM = "moe_dn_ksp" if DN else "moe_up_ksp3"
LG = lambda v: v.bit_length() - 1
KW = K // WAVES
NSTEP = KW // BK
CH = BK // 128
NCH = KW // 128
KOFF = BK if KINT else KW
KSTEP = WAVES * BK if KINT else BK
assert BK in (128, 256, 512) and 1 <= NS <= 4 and NSTEP % NS == 0 and NSTEP > NS
assert (1 if P.get("WSA", 0) or (P.get("PK", 0) and not P.get("XT", 0)) else 2) * NS <= 10, (
    "more than 10 TDM ops in flight can hang gfx1250"
)

PK = P.get("PK", 0)  # packed W+WS: [E][N/32][K/128] units of 2176 B = W n16 2r | W n16 2r+1 | WS [32 n][4]
UNIT = 2176
FAKEHOME = P.get("FAKEHOME", 0)  # timing-only W layout (garbage output): 1 mixed homes, 2 all local AID, 3 all remote
assert not FAKEHOME or (PK and BK == 128 and not P.get("ROT", 0)), "FAKEHOME: PK, BK=128 only"
AID = P.get("AID", 0)  # AID-aware HBM locality (README "AID-aware W layout and item mapping"; host side: aid_pack.py)
if AID:
    # MI450: 2 AIDs x 4 XCCs; a 16 KiB HBM granule is homed on AID o14^o17^o20^o23^o26 (o15 / o16 not in the hash).
    # Expert e lives on AID e & 1 and is only computed by WGs on that AID. Its steps sit in 7-slot sets of 4
    # same-home granules (the 4 n32 rows of a step at 32 KiB: one TDM op, row stride 32 KiB); experts (2m, 2m+1)
    # share NSETS 128 KiB blocks per 128-column block, one half (4 granules, o14 = p) each (half p = home ^ parity(o17^o20^o23^o26)
    # of the block offset from W, xor the phase of the block's 32 MiB chunk of W: bit (offset >> 25) of the u64 at
    # kernarg wphase (+80), measured on the actual allocation by iod_probe.hip). Wave w: full sets w*LF ..
    # w*LF+LF-1, then its LR-step tail at slot (w % LQ)*LR of tail set 4*LF + w // LQ.
    LNS = (K // 4) // 128  # steps per wave
    LF, LR = LNS // 7, LNS % 7
    LQ = 7 // LR if LR else 4
    NSETS = 4 * LF + (-(-4 // LQ) if LR else 0)
    if P.get("SX", 0):  # split layout: 8 steps of 2048 B a granule, a wave's K quarter = LF whole sets, no tail
        assert LNS % 8 == 0
        LF, LR, LQ = LNS // 8, 0, 4
        NSETS = 4 * LF
    assert 1 <= LF <= 2, "AID: 7..20 steps a wave (full-set base registers s[30:31], s[66:67])"
    assert PK and BK == 128 and not FAKEHOME, "AID: PK, BK=128"
    assert not (P.get("ROT", 0) or P.get("DTS", 0) or P.get("TSTORE", 0)), "AID: no ROT / DTS / TSTORE"
    assert not (P.get("DBG", 0) or P.get("TIME", 0)), "AID: kernarg +80 is wphase (DBG / TIME use it)"
# EPERM=1 (AID only): local expert e (TileE) reads the W of AID-layout expert e' = ((e & 31) << 1) | (e >> 5), so
# experts 0..31 are homed on AID 0 and 32..63 on AID 1 and ascending tile order matches the AID tile split (the serve
# router emits tiles in ascending expert order; its loader aid_packs local expert e at position e'). TileE feeds
# nothing but the W address: e' >> 1 = e & 31 (expert pair), e' & 1 = e >> 5 (home AID); 0 extra instructions.
EPERM = P.get("EPERM", 0)
assert not EPERM or AID, "EPERM: AID only"
# SX=1 (AID, PK): split W / WS layout (aid_pack.py sx_offsets; README "Split W / WS layout"): one buffer [W region |
# WS region], no padding. The W TDM op loads 4 rows x 2048 B (row stride 32 KiB) to the slot (LDS image = the plain
# non-PK W rows); the scales (4 rows x 128 B a step, n32k4) come with one per-lane async load (global ->
# LDS, 32 lanes x 16 B) from the WS region (kernarg ws, homed on the expert's AID, same o14 halves / chunk phase) to
# slot + 8192, ds_loaded as in the non-PK layout. Same TDM count, one more async op a step, same LDS.
SX = P.get("SX", 0)
SPS, USTR = (8, 2048) if SX else (7, UNIT)  # AID: steps a granule set, bytes a step in a granule
if SX:
    assert AID and PK and BK == 128 and BM in (16, 32) and not P.get("XT", 0) and not P.get("WSA", 0)
    SXP = 66 if LF == 1 else 48  # SGPR pair of the WS async loads (s[66:67] = full set 1 base when LF = 2)
    assert SXP == 66 or not (P.get("MSKIP", 0) or P.get("CNT", 0) or DN), "SX: s48..50 must be free"
    GPE = K // 4096  # 16 KiB WS granules of one (expert, 128-column block)
    BPP = N * K >> 21  # WS blocks (128 KiB) a pair of experts
    assert K % 4096 == 0 and GPE in (1, 2, 4)
ROWB = (2048 if SX else UNIT) * (BK // 128)  # one LDS / TDM row = one N32 super-row of a step
assert not (PK and KINT)
W_BYTES = 4 * ROWB if PK else 8 * BK * 8
WS_OFF, WS_BYTES = (0, W_BYTES) if PK and not SX else (W_BYTES, 4 * BK)  # PK: scale loads address the packed rows
XR = BK + 16
X_OFF, X_BYTES = WS_OFF + WS_BYTES, BM * XR
XS_OFF, XS_BYTES = X_OFF + X_BYTES, BM * (BK // 32)
SLOT = -(-(XS_OFF + XS_BYTES) // 256) * 256
WREG = NS * SLOT
RR = BN * 4 + 16
PREG = BM * RR
P_OFF = WAVES * WREG
DTS = P.get("DN", 0) and P.get("DTS", 0)  # DN: bf16 tile -> LDS stage -> one TDM store per wave (8 rows)
SR = 2 * BN if DTS else BN + (0 if P.get("TSTORE", 0) and not P.get("TPAD", 0) else 16)  # staged output row stride
S_OFF = P_OFF + WAVES * PREG
SS_OFF = S_OFF + BM * SR  # staged scales BM x 4 B
STG = BM * SR + 4 * BM  # one stage buffer; TSTORE double-buffers it (index = acc bank of the tile)
BURST = P.get("BURST", 0)  # keep every output tile staged in LDS (slot k = k-th tile of this WG), write all at the end
assert not (BURST and P.get("TSTORE", 0))
MAXT = min(P.get("MAXT", 9 if BM == 16 else 16), (320 * 1024 - S_OFF) // STG) if BURST else 1  # v31 lanes 2k/2k+1 hold tile k's (row0, block)
LDS = S_OFF + STG * (2 if P.get("TSTORE", 0) or DTS else MAXT)
SPLIT = BM == 64  # BM=64: separate W / X slot rings (NSW TDM W steps, NSX async X steps in flight a wave) and a
# 32-row partial region (the 64-row partial goes through it in two store / reduce passes)
NSW, NSX = (P.get("NSW", NS), P.get("NSX", NS)) if SPLIT else (NS, NS)
if SPLIT:
    assert NSTEP % NSW == 0 and NSTEP % NSX == 0 and NSTEP > NSW and NSTEP > NSX and NSW <= 8
    WSLOT = -(-W_BYTES // 256) * 256  # W slot: packed W + WS of one step
    XSLOT = -(-(X_BYTES + XS_BYTES) // 256) * 256  # X slot: X rows (XR stride) then XS
    XREG = NSW * WSLOT  # X ring offset inside the wave region
    WREG = XREG + NSX * XSLOT
    P_OFF = WAVES * WREG
    PREG = 32 * RR
    S_OFF = P_OFF + WAVES * PREG
    SS_OFF = S_OFF + BM * SR
    MAXT = min(16, (320 * 1024 - S_OFF) // STG) if BURST else 1
    assert MAXT >= 1, "no room for a staged tile"
    LDS = S_OFF + STG * MAXT
if BM == 16:
    assert P.get("GX", 0) and P.get("ROLL", 0) >= 2 and BURST and not P.get("TSTORE", 0) and not DTS
    assert SLOT - (XS_OFF + XS_BYTES) >= 16 * (BK // 32), "XS lanes 16..31 need slot padding"
PADSKIP = P.get("PADSKIP", 0)  # BURST: do not write Y rows whose token is -1 (row-valid mask in v31 lane 2*MAXT+k)
assert not PADSKIP or (BURST and 3 * MAXT <= 32)  # v31: lanes 2k/2k+1 coordinates, lane 2*MAXT+k row mask
VTOK = 253  # TileTok[row0 + lane] of the previous item (loaded at item end, used at staging)
XSKIP = P.get("XSKIP", 0)  # load X / XS rows only for live tokens (valid rows are a prefix of the tile; s27 = count)
assert not XSKIP or (P.get("XV", 1) and not PADSKIP and not P.get("TSTORE", 0) and not P.get("XT", 0))
VNV = 252  # TileTok[next row0 + lane] (loaded in advance_item, counted in swap_in_next)
ROT = P.get("ROT", 0)  # rotate the tile by the N block (uses s49/s50)
assert not ROT or (P.get("PK", 0) and not P.get("XT", 0) and not P.get("TSTORE", 0))
MSKIP = P.get("MSKIP", 0)  # skip the rows-16..31 WMMAs of items with <= 16 live rows (s48 = live rows of this item)
CNT = P.get("CNT", 0)  # live-row count per tile from TileCnt[] (kernarg +96, SMEM) instead of the TileTok vector load
assert not MSKIP or ((XSKIP or CNT) and P.get("PK", 0) and not P.get("XT", 0))
assert not CNT or (P.get("PK", 0) and not P.get("XT", 0))  # s48..55 free
# BF=1 (track_bf): barrier-free pair, the down pass enqueued without the AQL barrier bit behind the up pass.
# Kernargs +104 flags (u32 [max_tiles][32 up blocks][4 waves], error word at max_tiles * 512 B), +112 epoch (u32, new
# each layer, never 0, the same for the up and the down pass of a layer).
#   up   (BURST) output stores at device scope; burst_flush ends with s_wait_storecnt 0 and one store a staged tile of
#        the epoch to flags[tile][block][wave] (wave w wrote rows 8w..8w+7 of every staged tile)
#   down wave w reads only K quarter w of X = up blocks 8w..8w+7: its 32 flags flags[tile][8w..8w+7][0..3] are one u32
#        a lane (128 B). advance_item issues that load for the next item (device scope, v252); swap_in_next waits for it
#        before the next item's X loads, and spins (s_sleep 2, reload) while any lane lacks the epoch. The first
#        item: its W TDM ops + WS loads go out before the check, X / XS after. Bounded: after BF_POLLS polls the wave
#        stores 0xdead0000 | tile to the error word and goes on (wrong output, no hang).
# No cache invalidate after the poll: the last reads of the up output (the down pass of the layer before) precede a
# barrier + agent-scope acquire, which precedes the up pass (gen/gen_moe_df.py). Deadlock-free: one queue, in-order
# dispatch, so every up workgroup is dispatched before the first down workgroup, and up waits for nothing; up (LDS
# 327296 B) and down (289408 B) each take a whole CU, so a spinning down workgroup never shares a CU with an up one.
# Registers: s[22:23] flags (TileTok: unused here), s18 epoch (WS kernarg: dead after s50); down also s10, s11 (YS:
# unused by down), s19; v252 / v253 (VNV / VTOK: XSKIP / PADSKIP only).
BF = P.get("BF", 0)
BF_POLLS = 1 << 18
# XSL=1 (BF pairs): the inter scales (up output, down input XS) in [tile][128-column block][32 rows][4 B] instead of
# [row][K / 32]: one up item's scales are one 128-B line, written by the 4 waves of one workgroup (one XCC), and a
# down step's XS load reads one line (32 lanes x 4 B) instead of 32. Same buffer size (max_tiles * 4096 B).
XSL = P.get("XSL", 0)
XSD = DN and XSL  # this kernel reads XS in the XSL layout (the up kernel's own XS input stays row-major)
SCOPE = " scope:SCOPE_DEV" if BF else ""
assert not XSL or (BF and BM == 32 and BK == 128 and not XSKIP and not P.get("XT", 0) and (DN or BURST))
if BF:
    assert AID and SX and (BM == 32 or (BM == 16 and P.get("GX", 0) and not DN)) and (DN or BURST) and not (XSKIP or PADSKIP or P.get("TIME", 0) or P.get("DBG", 0))
    assert not P.get("XFIRST", 0) and not P.get("EARLYFL", 0)
# QG=1 (BF up): barrier-free hand-over from the fused quant + gather kernel (serve kernels/k_cb_moe_quant_gather_ergo,
# ready mode), the up enqueued without the AQL barrier bit behind it. Kernarg +120 ready (u32 [rows], 0 = off: no
# check, the up waits for nothing), epoch = +112 (the layer epoch: the fused kernel's ready epoch too). Per item, every
# wave checks the 32 rows of its tile before its first X / XS load: row s live (TileTok[s] >= 0) -> ready[s] == epoch;
# pad -> ready[s] != epoch - 1 (a row live in the dispatch before and zeroed in this one). advance_item loads
# TileTok / ready of the next item's tile (v229 / v230, address v228); swap_in_next checks (spin: s_sleep 2, device-scope
# reload). The first item: its W TDM ops go out before the check, WS / X / XS after. Bounded: after QG_POLLS polls the
# wave stores 0xdeb00000 | tile to flags + max_tiles * 512 + 4 and goes on (wrong output, no hang). No cache invalidate
# (the last reads of the gathered X, the up pass of the layer before, precede the router's barrier + acquire).
# Deadlock-free: every fused workgroup is dispatched before the first up workgroup and waits for nothing.
# Registers: s[52:53] ready, s[54:55] TileTok, s51 live-row mask, s75 poll count, s19 temp; v228..v231.
QG = P.get("QG", 0)
QG_POLLS = 1 << 18
assert not QG or (BF and not DN and BM == 32 and not SPLIT)
# GX=1 (up): the up gathers its own X rows. Kernarg x / xs = the UN-gathered MXFP8 X [rows, K] /
# scales [rows, K/32] (token order, k_cb_quant_mxfp8_bf16_ergo), row r of tile t = token TileTok[32 t + r]; a pad row
# (-1) reads row n_x_rows (kernarg +76), which the host keeps X = 0 / XS = 0x7F (one extra row past the live ones).
# Same per-lane async X loads as the pre-gathered path (instruction i: rows 4i..4i+3, lane l: row 4i + l/8, 16-B
# chunk l%8), only the per-lane offsets v236+i now hold tok'*K + chunk*16 - i*4*XR + 4096 (+4096 keeps them >= 0: the
# X base s[34:35] carries -4096) and the XS offset v18 tok'*K/32. advance_item loads the next item's 8 + 1 tokens
# (v244..251, v232; s[52:53] = TileTok + tile * 128); swap_in_next converts them (s_wait_loadcnt 0, s_wait_xcnt 0).
# Registers: s[54:55] TileTok, s[52:53] its tile base, v233 chunk*16 + 4096, v234 (l/8)*4, v235 l*4.
GX = P.get("GX", 0)
GXC = 4096
if GX:
    assert SX and not SPLIT and P.get("XV", 1) and not PADSKIP
    assert not QG and not DN and BM in (16, 32) and BK == 128 and not XSKIP and not P.get("XT", 0) and not CNT and not MSKIP
# TTC=1 (BF down, CNT): the live-row count of a tile from TileTok (router output, ready before the up pass) instead of
# TileCnt (written by the gather / fused kernel, which may still run when the up pass is barrier-free). advance_item
# loads TileTok[next row0 + lane] (v228, address v229); swap_in_next counts the lanes >= 0. Kernarg +96 unused.
TTC = P.get("TTC", 0)
assert not TTC or (DN and CNT)  # (no BF: the plain _sxp down of the gather-up steps, serve --moe-gx)
# CS=1 (SX): column-split layout (aid_pack.py cs_offsets, host packer mode 3). Every expert's 128-column blocks
# alternate AIDs in pairs: block nb is homed on AID h = (nb >> 1) & 1 (256-column runs, so a pf 256-column tile stays on
# one AID). Layout = the SX layout of 2E virtual experts of N/2 columns: virtual position p = 2e + h (pair m = e, no
# expert permutation, EPERM must be off), virtual block nb' = ((nb >> 2) << 1) | (nb & 1). Workgroup_items: the WGs of
# AID a take (tile, nb) over ALL tiles [0, Meta[0]) and the N/256 blocks with (nb >> 1) & 1 == a: workgroup_item i of the
# AID (rank r, r + G/2, ...) is tile i % Meta[0], the (i / Meta[0])-th block of the AID: nb = 2a, 2a+1, 2a+4, 2a+5, ...
# Per-AID workgroup_item counts are Meta[0] * N/256 for any routing; every W / WS byte a workgroup_item reads is homed on
# the reading WG's AID.
CS = P.get("CS", 0)
if CS:
    assert SX and not EPERM and (N // BN) % 4 == 0, "CS: SX, no EPERM"
assert LDS <= 320 * 1024, LDS
assert not DN or (
    P.get("PK", 0)
    and P.get("FULLBAR", 0)
    and not BURST
    and not P.get("TSTORE", 0)
    and not P.get("XT", 0)
    and not XSKIP
    and not PADSKIP
), "DN: PK, FULLBAR, direct bf16 stores"
# ROLL (I-cache: the unrolled 40 KB up + 24 KB down thrash it when they alternate in a chain): inside the item bodies the step-dependent TDM / async addresses come from an
# issue counter (s56 = j of the next refill, 4..19 a body; jj = s56 & 15, the next item's steps after swap_in_next)
# instead of immediates, so the code of every step is the same up to the slot (period NS = 4). The body is cut into
# units at u % 8 == 5 (unit s: the lookahead X group of step s ... step s's u = 4) and units 4..15 become a loop of 3
# iterations over one 4-unit template (text-identical units asserted; swap_in_next guarded by s56 == 16). Same
# instruction stream, same WMMA order; + ~10 SALU an issue. s56..s63 (group-0 gather descriptor) are dead here.
# ROLL=2: also one item body instead of two acc banks: the partial of an item is stored to LDS at its own end
# (barrier + 32 ds_store) instead of at step ST_AT of the next item; bank 0 only.
ROLL = P.get("ROLL", 0)
if ROLL:
    assert AID and SX and PK and P.get("XV", 1) and BM in (16, 32) and NS == 4 and NSTEP == 16 and LF == 2 and CH == 1
    assert not (SPLIT or P.get("XT", 0) or XSKIP or PADSKIP or DN or P.get("TSTORE", 0) or DTS or P.get("DBATCH", 0))
    assert not (P.get("XFIRST", 0) or P.get("NOX", 0) or P.get("NOXS", 0) or P.get("TIME", 0) or ROT)
ROLLB = [False]  # inside an item body: issue addresses from s56
# ONEB=1 (also implied by ROLL=2): the one-body part alone (no address rolling / loop), e.g. for the down
ONEB = ROLL >= 2 or P.get("ONEB", 0)
if ONEB:
    assert BM in (16, 32) and not (SPLIT or P.get("TSTORE", 0) or DTS or P.get("DBATCH", 0) or P.get("EARLYFL", 0))
PAD_CODE = (BK // 4).bit_length() - 2
GX0 = (1 << 20) | (PAD_CODE << 22) | (3 << 25)

VW = [2 + 4 * s for s in range(NS)]
VX = [3 + 4 * s for s in range(NS)]
VWS = [4 + 4 * s for s in range(NS)]
VXS = [5 + 4 * s for s in range(NS)]
VXSOFF, VTMP = 18, 19
VSC = [20, 25]
VX0, VWR, ACC = 32, 96, 128
XB = [VX0, VX0 + 32] if BM in (16, 32) else [VX0, 128]  # X operand base per parity (BM=64: 64 VGPRs each; parity 1 in
# v128..191 = reduce temps, dead whenever the deferred reduce runs: it sits before an odd step's X loads)
if BM == 64:  # slot address VGPRs: W rings (VW, VWS: NSW each), X rings (VX, VXS: NSX each) in v2..13
    VW = [2 + s for s in range(NSW)]
    VWS = [2 + NSW + s for s in range(NSW)]
    VX = [2 + 2 * NSW + s for s in range(NSX)]
    VXS = [2 + 2 * NSW + NSX + s for s in range(NSX)]
    assert 2 + 2 * NSW + 2 * NSX <= 14, "slot VGPRs v2..13"
# BM=64: X scales of rows 32..63 per parity; XS global offset of row 32 + lane; partial-store lane temps
VXS2, VXSOFF2, VST = [14, 15], 228, 229
if BM == 64:
    assert BK == 128 and P.get("XV", 1) and P.get("FULLBAR", 0) and (BURST or DN) and P.get("PK", 0)
    assert NSX * ((BM // 32) * (BK // 16 + 1)) <= 63, "asynccnt"
    assert not (P.get("XT", 0) or P.get("TSTORE", 0) or DTS or P.get("DBATCH", 0) or P.get("ROT", 0))
    assert not (P.get("DBG", 0) or P.get("TIME", 0) or P.get("WSA", 0) or P.get("EARLYFL", 0))
    assert not (XSKIP or PADSKIP or P.get("NOX", 0) or P.get("NOXS", 0))
    assert P.get("RD_AT", 3) % 2 == 1, "BM=64: the reduce must precede an odd (parity-1) step"
VXL, VXG, VWSL, VWSG = 30, 0, 254, 255  # v228..255: untouched by the reduce
MID = 0  # (negative async offsets do not work)  # X async: per-lane LDS address (slot 0), global row/chunk offset
XV = P.get("XV", 1)  # per-instruction X offsets in VGPRs, alternating base pairs (no per-op SGPR rewrite)
XV0 = 236
XT = P.get("XT", 0)  # X via one TDM op per step (needs PK: uses the WS descriptor SGPRs)
assert not XT or P.get("PK", 0)
# SGPRs: s2 next-valid, s3 wave, s4/s5/s6 tile/block/row0 (current), s7 G, s8..s23 kernargs,
# s24 meta, s25 next expert, s26 next block, s27 n_x_rows, s28 next tile, s29 spare,
# s30:31 W, s32:33 WS, s34:35 X, s36:37 XS (wave bases), s38 wave LDS base, s39 partial LDS base,
# s40..63 group1 descs, s64..79 gather indices, s80..95 group0 temps, s96..99 temps, s100..103 temps


out = []
EPI = [False]
BLK = [False]  # inside a deferred block (its ds_loads are not part of the main loop)


def e(s):
    if P.get("FULLBAR", 0) and s.startswith("s_barrier_signal"):
        out.append("\t" + s)
        out.append("\ts_barrier_wait -1")
        return
    if P.get("FULLBAR", 0) and s.startswith("s_barrier_wait"):
        return
    if P.get("NOBAR", 0) and s.startswith("s_barrier"):
        return  # ablation (timing only; results invalid)
    if P.get("NOMATH", 0) and s.startswith(("ds_load", "v_wmma")) and not EPI[0]:
        return
    if P.get("NOWMMA", 0) and s.startswith("v_wmma") and not EPI[0]:  # ablation: keep the LDS reads only
        return
    if P.get("NODS", 0) and s.startswith("ds_load") and not EPI[0] and not BLK[0]:  # ablation: keep WMMA only
        return
    out.append("\t" + s)


def lab(s):
    out.append(s + ":")


def stamp(pt, slot=None, hwid=False, cyc=False):
    """TIME probe: realtime (100 MHz) -> gscratch[(((wg*4+wave)*32 + item)*4 + pt)] (u64); item = v233 or slot."""
    if not P.get("TIME", 0):
        return
    if cyc:  # shader clock cycles instead of realtime
        e("s_get_shader_cycles_u64 s[100:101]")
    elif hwid:  # (SE_AID_ID, HW_ID2) instead of a timestamp
        e("s_sendmsg_rtn_b32 s100, sendmsg(MSG_RTN_GET_SE_AID_ID)")
        e("s_getreg_b32 s101, hwreg(HW_REG_HW_ID2)")
    else:
        e("s_sendmsg_rtn_b64 s[100:101], sendmsg(MSG_RTN_GET_REALTIME)")
    e("s_load_b64 s[96:97], s[0:1], 0x50")
    e("s_lshl_b32 s98, ttmp9, 2")
    e("s_add_co_u32 s98, s98, s3")
    e("s_lshl_b32 s98, s98, 5")
    if slot is None:
        e("v_readfirstlane_b32 s99, v233")
        e("s_min_u32 s99, s99, 30")
        e("s_add_co_u32 s98, s98, s99")
    else:
        e(f"s_add_co_u32 s98, s98, {slot}")
    e("s_lshl_b32 s98, s98, 5")
    e(f"s_add_co_u32 s98, s98, {pt * 8}")
    e("s_mov_b32 s99, 0")
    e("s_wait_kmcnt 0x0")
    e("s_add_nc_u64 s[96:97], s[96:97], s[98:99]")
    e("v_mov_b32 v228, s100")
    e("v_mov_b32 v229, s101")
    e("v_mov_b32 v230, 0")
    e("s_wait_alu depctr_va_vdst(0)")
    e("global_store_b64 v230, v[228:229], s[96:97]")


def advance_item(first=False):
    """(s28, s26) = next item (tile, block); s2 = valid. Invalid -> keep the current item (dummy loads).
    Then start the loads of its expert (s25) and tokens (v30)."""
    T = "s49" if ROT else "s28"  # ROT: s49/s50 = unrotated next/current tile (the item counter)
    # AID: the AID's WGs walk its tile range [s65, s64) (n_a = s89 tiles) with stride G/2 (s7), rank s68
    if first:
        if AID:
            e("s_add_co_u32 s28, s65, s68")
        else:
            e(f"s_mov_b32 {T}, ttmp9")
        e("s_lshl_b32 s26, s69, 1" if CS else "s_mov_b32 s26, 0")  # CS: first block of the AID = 2a
    else:
        e(f"s_add_co_u32 {T}, {'s50' if ROT else 's4'}, s7")
        e("s_mov_b32 s26, s5")
    lab(f".Ladv{len(out)}")
    L = out[-1][:-1]
    e(f"s_cmp_lt_u32 {T}, {'s64' if AID else 's24'}")
    e(f"s_cbranch_scc1 {L}_d")
    e(f"s_sub_co_u32 {T}, {T}, {'s89' if AID else 's24'}")
    if CS:  # next block of the AID: nb + 1 (nb even) or nb + 3 (nb odd)
        e("s_and_b32 s98, s26, 1")
        e("s_lshl_b32 s98, s98, 1")
        e("s_add_co_u32 s26, s26, s98")
    e("s_add_co_u32 s26, s26, 1")
    e(f"s_branch {L}")
    lab(f"{L}_d")
    e(f"s_cmp_lt_u32 s26, {N // BN}")
    e("s_cselect_b32 s2, 1, 0")
    if first:
        e("s_cbranch_scc0 .Lend")
    else:
        e(f"s_cselect_b32 {T}, {T}, {'s50' if ROT else 's4'}")
        e("s_cselect_b32 s26, s26, s5")
    if ROT:  # tile = (unrotated tile + block) mod meta: each WG sees a mix of tiles (heavy / light) over its items
        rs, rd = P.get("ROTS", 1), P.get("ROTD", 1)  # rotation = ROTS * (block // ROTD)
        assert rd & (rd - 1) == 0
        e(f"s_lshr_b32 s98, s26, {rd.bit_length() - 1}")
        e(f"s_mul_i32 s98, s98, {rs}")
        e("s_add_co_u32 s28, s49, s98")
        lab(f"{L}_r")
        e("s_cmp_lt_u32 s28, s24")
        e(f"s_cbranch_scc1 {L}_q")
        e("s_sub_co_u32 s28, s28, s24")
        e(f"s_branch {L}_r")
        lab(f"{L}_q")
    if not P.get("NOXW", 0):
        e("s_wait_xcnt 0x0")
    if first and P.get("PRE", 0):
        e(f"s_cmp_eq_u32 s28, {'s68' if AID else 'ttmp9'}")
        e(f"s_cbranch_scc1 {L}_p")  # s25 already holds TileE[wg]
    e("s_lshl_b32 s98, s28, 2")
    e("s_mov_b32 s99, 0")
    e("s_add_nc_u64 s[96:97], s[20:21], s[98:99]")
    e("s_load_b32 s25, s[96:97], 0x0")
    if first and P.get("PRE", 0):
        lab(f"{L}_p")
    if TTC:  # v228 <- TileTok[next row0 + lane] (counted in swap_in_next)
        e("s_lshl_b32 s54, s28, 7")
        e("v_lshl_add_u32 v229, v1, 2, s54")
        e("s_wait_alu depctr_va_vdst(0)")
        e("global_load_b32 v228, v229, s[52:53]")
    elif CNT:  # s51 <- TileCnt[tile] (own address pair: no race with the TileE load's s[96:97])
        e("s_lshl_b32 s54, s28, 2")
        e("s_mov_b32 s55, 0")
        e("s_add_nc_u64 s[54:55], s[52:53], s[54:55]")
        e("s_load_b32 s51, s[54:55], 0x0")
    elif XSKIP:  # (after the PRE skip target: needed for every item)
        e("s_wait_xcnt 0x0")  # the TileE s_load above may not have consumed s[96:97] yet (else s25 <- a token id)
        e("s_lshl_b32 s98, s28, 7")  # row0 * 4 B
        e("s_mov_b32 s99, 0")
        e("s_add_nc_u64 s[96:97], s[22:23], s[98:99]")
        e(f"v_lshlrev_b32 v{VNV}, 2, v1")
        e("s_wait_alu depctr_va_vdst(0)")
        e(f"global_load_b32 v{VNV}, v{VNV}, s[96:97]")
        e("s_wait_xcnt 0x0")
    if BF and DN:  # flags of the next item's tile (s28) for this wave's K quarter: lane l <- flags[tile][8w + l / 4][l % 4]
        e("s_lshl_b32 s19, s28, 9")
        e("s_lshl_b32 s10, s3, 7")
        e("s_add_co_u32 s19, s19, s10")
        e("v_lshl_add_u32 v253, v1, 2, s19")
        e("s_wait_alu depctr_va_vdst(0)")
        e("global_load_b32 v252, v253, s[22:23] scope:SCOPE_DEV")
    if GX:  # tokens of the next item's tile: v244+i <- TileTok[row0 + 4i + l/8] (X rows), v232 <- TileTok[row0 + l] (XS)
        e(f"s_lshl_b32 s19, s28, {LG(BM * 4)}")
        e("s_add_co_u32 s52, s54, s19")
        e("s_add_co_ci_u32 s53, s55, 0")
        if first:
            e("s_wait_alu depctr_va_vdst(0)")  # v234 / v235 (prologue VALU)
        for i in range(BM // 4):
            e(f"global_load_b32 v{244 + i}, v234, s[52:53] offset:{16 * i}")
        e("global_load_b32 v232, v235, s[52:53]")
    if QG:  # TileTok / ready of the next item's tile, lane l <- row0 + l (ready 0: nothing to check)
        n = len(out)
        e("s_cmp_lg_u64 s[52:53], 0")
        e(f"s_cbranch_scc0 .Lqgl{n}")
        e("s_lshl_b32 s19, s28, 7")
        e("v_lshl_add_u32 v228, v1, 2, s19")
        e("s_wait_alu depctr_va_vdst(0)")
        e("global_load_b32 v229, v228, s[54:55]")
        e("global_load_b32 v230, v228, s[52:53] scope:SCOPE_DEV")
        lab(f".Lqgl{n}")


def qg_check():
    """Up (QG): wait for the loads of advance_item; spin while a live row lacks the epoch s18 or a pad row still holds
    epoch - 1 (bounded). No-op with ready = 0."""
    n = len(out)
    e("s_cmp_lg_u64 s[52:53], 0")
    e(f"s_cbranch_scc0 .Lqgok{n}")
    e("s_wait_loadcnt 0x0")
    e("v_cmp_le_i32_e64 s51, 0, v229")  # live rows
    e(f"s_mov_b32 s75, {QG_POLLS}")
    lab(f".Lqgck{n}")
    e("v_xor_b32 v231, s18, v230")  # live row: != 0 -> not written yet
    e("v_add_nc_u32 v229, 1, v230")
    e("v_xor_b32 v229, s18, v229")  # pad row: 0 -> ready == epoch - 1 (still to be zeroed)
    e("v_min_u32 v229, 1, v229")
    e("v_sub_nc_u32 v229, 1, v229")  # pad row: != 0 -> wait
    e("s_wait_alu depctr_va_sdst(0)")
    e("v_cndmask_b32_e64 v231, v229, v231, s51")
    e("v_cmp_ne_u32_e64 s19, 0, v231")
    e("s_wait_alu depctr_va_sdst(0)")
    e("s_cmp_lg_u32 s19, 0")
    e(f"s_cbranch_scc0 .Lqgok{n}")
    e("s_sub_co_u32 s75, s75, 1")
    e("s_cmp_eq_u32 s75, 0")
    e(f"s_cbranch_scc1 .Lqgto{n}")
    e("s_sleep 2")
    e("s_wait_alu depctr_va_vdst(0)")  # (the VALU reads of v230 above)
    e("global_load_b32 v230, v228, s[52:53] scope:SCOPE_DEV")
    e("s_wait_loadcnt 0x0")
    e(f"s_branch .Lqgck{n}")
    lab(f".Lqgto{n}")  # timeout: flags + max_tiles * 512 B + 4 <- 0xdeb00000 | tile
    e("s_load_b32 s19, s[0:1], 0x48")
    e("s_wait_kmcnt 0x0")
    e("s_lshl_b32 s19, s19, 9")
    e("s_add_co_u32 s19, s19, 4")
    e("s_or_b32 s75, s28, 0xdeb00000")
    e("s_mov_b32 s51, exec_lo")
    e("s_mov_b32 exec_lo, 1")
    e("v_mov_b32 v231, s75")
    e("v_mov_b32 v229, s19")
    e("s_wait_alu depctr_va_vdst(0)")
    e("global_store_b32 v229, v231, s[22:23] scope:SCOPE_DEV")
    e("s_mov_b32 exec_lo, s51")
    lab(f".Lqgok{n}")


def bf_check():
    """Down (BF): wait for the flag load of advance_item; spin while any lane lacks the epoch s18 (bounded)."""
    n = len(out)
    for i, L in enumerate((None, f".Lbfsp{n}")):
        if L:
            e(f"s_mov_b32 s10, {BF_POLLS}")
            lab(L)
            e("s_sleep 2")
            e("s_wait_alu depctr_va_vdst(0)")
            e("global_load_b32 v252, v253, s[22:23] scope:SCOPE_DEV")
        e("s_wait_loadcnt 0x0")
        e("v_xor_b32 v252, s18, v252")
        e("v_cmp_ne_u32_e64 s19, 0, v252")
        e("s_wait_alu depctr_va_sdst(0)")
        e("s_cmp_lg_u32 s19, 0")
        e(f"s_cbranch_scc0 .Lbfok{n}")
    e("s_sub_co_u32 s10, s10, 1")
    e("s_cmp_eq_u32 s10, 0")
    e(f"s_cbranch_scc0 .Lbfsp{n}")
    e("s_load_b32 s10, s[0:1], 0x48")  # timeout: flags + max_tiles * 512 B <- 0xdead0000 | tile
    e("s_wait_kmcnt 0x0")
    e("s_lshl_b32 s10, s10, 9")
    e("s_or_b32 s11, s28, 0xdead0000")
    e("s_mov_b32 s19, exec_lo")
    e("s_mov_b32 exec_lo, 1")
    e("v_mov_b32 v252, s11")
    e("v_mov_b32 v253, s10")
    e("s_wait_alu depctr_va_vdst(0)")
    e("global_store_b32 v253, v252, s[22:23] scope:SCOPE_DEV")
    e("s_mov_b32 exec_lo, s19")
    lab(f".Lbfok{n}")
    if P.get("BFINV", 0):  # acquire (LLVM gfx1250 memory model): drop non-coherent cached lines before reading X / XS
        e("global_inv scope:SCOPE_DEV")
        e("s_wait_loadcnt 0x0")


def swap_in_next(part="all", bfchk=True):
    """Live TDM state (W/WS bases, gather indices, XS row offsets) <- next item. SPLIT: part "w" (W bases, at the
    last own W issue) / "x" (X / XS bases, at the last own X issue)."""
    if BF and DN and bfchk:
        bf_check()
    if QG and bfchk:
        qg_check()
    e("s_wait_kmcnt 0x0")
    if part == "x":
        pass
    elif TTC:  # (in order: the BF flag load of advance_item may stay in flight)
        e(f"s_wait_loadcnt {'0x1' if BF else '0x0'}")
        e("v_cmp_le_i32_e64 s51, 0, v228")
        e("s_wait_alu depctr_va_sdst(0)")
        e("s_bcnt1_i32_b32 s27, s51")  # live rows of the next item's tile
    elif CNT:
        e("s_mov_b32 s27, s51")  # live rows of the next item's tile
    elif XSKIP:
        e("s_wait_loadcnt 0x0")
        e(f"v_cmp_le_i32_e32 vcc_lo, 0, v{VNV}")
        e("s_bcnt1_i32_b32 s27, vcc_lo")  # live rows of the next item's tile
        if P.get("XSKIP32", 0):  # debug: masks always full
            e("s_mov_b32 s27, 32")
    if GX:  # bases without row0 (X: - GXC), per-lane row offsets from the next item's tokens (pad -1 -> n_x_rows s27)
        e(f"s_lshl_b32 s98, s3, {KOFF.bit_length() - 1}")
        e(f"s_sub_co_u32 s98, s98, {GXC}")
        e("s_ashr_i32 s99, s98, 31")
        e("s_add_nc_u64 s[34:35], s[12:13], s[98:99]")
        e("s_mov_b32 s99, 0")
        e(f"s_lshl_b32 s98, s3, {(KOFF // 32).bit_length() - 1}")
        e("s_add_nc_u64 s[36:37], s[14:15], s[98:99]")
        e("s_wait_loadcnt 0x0")
        e("s_wait_xcnt 0x0")  # the async X / XS ops issued so far have read v236..243 / v18
        for i in range(BM // 4):
            e(f"v_min_u32 v{244 + i}, s27, v{244 + i}")
        e("v_min_u32 v232, s27, v232")
        for i in range(BM // 4):
            e(f"v_lshl_add_u32 v{XV0 + i}, v{244 + i}, {LG(K)}, v233")
        e(f"v_lshlrev_b32 v{VXSOFF}, {LG(K // 32)}, v232")
        for i in range(1, BM // 4):
            e(f"v_add_nc_u32 v{XV0 + i}, {-i * 4 * XR}, v{XV0 + i}")
    elif part != "w":
        e("s_mov_b32 s99, 0")
        e(f"s_lshl_b32 s98, s28, {LG(BM * K)}")  # row0 * K (X row bytes)
        e(f"s_lshl_b32 s97, s3, {KOFF.bit_length() - 1}")
        e("s_add_co_u32 s98, s98, s97")
        e("s_add_nc_u64 s[34:35], s[12:13], s[98:99]")
        e(f"s_lshl_b32 s98, s28, {LG(BM * K // 32)}")  # row0 * K/32 (XS row bytes)
        e(f"s_lshl_b32 s97, s3, {LG(KOFF) if XSD else (KOFF // 32).bit_length() - 1}")  # XSL: K quarter = KOFF / 128 lines
        e("s_add_co_u32 s98, s98, s97")
        e("s_add_nc_u64 s[36:37], s[14:15], s[98:99]")
    if part == "x":
        e("s_wait_alu depctr_va_vdst(0)")
        return
    e("s_mov_b32 s99, 0")
    if CS:  # virtual pair m = e, virtual block s75 = nb' = ((nb >> 2) << 1) | (nb & 1), home s74 = (nb >> 1) & 1
        e("s_lshr_b32 s75, s26, 1")
        e("s_and_b32 s75, s75, 0x7ffffffe")
        e("s_and_b32 s74, s26, 1")
        e("s_or_b32 s75, s75, s74")
        e(f"s_mul_i32 s72, s25, {N // BN // 2}")
        e("s_add_co_u32 s72, s72, s75")
        e(f"s_mul_i32 s72, s72, {NSETS}")
        e("s_lshl_b32 s72, s72, 17")  # pair base
        e("s_bfe_u32 s74, s26, 0x10001")  # home AID of the block
    elif AID:  # W bases: s[30:31] full set 0, s[66:67] full set 1, s[70:71] tail (64-bit, from W = s[16:17])
        e("s_and_b32 s72, s25, 31" if EPERM else "s_lshr_b32 s72, s25, 1")  # expert pair (2m, 2m+1) ...
        e(f"s_mul_i32 s72, s72, {N // BN}")
        e("s_add_co_u32 s72, s72, s26")  # ... x 128-column block
        e(f"s_mul_i32 s72, s72, {NSETS}")
        e("s_lshl_b32 s72, s72, 17")  # pair base
        e("s_lshr_b32 s74, s25, 5" if EPERM else "s_and_b32 s74, s25, 1")  # home AID of the expert
    if AID:
        bases = [(30, 0)] + [(66, i) for i in range(1, LF)] + ([(70, None)] if LR else [])
        for reg, i in bases:
            if i is not None:  # full set s3*LF + i
                e(f"s_mul_i32 s73, s3, {LF}")
                if i:
                    e(f"s_add_co_u32 s73, s73, {i}")
            else:  # tail set 4*LF + s3 // LQ (s3 < 4: (s3 * ceil(256 / LQ)) >> 8)
                e(f"s_mul_i32 s73, s3, {-(-256 // LQ)}")
                e("s_lshr_b32 s73, s73, 8")
                e(f"s_mul_i32 s75, s73, {LQ}")
                e("s_sub_co_u32 s75, s3, s75")  # w % LQ
                e(f"s_mul_i32 s75, s75, {LR * USTR}")  # slot offset
                e(f"s_add_co_u32 s73, s73, {4 * LF}")
            e("s_lshl_b32 s73, s73, 17")
            e("s_add_co_u32 s73, s73, s72")  # block offset
            e("s_and_b32 s98, s73, 0x4920000")  # half = home ^ parity(o17 ^ o20 ^ o23 ^ o26)
            e("s_bcnt1_i32_b32 s98, s98")
            e("s_xor_b32 s98, s98, s74")
            e("s_lshr_b32 s96, s73, 25")  # 32 MiB chunk of W
            e("s_lshr_b64 s[96:97], s[90:91], s96")
            e("s_xor_b32 s98, s98, s96")  # its phase
            e("s_and_b32 s98, s98, 1")
            e("s_lshl_b32 s98, s98, 14")
            e("s_add_co_u32 s73, s73, s98")
            if i is None:
                e("s_add_co_u32 s73, s73, s75")
            e(f"s_add_co_u32 s{reg}, s16, s73")
            e(f"s_add_co_ci_u32 s{reg + 1}, s17, 0")
    elif FAKEHOME:  # timing-only fake layout: 128 KiB per (expert, block, wave, set of 7 steps); the 4 rows of a set
        # sit at 32 KiB stride in one granule-home (bits 15/16 are not in the hash), half p*16 KiB selects the home
        nset = -(-(KW // 128) // 7)
        e(f"s_mul_i32 s98, s25, {N // BN}")
        e("s_add_co_u32 s98, s98, s26")
        e("s_lshl_b32 s98, s98, 2")
        e("s_add_co_u32 s98, s98, s3")
        e(f"s_mul_i32 s98, s98, {nset}")
        e("s_lshl_b32 s98, s98, 17")
        for si in range(nset):  # s65+si = p * 16 KiB, p = target ^ parity(o17^o20^o23^o26 of the set's block)
            if FAKEHOME == 1:
                e(f"s_mov_b32 s{65 + si}, 0")
                continue
            e(f"s_add_co_u32 s97, s98, {si << 17:#x}")
            e("s_and_b32 s97, s97, 0x4920000")
            e("s_bcnt1_i32_b32 s97, s97")
            e("s_xor_b32 s97, s97, s64")
            e("s_and_b32 s97, s97, 1")
            e(f"s_lshl_b32 s{65 + si}, s97, 14")
    elif PK:
        _bs = 4 * (K // 128) * UNIT + P.get("BPAD", 0)  # block stride (padding: HBM channel spread test)
        e(f"s_mul_i32 s98, s25, {(N // BN) * _bs + P.get('EPAD', 0)}")  # expert
        e(f"s_mul_i32 s97, s26, {_bs}")  # block: 4 super-rows
        e("s_add_co_u32 s98, s98, s97")
        e(f"s_mul_i32 s97, s3, {(KW // 128) * UNIT}")  # wave K quarter
        e("s_add_co_u32 s98, s98, s97")
    else:
        e("s_lshl_b32 s98, s25, 24")
        e("s_lshl_b32 s97, s26, 19")
        e("s_add_co_u32 s98, s98, s97")
        e(f"s_lshl_b32 s97, s3, {(KOFF * 8).bit_length() - 1}")
        e("s_add_co_u32 s98, s98, s97")
    if not AID:
        e("s_add_nc_u64 s[30:31], s[16:17], s[98:99]")
    if SX:  # WS base s[32:33]: block (pair m, nb * GPE / 4) of the WS region (offset s50 = ws - w), half by home
        # (s74) ^ parity ^ chunk phase, + granule (nb * GPE) % 4 at 32 KiB, + this wave's K quarter (s3 * LNS * 128)
        # CS: pair m = e with BPP / 2 blocks (virtual experts of N/2 columns), block nb' (s75) in place of nb
        NBR = "s75" if CS else "s26"
        if CS:
            e(f"s_mul_i32 s72, s25, {BPP // 2}")
        else:
            e("s_and_b32 s72, s25, 31" if EPERM else "s_lshr_b32 s72, s25, 1")
            e(f"s_mul_i32 s72, s72, {BPP}")
        e(f"s_lshr_b32 s73, {NBR}, {LG(4 // GPE)}")
        e("s_add_co_u32 s72, s72, s73")
        e("s_lshl_b32 s72, s72, 17")
        e("s_add_co_u32 s72, s72, s50")
        e("s_and_b32 s98, s72, 0x4920000")
        e("s_bcnt1_i32_b32 s98, s98")
        e("s_xor_b32 s98, s98, s74")
        e("s_lshr_b32 s96, s72, 25")
        e("s_lshr_b64 s[96:97], s[90:91], s96")
        e("s_xor_b32 s98, s98, s96")
        e("s_and_b32 s98, s98, 1")
        e("s_lshl_b32 s98, s98, 14")
        e("s_add_co_u32 s72, s72, s98")
        if GPE < 4:
            e(f"s_and_b32 s73, {NBR}, {4 // GPE - 1}")
            e(f"s_lshl_b32 s73, s73, {15 + LG(GPE)}")
            e("s_add_co_u32 s72, s72, s73")
        e(f"s_mul_i32 s73, s3, {LNS * 128}")
        e("s_add_co_u32 s72, s72, s73")
        e("s_add_co_u32 s32, s16, s72")
        e("s_add_co_ci_u32 s33, s17, 0")
        e("s_wait_alu depctr_va_vdst(0)")
        return
    e("s_lshl_b32 s98, s25, 20")
    e("s_lshl_b32 s97, s26, 15")
    e("s_add_co_u32 s98, s98, s97")
    e(f"s_lshl_b32 s97, s3, {KOFF.bit_length() - 1}")
    e("s_add_co_u32 s98, s98, s97")
    e("s_add_nc_u64 s[32:33], s[18:19], s[98:99]")
    e("s_wait_alu depctr_va_vdst(0)")


# ------------------------------------------------------------------ prologue
out.append('\t.amdgcn_target "amdgcn-amd-amdhsa--gfx1250"')
out.append(f"\t.text\n\t.globl\t{SYM}\n\t.p2align\t8\n\t.type\t{SYM},@function")
lab(SYM)
if P.get("PF", 0):  # warm the instruction cache: the two unrolled item bodies (~37 KB) miss on their first pass
    e("s_getpc_b64 s[96:97]")
    for i in range(P.get("PFN", 20)):
        e(f"s_prefetch_inst s[96:97], {i * P.get('PFS', 2048):#x}, null, 31")
e("s_load_b512 s[8:23], s[0:1], 0x0")
e("s_load_b128 s[24:27], s[0:1], 0x40")
e("s_load_b32 s7, s[0:1], 0x58")  # G
if AID:
    e("s_load_b64 s[88:89], s[0:1], 0x50")  # wphase: pointer to the u64 chunk-phase mask of W
if CNT:
    e(f"s_load_b64 s[52:53], s[0:1], {'0x38' if TTC else '0x60'}")  # TileCnt (TTC: TileTok)
e("v_and_b32 v0, 0x3ff, v0")
e("v_lshrrev_b32 v1, 5, v0")
e("v_readfirstlane_b32 s3, v1")
if P.get("TIME", 0):
    e("v_mov_b32 v233, 0")
    stamp(0, 31)
    stamp(0, 30, hwid=True)
    stamp(0, 29, cyc=True)
e("v_and_b32 v1, 31, v0")
if GX:  # TileTok lane offsets (advance_item): v234 = (l / 8) * 4, v235 = l * 4
    e("v_lshrrev_b32 v234, 3, v1")
    if BM == 16:
        e("v_and_b32 v235, 15, v1")
        e("s_wait_alu depctr_va_vdst(0)")
        e("v_lshlrev_b32 v235, 2, v235")
    else:
        e("v_lshlrev_b32 v235, 2, v1")
    e("v_lshlrev_b32 v234, 2, v234")
if AID:  # bits[18:16] = virtual XCC id (AID = bit 18)
    e("s_sendmsg_rtn_b32 s70, sendmsg(MSG_RTN_GET_SE_AID_ID)")
e("s_wait_kmcnt 0x0")
if SX:
    e("s_sub_co_u32 s50, s18, s16")  # WS region offset in the buffer (ws - w, low 32 bits)
if BF:  # (waited for with Meta[0])
    e("s_load_b64 s[22:23], s[0:1], 0x68")  # flags
    e("s_load_b32 s18, s[0:1], 0x70")  # epoch
if GX:
    e("s_load_b64 s[54:55], s[0:1], 0x38")  # TileTok
if QG:
    e("s_load_b64 s[52:53], s[0:1], 0x78")  # ready
    e("s_load_b64 s[54:55], s[0:1], 0x38")  # TileTok (s[22:23] holds the flags)
if AID:  # s69 = AID, s68 = rank among the AID's G/2 WGs = (wg >> 3) * 4 + (vxcc & 3): every aligned group of 8
    # WGs covers the 8 XCCs once, so this is a bijection (G % 8 == 0 required); s7 <- G / 2 (item stride)
    e("s_load_b64 s[90:91], s[88:89], 0x0")  # mask (waited for with Meta[0]; s89 is reused after that)
    e("s_bfe_u32 s68, s70, 0x30010")
    e("s_lshr_b32 s69, s68, 2")
    e("s_and_b32 s68, s68, 3")
    e("s_lshr_b32 s71, ttmp9, 3")
    e("s_lshl_b32 s71, s71, 2")
    e("s_add_co_u32 s68, s68, s71")
    e("s_lshr_b32 s7, s7, 1")
if P.get("PRE", 0):  # load Meta[0] and TileE[wg] in parallel (speculating that item 0's tile = wg, no wrap)
    # clamp to max_tiles-1 (s26 = kernarg): TileE has max_tiles entries, WG ids may exceed it (an unclamped
    # read faults when TileE ends at an unmapped page; the value is only used when tile == wg anyway)
    if P.get("PRECLAMP", 1):
        e("s_add_co_i32 s98, s26, -1")
        e(f"s_min_u32 s98, {'s68' if AID else 'ttmp9'}, s98")
        e("s_lshl_b32 s98, s98, 2")
    else:  # (old, unclamped: repro only)
        e("s_lshl_b32 s98, ttmp9, 2")
    e("s_mov_b32 s99, 0")
    e("s_add_nc_u64 s[96:97], s[20:21], s[98:99]")
    e("s_mov_b64 s[100:101], s[24:25]")
    e("s_load_b32 s25, s[96:97], 0x0")
    e("s_load_b32 s24, s[100:101], 0x0")  # Meta[0]: live tiles
else:
    e("s_load_b32 s24, s[24:25], 0x0")  # Meta[0]: live tiles
e("s_wait_kmcnt 0x0")
e("s_cmp_eq_u32 s24, 0")
e("s_cbranch_scc1 .Lend")
if CS:  # CS: both AIDs walk all tiles [0, meta) (s65 = 0, s64 = s89 = meta), each over its own column blocks
    e("s_mov_b32 s65, 0")
    e("s_mov_b32 s64, s24")
    e("s_mov_b32 s89, s24")
elif AID:  # tile range of this AID: [0, m) on AID 0, [m, meta) on AID 1, m = ceil(meta / 2) (the router puts the
    # tiles of even experts first, so a range holds the experts homed on its AID, up to the boundary tiles)
    e("s_add_co_u32 s89, s24, 1")
    e("s_lshr_b32 s89, s89, 1")  # m
    e("s_cmp_eq_u32 s69, 0")
    e("s_cselect_b32 s65, 0, s89")  # first tile
    e("s_cselect_b32 s64, s89, s24")  # end tile
    e("s_sub_co_u32 s89, s64, s65")  # n_a
    e("s_cmp_eq_u32 s89, 0")
    e("s_cbranch_scc1 .Lend")
if P.get("TSTORE", 0):
    e("s_mov_b32 s27, s26")  # max_tiles (n_x_rows unused with PG)
advance_item(first=True)
e("s_mov_b32 s99, 0")
e(f"s_lshl_b32 s98, s3, {KOFF.bit_length() - 1}")
e("s_add_nc_u64 s[34:35], s[12:13], s[98:99]")
e(f"s_lshl_b32 s98, s3, {LG(KOFF) if XSD else (KOFF // 32).bit_length() - 1}")
e("s_add_nc_u64 s[36:37], s[14:15], s[98:99]")
e(f"s_mul_i32 s38, s3, {WREG}")
e(f"s_mul_i32 s39, s3, {PREG}")
e(f"s_add_co_u32 s39, s39, {P_OFF}")
if FAKEHOME > 1:  # s64 = target home: own AID (2) or the other (3); AID = bit 2 of vxcc = (wg + phi) & 7,
    # phi = -(4 * (HW_ID2 & 15) + ((HW_ID2 >> 4) & 3)) (method of MI450_Stream_Read_Stock_IOD, verified by latency)
    e("s_getreg_b32 s64, hwreg(24, 0, 6)")
    e("s_and_b32 s65, s64, 15")
    e("s_lshl_b32 s65, s65, 2")
    e("s_bfe_u32 s66, s64, 0x20004")
    e("s_add_co_u32 s65, s65, s66")
    e("s_sub_co_u32 s65, ttmp9, s65")
    e("s_bfe_u32 s64, s65, 0x10002")
    if FAKEHOME == 3:
        e("s_xor_b32 s64, s64, 1")
g1w = (
    [0, ROWB << 16, 4 << 16, ROWB << 16, 4, 32768 if FAKEHOME or AID else (K // 128) * UNIT, 0, 0]
    if PK
    else [0, (BK * 8) << 16, 8 << 16, (BK * 8) << 16, 8, 65536, 0, 0]
)
g1ws = [0, BK << 16, 4 << 16, BK << 16, 4, 8192, 0, 0]
for i, v in enumerate(g1w):
    e(f"s_mov_b32 s{40 + i}, {v:#x}")
if not (P.get("PK", 0) and not P.get("XT", 0)):  # PK: scales ride in the W op (s48..55 free: MSKIP / ROT)
    for i, v in enumerate(g1ws):
        e(f"s_mov_b32 s{48 + i}, {v:#x}")
if P.get("XT", 0):
    g1x = [GX0, BK << 16, 32 << 16, BK << 16, 32, K, 0, 0]
    for i, v in enumerate(g1x):
        e(f"s_mov_b32 s{48 + i}, {v:#x}")
e(f"s_mov_b32 s56, {GX0:#x}")
e("s_mov_b32 s57, 0x20000000")
e("s_lshl_b32 s58, s27, 16")
e("s_lshr_b32 s59, s27, 16")
e(f"s_or_b32 s59, s59, {BK << 16:#x}")
e("s_mov_b32 s60, 16")
e("s_mov_b32 s61, 0x2000")
e("s_mov_b32 s62, 0")
e("s_mov_b32 s63, 0")
if DTS:  # 8 rows x 2*BN B bf16, global row stride 2N B, no LDS padding
    for i, v in enumerate([0, (2 * BN) << 16, 8 << 16, (2 * BN) << 16, 8, 2 * N, 0, 0]):
        e(f"s_mov_b32 s{56 + i}, {v:#x}")
if P.get("TSTORE", 0):
    assert PK, "TSTORE uses the (PK-freed) WS / gather descriptor SGPRs"
    gy = [
        ((1 << 20) | (4 << 22) | (3 << 25)) if SR != BN else 0,
        BN << 16,
        8 << 16,
        BN << 16,
        8,
        N,
        0,
        0,
    ]  # 8 x 128 B, LDS pad 16 B / 128 B
    gys = [0, 4 << 16, 8 << 16, 4 << 16, 8, N // 32, 0, 0]  # 8 x 4 B scale rows
    for i, v in enumerate(gy):
        e(f"s_mov_b32 s{56 + i}, {v:#x}")
    for i, v in enumerate(gys):
        e(f"s_mov_b32 s{64 + i}, {v:#x}")
e("v_and_b32 v26, 15, v1")  # prologue temps (v26/v27 become scale registers later)
e("v_lshrrev_b32 v27, 4, v1")
for s in range(NSW if SPLIT else 0):  # W ring slot s at s * WSLOT (WS rides in the packed rows)
    e(f"s_add_co_u32 s97, s38, {s * WSLOT}")
    e(f"v_lshl_add_u32 v{VW[s]}, v1, 4, s97")
    e(f"v_lshl_add_u32 v{VWS[s]}, v1, 2, s97")
for s in range(NSX if SPLIT else 0):  # X ring slot s at XREG + s * XSLOT: X rows, then XS at + X_BYTES
    e(f"s_add_co_u32 s97, s38, {XREG + s * XSLOT}")
    e(f"v_mul_u32_u24 v{VX[s]}, {XR}, v26")
    e(f"v_lshl_add_u32 v{VX[s]}, v27, 4, v{VX[s]}")
    e(f"v_add_nc_u32 v{VX[s]}, s97, v{VX[s]}")
    e(f"v_mul_u32_u24 v{VXS[s]}, {BK // 32}, v1")
    e(f"v_add3_u32 v{VXS[s]}, v{VXS[s]}, s97, {X_BYTES}")
for s in range(0 if SPLIT else NS):
    e(f"s_add_co_u32 s97, s38, {s * SLOT}")
    e(f"v_lshl_add_u32 v{VW[s]}, v1, 4, s97")
    e(f"v_mul_u32_u24 v{VX[s]}, {XR}, v26")
    e(f"v_lshl_add_u32 v{VX[s]}, v27, 4, v{VX[s]}")
    e(f"v_add3_u32 v{VX[s]}, v{VX[s]}, s97, {X_OFF}")
    e(f"v_lshl_add_u32 v{VWS[s]}, v1, 2, s97")
    e(f"v_add_nc_u32 v{VWS[s]}, {WS_OFF}, v{VWS[s]}")
    e(f"v_mul_u32_u24 v{VXS[s]}, {BK // 32}, v1")
    e(f"v_add3_u32 v{VXS[s]}, v{VXS[s]}, s97, {XS_OFF}")
_c = (BK // 16).bit_length() - 1  # 16-B chunks per row = BK/16
e(f"v_lshrrev_b32 v26, {_c}, v1")  # row
e(f"v_and_b32 v27, {BK // 16 - 1}, v1")  # chunk
e("s_wait_alu depctr_va_vdst(0)")
e(f"v_lshlrev_b32 v{VXG}, {LG(K)}, v26")
e(f"v_lshl_add_u32 v{VXG}, v27, 4, v{VXG}")
if GX:  # v233 = chunk * 16 + GXC
    e(f"v_lshl_add_u32 v233, v27, 4, {GXC}")
    e("s_wait_alu depctr_va_vdst(0)")
e(f"v_mul_u32_u24 v{VXL}, {XR}, v26")
e(f"v_lshl_add_u32 v{VXL}, v27, 4, v{VXL}")
e(f"v_add3_u32 v{VXL}, v{VXL}, s38, {(XREG if SPLIT else X_OFF) + MID}")
e(f"v_lshlrev_b32 v{VXSOFF}, {2 if XSD else LG(K // 32)}, v1")  # XS row l of the pre-gathered tile (XSL: lane * 4 B)
if XV:
    _rpi = 32 * 16 // BK
    for i in range(BM // _rpi):  # row = i*rpi + l/(BK/16); minus the LDS row shift carried by the offset field
        e(f"v_add_nc_u32 v{XV0 + i}, {i * _rpi * K - i * _rpi * XR}, v{VXG}")
if BM == 64:  # XS rows 32..63: global row 32 + lane, minus the 128-B LDS shift of the offset field
    e(f"v_add_nc_u32 v{VXSOFF2}, {K - 128}, v{VXSOFF}")
_r = (BK // 16 // 1).bit_length() - 1  # WS: chunks per row = BK/16; lane -> (row, chunk)
e(f"v_lshrrev_b32 v26, {_r}, v1")
e(f"v_and_b32 v27, {BK // 16 - 1}, v1")
e("s_wait_alu depctr_va_vdst(0)")
if SX:  # stream offset t = row * K -> granule (t >> 14) at 32 KiB stride: t + (t & ~16383), + chunk * 16
    e(f"v_mul_u32_u24 v{VWSL}, {BK}, v26")
    e(f"v_lshl_add_u32 v{VWSL}, v27, 4, v{VWSL}")
    e(f"v_add3_u32 v{VWSL}, v{VWSL}, s38, {MID}")
    e(f"v_lshlrev_b32 v{VWSG}, {LG(K)}, v26")
    e(f"v_and_b32 v26, 0xffffc000, v{VWSG}")
    e(f"v_add_nc_u32 v{VWSG}, v{VWSG}, v26")
    e(f"v_lshl_add_u32 v{VWSG}, v27, 4, v{VWSG}")
else:
    e(f"v_lshlrev_b32 v{VWSG}, 13, v26")
    e(f"v_lshl_add_u32 v{VWSG}, v27, 4, v{VWSG}")
    e(f"v_mul_u32_u24 v{VWSL}, {BK}, v26")
    e(f"v_lshl_add_u32 v{VWSL}, v27, 4, v{VWSL}")
    e(f"v_add3_u32 v{VWSL}, v{VWSL}, s38, {MID}")
e("s_wait_alu depctr_va_vdst(0)")
swap_in_next(bfchk=False)

# ------------------------------------------------------------------ TDM issue (static bookkeeping per item body)
tdm_log, async_log, tdm_bound = [], [], [0]


xlog = []  # SGPR base pair of each issued async op (static, per item body; conservative across bodies)


def xwait(pr):
    """Before rewriting base pair pr: all async ops that read it must have taken their address (xcnt, in order)."""
    if P.get("NOXW", 0):
        return
    if pr in xlog and not P.get("XW0", 0):
        k = len(xlog) - 1 - max(i for i, p in enumerate(xlog) if p == pr)
        e(f"s_wait_xcnt {min(k, 63):#x}")
    else:
        e("s_wait_xcnt 0x0")


XTH = f" th:TH_LOAD_{P['XTH']}" if P.get("XTH") else ""  # cache policy of the X / XS async loads
# BF down: the XS loads at device scope. A 128-B XS row holds the scales of all 32 up column blocks, written 4 B at a
# time by 32 up items on different XCCs; a partial-line store can leave the line in the writer's L2 merged with the
# bytes of that moment, which a down workgroup on the same XCC would then hit (seen: stale scales in the first items
# of a run). With the barrier, the down pass's acquire drops those lines. X rows are each written whole by one wave.
XSTH = XTH + (" scope:SCOPE_DEV" if P.get("BF", 0) and DN and not P.get("BFINV", 0) and not P.get("XSN", 0) else "")
if P.get("BFXS", 0):  # experiment: X async loads at device scope too
    XTH += " scope:SCOPE_DEV"


WMARK = []


def issue_step(j, tag, part="all"):
    """XFIRST: the W (TDM) op of the step is moved after its X / XS async loads. part (BF prologue): "w" = the W TDM
    op + WS async load only, "x" = the X / XS async loads only."""
    WMARK.clear()
    _issue_step(j, tag, part)
    if P.get("XFIRST", 0) and len(WMARK) == 2:
        a, b = WMARK
        chunk = out[a:b]
        del out[a:b]
        out.extend(chunk)


def _tdm(txt, tag):
    assert tdm_bound[0] + 1 <= 10, f"TDM in flight would exceed 10 ({tag})"
    if P.get("NOX", 0) and "s[56:63]" in txt or P.get("NOWS", 0) and "s[48:55]" in txt:
        return  # ablation: op dropped (and not counted)
    if not P.get("NOLOAD", 0):  # NOLOAD: ablation (compute-only timing): counted but not issued
        e(txt)
    tdm_log.append(tag)
    tdm_bound[0] += 1


def _issue_step(j, tag, part="all"):
    sl = j % NS
    base = sl * SLOT
    tdm = lambda txt: _tdm(txt, tag)  # noqa: E731

    if not P.get("NOXW", 0):
        e("s_wait_xcnt 0x0")
    if part == "x":  # (async order unchanged: WS, X, XS)
        _issue_ws(j, tag, sl, base)
        return
    WMARK.append(len(out))
    e("s_mov_b32 s80, 1")
    e(f"s_add_co_u32 s81, s38, {base}")
    if ROLLB[0]:  # jj = s57 = s56 & 15 (step of this item, or of the next one after swap_in_next); s58 = jj * 128
        assert part == "all"
        e("s_and_b32 s57, s56, 15")
        e("s_add_co_u32 s56, s56, 1")
        e(f"s_cmp_ge_u32 s57, {SPS}")
        e("s_cselect_b64 s[82:83], s[66:67], s[30:31]")
        e("s_lshl_b32 s58, s57, 7")
        e(f"s_and_b32 s59, s57, {SPS - 1}")
        e(f"s_lshl_b32 s59, s59, {LG(USTR)}")
        e("s_add_co_u32 s82, s82, s59")
        e("s_add_co_ci_u32 s83, s83, 0")
    elif AID:
        if j < SPS * LF:
            e(f"s_add_nc_u64 s[82:83], s[{30 if j < SPS else 66}:{31 if j < SPS else 67}], {(j % SPS) * USTR:#x}")
        else:
            e(f"s_add_nc_u64 s[82:83], s[70:71], {(j - 7 * LF) * UNIT:#x}")
    elif FAKEHOME:
        e(f"s_add_nc_u64 s[82:83], s[30:31], {((j // 7) << 17) + (j % 7) * UNIT:#x}")
        e(f"s_add_co_u32 s82, s82, s{65 + j // 7}")
        e("s_add_co_ci_u32 s83, s83, 0")
    else:
        e(f"s_add_nc_u64 s[82:83], s[30:31], {(j * ROWB if PK else j * KSTEP * 8):#x}")
    e("s_bitset1_b32 s83, 31")
    tdm("tensor_load_to_lds s[80:83], s[40:47]" + (f" th:TH_LOAD_{P['WTH']}" if P.get("WTH") else ""))
    if part == "w":
        return
    _issue_ws(j, tag, sl, base)


def _issue_ws(j, tag, sl, base):
    if SX:  # scales of the step: 4 rows x 128 B, lane l -> row l / 8, 16 B chunk l % 8 (lane offset v{VWSG})
        off = base + WS_OFF  # moves LDS and global address alike: compensate the global base
        d = j * 128 - off
        if ROLLB[0]:  # s32 + sext(jj * 128 - off)
            e(f"s_sub_co_u32 s59, s58, {off:#x}")
            e("s_ashr_i32 s60, s59, 31")
            e(f"s_add_co_u32 s{SXP}, s32, s59")
            e(f"s_add_co_ci_u32 s{SXP + 1}, s33, s60")
        else:
            e(f"s_add_co_u32 s{SXP}, s32, {d & 0xFFFFFFFF:#x}")
            e(f"s_add_co_ci_u32 s{SXP + 1}, s33, {0xFFFFFFFF if d < 0 else 0:#x}")
        sth = f" th:TH_LOAD_{P['SXTH']}" if P.get("SXTH") else ""
        e(f"global_load_async_to_lds_b128 v{VWSL}, v{VWSG}, s[{SXP}:{SXP + 1}] offset:{off}" + sth)
        async_log.append(tag)
    _issue_x(j, tag, sl, base)


def _issue_x(j, tag, sl, base):
    tdm = lambda txt: _tdm(txt, tag)  # noqa: E731
    WMARK.append(len(out))
    if not ROLLB[0]:  # (ROLL: dead with PK, dropped)
        e("s_mov_b32 s84, 1")
        e(f"s_add_co_u32 s85, s38, {base + WS_OFF}")
        e(f"s_add_nc_u64 s[86:87], s[32:33], {j * KSTEP:#x}")
        e("s_bitset1_b32 s87, 31")
    if PK:
        pass  # scales ride in the W op
    elif not P.get("WSA", 0):
        tdm("tensor_load_to_lds s[84:87], s[48:55]")
    elif not P.get("NOWS", 0):
        for i in range(BK // 128):  # 4 rows x BK B: 2 rows... per instruction (32 lanes x 16 B)
            rpi = 4 // (BK // 128)
            off = base + WS_OFF + i * rpi * BK - MID
            d = j * KSTEP + i * rpi * 8192 - off
            if not P.get("NOXW", 0):
                e("s_wait_xcnt 0x0")  # the previous async op may not have consumed s[102:103] yet
            e(f"s_add_co_u32 s102, s32, {d & 0xFFFFFFFF:#x}")
            e(f"s_add_co_ci_u32 s103, s33, {0xFFFFFFFF if d < 0 else 0:#x}")
            e(f"global_load_async_to_lds_b128 v{VWSL}, v{VWSG}, s[102:103] offset:{off}")
            async_log.append(tag)
    if not P.get("NOX", 0) and XT:
        # X tile: one 2-D TDM op, 32 rows x BK B (row stride K), LDS rows padded to XR
        e("s_mov_b32 s92, 1")
        e(f"s_add_co_u32 s93, s38, {base + X_OFF}")
        e(f"s_add_nc_u64 s[94:95], s[34:35], {j * KSTEP:#x}")
        e("s_bitset1_b32 s95, 31")
        tdm("tensor_load_to_lds s[92:95], s[48:55]")
    elif not P.get("NOX", 0) and XV:
        # one base pair per step (alternating), per-instruction row offsets live in VGPRs v{XV0}+i
        rpi = 32 * 16 // BK
        pr = 92 + 2 * (j % 2)
        xwait(pr)
        d = j * KSTEP - base  # the slot part of the LDS shift rides in the offset field: compensate here
        if ROLLB[0]:  # s34 + sext(jj * 128 - base)
            assert KSTEP == 128
            e(f"s_sub_co_u32 s59, s58, {base:#x}")
            e("s_ashr_i32 s60, s59, 31")
            e(f"s_add_co_u32 s{pr}, s34, s59")
            e(f"s_add_co_ci_u32 s{pr + 1}, s35, s60")
        else:
            e(f"s_add_co_u32 s{pr}, s34, {d & 0xFFFFFFFF:#x}")
            e(f"s_add_co_ci_u32 s{pr + 1}, s35, {0xFFFFFFFF if d < 0 else 0:#x}")
        lpr = BK // 16  # lanes per row
        for i in range(BM // rpi):
            if P.get("XSER", 0) and i:
                e("s_wait_xcnt 0x0")
            if XSKIP:  # lanes of rows < live count; at least one lane so the (static) asynccnt bookkeeping holds
                e(f"s_sub_co_i32 s100, s27, {i * rpi}")
                e("s_max_i32 s100, s100, 0")
                e(f"s_min_i32 s100, s100, {rpi}")
                e(f"s_mul_i32 s100, s100, {lpr}")
                e("s_bfm_b32 s101, s100, 0")
                e("s_cmp_ge_u32 s100, 32")
                e("s_cselect_b32 s101, -1, s101")
                e("s_cmp_eq_u32 s101, 0")
                e("s_cselect_b32 exec_lo, 1, s101")
            e(f"global_load_async_to_lds_b128 v{VXL}, v{XV0 + i}, s[{pr}:{pr + 1}] offset:{base + i * rpi * XR}" + XTH)
            async_log.append(tag)
            xlog.append(pr)
        if XSKIP:
            e("s_mov_b32 exec_lo, -1")
    elif not P.get("NOX", 0):
        rpi = 32 * 16 // BK  # rows per async instruction
        for i in range(BK // 16):
            off = base + i * rpi * XR - MID  # moves LDS and global address alike: compensate the global base
            d = j * KSTEP + i * rpi * K - off
            if not P.get("NOXW", 0):
                e("s_wait_xcnt 0x0")  # the previous async op may not have consumed s[102:103] yet
            e(f"s_add_co_u32 s102, s34, {d & 0xFFFFFFFF:#x}")
            e(f"s_add_co_ci_u32 s103, s35, {0xFFFFFFFF if d < 0 else 0:#x}")
            e(f"global_load_async_to_lds_b128 v{VXL}, v{VXG}, s[102:103] offset:{off}")
            async_log.append(tag)
    w = {4: "b32", 8: "b64", 16: "b128"}[BK // 32]
    # the instruction offset would also move the LDS destination: advance the global base instead
    if P.get("NOXS", 0):
        return
    if XV:
        pr = 76 + 2 * (j % 2)
        xwait(pr)
        if ROLLB[0]:  # s36 + jj * 4
            assert not XSD and KSTEP // 32 == 4
            e("s_lshl_b32 s59, s57, 2")
            e(f"s_add_co_u32 s{pr}, s36, s59")
            e(f"s_add_co_ci_u32 s{pr + 1}, s37, 0")
        else:
            e(f"s_add_nc_u64 s[{pr}:{pr + 1}], s[36:37], {j * (KSTEP if XSD else KSTEP // 32):#x}")
        if XSKIP:
            e("s_bfm_b32 s101, s27, 0")
            e("s_cmp_ge_u32 s27, 32")
            e("s_cselect_b32 s101, -1, s101")
            e("s_cmp_eq_u32 s101, 0")
            e("s_cselect_b32 exec_lo, 1, s101")
        e(f"global_load_async_to_lds_{w} v{VXS[sl]}, v{VXSOFF}, s[{pr}:{pr + 1}]" + XSTH)
        if XSKIP:
            e("s_mov_b32 exec_lo, -1")
        xlog.append(pr)
        if BM == 64:  # rows 32..63: LDS + 32 rows x 4 B (offset field), global + K (in v{VXSOFF2})
            async_log.append(tag)
            e(f"global_load_async_to_lds_{w} v{VXS[sl]}, v{VXSOFF2}, s[{pr}:{pr + 1}] offset:{32 * (BK // 32)}" + XSTH)
            xlog.append(pr)
    else:
        if not P.get("NOXW", 0):
            e("s_wait_xcnt 0x0")
        e(f"s_add_nc_u64 s[102:103], s[36:37], {j * (KSTEP // 32):#x}")
        e(f"global_load_async_to_lds_{w} v{VXS[sl]}, v{VXSOFF}, s[102:103]")
    async_log.append(tag)


def issue_w(j, tag):
    """SPLIT: W (packed W + WS) step j -> W ring slot j % NSW: one TDM op."""
    assert tdm_bound[0] + 1 <= 10, f"TDM in flight would exceed 10 ({tag})"
    e("s_wait_xcnt 0x0")
    e("s_mov_b32 s80, 1")
    e(f"s_add_co_u32 s81, s38, {(j % NSW) * WSLOT}")
    if AID:
        if j < SPS * LF:
            e(f"s_add_nc_u64 s[82:83], s[{30 if j < SPS else 66}:{31 if j < SPS else 67}], {(j % SPS) * USTR:#x}")
        else:
            e(f"s_add_nc_u64 s[82:83], s[70:71], {(j - 7 * LF) * UNIT:#x}")
    else:
        e(f"s_add_nc_u64 s[82:83], s[30:31], {j * ROWB:#x}")
    e("s_bitset1_b32 s83, 31")
    e("tensor_load_to_lds s[80:83], s[40:47]" + (f" th:TH_LOAD_{P['WTH']}" if P.get("WTH") else ""))
    tdm_log.append(tag)
    tdm_bound[0] += 1


def issue_x(j, tag):
    """SPLIT: X / XS step j -> X ring slot j % NSX: BM/4 X async ops (alternating base pairs) + 2 XS ops."""
    xb = (j % NSX) * XSLOT
    rpi = 32 * 16 // BK
    pr = 92 + 2 * (j % 2)
    xwait(pr)
    d = j * KSTEP - xb  # the slot part of the LDS shift rides in the offset field: compensate here
    e(f"s_add_co_u32 s{pr}, s34, {d & 0xFFFFFFFF:#x}")
    e(f"s_add_co_ci_u32 s{pr + 1}, s35, {0xFFFFFFFF if d < 0 else 0:#x}")
    for i in range(BM // rpi):
        e(f"global_load_async_to_lds_b128 v{VXL}, v{XV0 + i}, s[{pr}:{pr + 1}] offset:{xb + i * rpi * XR}" + XTH)
        async_log.append(tag)
        xlog.append(pr)
    w = {4: "b32", 8: "b64", 16: "b128"}[BK // 32]
    pr = 76 + 2 * (j % 2)
    xwait(pr)
    e(f"s_add_nc_u64 s[{pr}:{pr + 1}], s[36:37], {j * (KSTEP // 32):#x}")
    sl = j % NSX
    e(f"global_load_async_to_lds_{w} v{VXS[sl]}, v{VXSOFF}, s[{pr}:{pr + 1}]" + XSTH)
    async_log.append(tag)
    xlog.append(pr)
    e(f"global_load_async_to_lds_{w} v{VXS[sl]}, v{VXSOFF2}, s[{pr}:{pr + 1}] offset:{32 * (BK // 32)}" + XSTH)
    async_log.append(tag)
    xlog.append(pr)


def wait_step(tag):
    after = len(tdm_log) - 1 - max(i for i, s in enumerate(tdm_log) if s == tag)
    e(f"s_wait_tensorcnt {0 if P.get('TW0', 0) else after:#x}")
    tdm_bound[0] = min(tdm_bound[0], after)
    if async_log:
        n = len(async_log) - 1 - max(i for i, s in enumerate(async_log) if s == tag)
        assert n <= 63 and (NSX if SPLIT else NS) * ((BM // 32) * (BK // 16 + 1) + BK // 128) <= 63
        if P.get("AWM", 0):
            n = max(0, n - (BK // 16 + 1))  # one step of margin
        if not P.get("ANW", 0):  # ANW: ablation (timing only, unsafe): never wait for the async X / XS loads
            e(f"s_wait_asynccnt {0 if P.get('AW0', 0) else n:#x}")


# ------------------------------------------------------------------ deferred epilogue blocks
# acc banks live in the high VGPR page (s_set_vgpr_msb): bank b = v[256 + 128 b ...]; low v128..255 are
# reduce temps. Item i's partial store / reduce run inside item i+1's body (or the final flush).
# One barrier, strictly alternating: [init] sig B0 | wait B0, store, sig B1 | wait B1, reduce, sig B0 | ...
R = 128  # reduce temp base (low page)


def acc(t, mt, bank):
    if BM == 64:  # one bank: 8 column tiles x 4 row groups x 8 VGPRs = the whole high page
        return (t * 4 + mt) * 8
    return 128 * bank + (t * 2 + mt) * 8  # index inside the high page


def blk_store(pb, cnt):
    if not P.get("NOXW", 0):
        e("s_wait_xcnt 0x0")  # VMEM ops may not have consumed their SGPR/VGPR operands yet
    e("s_barrier_wait -1")  # B0: every wave finished reducing item i-1 (WAR on the partial region)
    lab(f".Lw{len(out)}")
    L = out[-1][:-1]
    if not P.get("TSTORE", 0) and not BURST and not DN:  # (DN: stored straight from the reduce)
        e("s_cmp_lt_u32 s29, 2")
        e(f"s_cbranch_scc1 {L}_s")
        blk_writeout()
    lab(f"{L}_s")
    e("v_and_b32 v128, 15, v1")
    e("v_lshrrev_b32 v129, 4, v1")
    e("s_wait_alu depctr_va_vdst(0)")
    e(f"v_mul_u32_u24 v{VTMP}, {RR}, v128")
    e(f"v_lshl_add_u32 v{VTMP}, v129, 5, v{VTMP}")
    e(f"v_add_nc_u32 v{VTMP}, s39, v{VTMP}")
    e("s_wait_alu depctr_va_vdst(0)")
    e("s_set_vgpr_msb 0x4")  # data (src1) from the high page
    for t in range(8):
        for mt in range(BM // 16):
            d = acc(t, mt, pb)
            o = mt * 16 * RR + t * 64
            e(f"ds_store_b128 v{VTMP}, v[{d}:{d + 3}] offset:{o}")
            e(f"ds_store_b128 v{VTMP}, v[{d + 4}:{d + 7}] offset:{o + 16}")
            # not counted: the block ends with s_wait_dscnt 0, and it is skipped at runtime for item 0
    e("s_set_vgpr_msb 0")
    e("s_wait_dscnt 0x0")
    e("s_barrier_signal -1")  # B1


def blk_reduce(final=False, sidx=0):
    if not P.get("NOXW", 0):
        e("s_wait_xcnt 0x0")  # VMEM ops may not have consumed their SGPR/VGPR operands yet
    e("s_barrier_wait -1")  # B1: all partials of item i in LDS
    if BURST:  # all slots used: write them out now (every wave finished staging them before the last B0)
        lab(f".Lbf{len(out)}")
        L = out[-1][:-1]
        e(f"s_cmp_lt_u32 s103, {MAXT}")
        e(f"s_cbranch_scc1 {L}_s")
        burst_flush()
        lab(f"{L}_s")
    ROWS = DN and P.get("DROWS", 1)  # DN: wave w reduces rows 8w..8w+7 (chunk i: row 8w+2i+l/16, cols (l%16)*8..+7)
    if ROWS:  # so each bf16 store instruction writes 2 full contiguous 256-B rows
        e("v_lshrrev_b32 v128, 4, v1")
        e("v_and_b32 v129, 15, v1")
        e(f"s_mul_i32 s97, s3, {8 * RR}")
        e("s_wait_alu depctr_va_vdst(0)")
        e(f"v_mul_u32_u24 v{VTMP}, {RR}, v128")
        e(f"v_lshl_add_u32 v{VTMP}, v129, 5, v{VTMP}")
        e(f"v_add_nc_u32 v{VTMP}, s97, v{VTMP}")
        offs = [(i // 2) * 2 * RR + (i % 2) * 16 for i in range(8)]
    else:  # lane = row, wave w: columns 32w..32w+31
        e(f"v_mul_u32_u24 v{VTMP}, {RR}, v1")
        e("s_lshl_b32 s97, s3, 7")
        e(f"v_add_nc_u32 v{VTMP}, s97, v{VTMP}")
        offs = [16 * i for i in range(8)]
    e("s_wait_alu depctr_va_vdst(0)")
    for wp in range(4):
        e(f"v_add_nc_u32 v{224 + wp}, {P_OFF + wp * PREG}, v{VTMP}")
    e("s_wait_alu depctr_va_vdst(0)")
    for wp in range(3):  # v128..223; the 4th partial goes to v160..191 in a second pass
        for i in range(8):
            b = R + 32 * wp + 4 * i
            e(f"ds_load_b128 v[{b}:{b + 3}], v{224 + wp} offset:{offs[i]}")
    e("s_wait_dscnt 0x0")
    for wp in (1, 2):
        for i in range(0, 32, 2):
            e(
                f"v_pk_add_f32 v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}], v[{R + 32 * wp + i}:{R + 1 + 32 * wp + i}]"
            )
    e("s_wait_alu depctr_va_vdst(0)")
    for i in range(8):
        e(f"ds_load_b128 v[{R + 32 + 4 * i}:{R + 35 + 4 * i}], v227 offset:{offs[i]}")
    e("s_wait_dscnt 0x0")
    if not final:
        e("s_barrier_signal -1")  # B0: this wave is done reading the partial region
    for i in range(0, 32, 2):
        e(f"v_pk_add_f32 v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}], v[{R + 32 + i}:{R + 33 + i}]")
    if P.get("DBG", 0):
        e("s_load_b64 s[96:97], s[0:1], 0x50")
        e("s_lshl_b32 s98, s104, 14")
        e("s_lshl_b32 s99, s105, 9")
        e("s_add_co_u32 s98, s98, s99")
        e("s_lshl_b32 s99, s3, 7")
        e("s_add_co_u32 s98, s98, s99")
        e("s_mov_b32 s99, 0")
        e("s_wait_kmcnt 0x0")
        e("s_add_nc_u64 s[96:97], s[96:97], s[98:99]")
        e("v_lshlrev_b32 v165, 14, v1")
        e("s_wait_alu depctr_va_vdst(0)")
        for i in range(8):
            e(f"global_store_b128 v165, v[{R + 4 * i}:{R + 3 + 4 * i}], s[96:97] offset:{16 * i}")
    if DN:  # bf16 out: lane = row (s104 = row0), this wave's 32 columns at block*128 + 32w; 64 B per lane
        for i in range(16):
            e(f"v_cvt_pk_bf16_f32 v{R + 32 + i}, v{R + 2 * i}, v{R + 2 * i + 1}")
        e("s_mov_b32 s99, 0")
        th = {"": "", "nt": " th:TH_STORE_NT", "ht": " th:TH_STORE_HT", "wb": " th:TH_STORE_WB"}[P.get("STH", "")]
        if ROWS:  # base: Y + (row0 + 8w) rows + block*256; lane: (l/16) row + (l%16)*16 B; store i: +2i rows

            def row_base(row_s, blk_s):  # s[100:101] = Y + (row0 + 8w) * 2N + block * 2BN
                e("s_mov_b32 s99, 0")
                e("s_lshl_b32 s98, s3, 3")
                if P.get("DSAME", 0):  # DSAME: ablation (invalid results): each WG stores to its own private tile
                    e("s_lshr_b32 s100, ttmp9, 6")  # (rows 32*(wg/64), block wg%64: 2 MB in all, L2-resident)
                    e("s_lshl_b32 s100, s100, 5")
                    e("s_add_co_u32 s98, s98, s100")
                else:
                    e(f"s_add_co_u32 s98, s98, {row_s}")
                e(f"s_lshl_b32 s98, s98, {LG(2 * N)}")
                e(f"s_lshl_b32 s100, {blk_s}, {LG(2 * BN)}")
                if P.get("DSAME", 0):
                    e("s_and_b32 s100, ttmp9, 63")
                    e(f"s_lshl_b32 s100, s100, {LG(2 * BN)}")
                e("s_add_co_u32 s98, s98, s100")
                e("s_add_nc_u64 s[100:101], s[8:9], s[98:99]")

            if DTS:  # stage rows 8w..8w+7 (row 8w+2i+l/16, bytes (l%16)*16 of chunk i), then s[88:91] = TDM store
                row_base("s104", "s105")
                e("v_lshrrev_b32 v176, 4, v1")
                e("v_and_b32 v177, 15, v1")
                e(f"s_lshl_b32 s89, s3, {LG(8 * SR)}")
                e(f"s_add_co_u32 s89, s89, {S_OFF + sidx * STG}")
                e("s_wait_alu depctr_va_vdst(0)")
                e(f"v_lshlrev_b32 v176, {LG(SR)}, v176")
                e("v_lshl_add_u32 v176, v177, 4, v176")
                e("v_add_nc_u32 v176, s89, v176")
                e("s_wait_alu depctr_va_vdst(0)")
                for i in range(4):
                    e(f"ds_store_b128 v176, v[{R + 32 + 4 * i}:{R + 35 + 4 * i}] offset:{i * 2 * SR}")
                e("s_mov_b32 s88, 1")
                e("s_mov_b64 s[90:91], s[100:101]")
                e("s_bitset1_b32 s91, 31")
                e("s_wait_dscnt 0x0")  # the TDM store reads the stage
                return
            DSKIP = P.get("DSKIP", 0)  # store live rows only (pad rows of Y are never read: combine uses tok_slot)
            assert not DSKIP or CNT

            def stores(row_s, blk_s, cnt_s, quads):
                row_base(row_s, blk_s)
                if DSKIP:
                    lab(f".Ld{len(out)}")
                    LD = out[-1][:-1]
                    e("s_lshl_b32 s96, s3, 3")
                    e(f"s_sub_co_i32 s96, {cnt_s}, s96")  # live rows in this wave's 8-row group
                    e("s_cmp_le_i32 s96, 0")
                    e(f"s_cbranch_scc1 {LD}_s")
                if not P.get("NODST", 0):  # NODST: ablation (timing only); DSTN < 4: ablation, only DSTN chunks
                    for i in range(P.get("DSTN", 4)):
                        if DSKIP:  # store i: rows 2i (lanes 0..15) and 2i+1 (lanes 16..31) of the group
                            e(f"s_sub_co_i32 s98, s96, {2 * i}")
                            e("s_cmp_gt_i32 s98, 1")
                            e("s_cselect_b32 s99, -1, 0xffff")
                            e("s_cmp_gt_i32 s98, 0")
                            e("s_cselect_b32 exec_lo, s99, 0")
                        e(
                            f"global_store_b128 v176, v[{quads[i]}:{quads[i] + 3}], s[100:101] "
                            f"offset:{i * 2 * 2 * N}" + th
                        )
                if DSKIP:
                    e("s_mov_b32 exec_lo, -1")
                    lab(f"{LD}_s")

            DBATCH = P.get("DBATCH", 0)  # two items per store burst: body 1 holds item i-1, body 0 stores both
            assert not DBATCH or not P.get("TIME", 0)  # (the hold VGPRs overlap the TIME probe's)
            HOLD = [228, 232, 244, 248]  # 4 quads, free in the DN kernel
            cur = [R + 32 + 4 * i for i in range(4)]
            cnt_cur = "s48" if final else "s102"
            if DBATCH and not final and sidx == 0:  # hold: copy the bf16 tile + its coordinates / count
                for q in range(4):
                    for i in range(4):
                        e(f"v_mov_b32 v{HOLD[q] + i}, v{cur[q] + i}")
                e("s_mov_b32 s64, s104")
                e("s_mov_b32 s65, s105")
                if DSKIP:
                    e(f"s_mov_b32 s66, {cnt_cur}")
                return
            e("v_lshrrev_b32 v176, 4, v1")
            e("v_and_b32 v177, 15, v1")
            e("s_wait_alu depctr_va_vdst(0)")
            e(f"v_lshlrev_b32 v176, {LG(2 * N)}, v176")
            e("v_lshl_add_u32 v176, v177, 4, v176")
            e("s_wait_alu depctr_va_vdst(0)")
            if DBATCH and sidx == 1:  # the held item first (body 0 reduce, or the final flush of a body-1 item)
                stores("s64", "s65", "s66", HOLD)
            stores("s104", "s105", cnt_cur, cur)
            return
        e(f"s_lshl_b32 s98, s104, {LG(2 * N)}")
        e(f"s_lshl_b32 s100, s105, {LG(2 * BN)}")
        e("s_lshl_b32 s101, s3, 6")
        e("s_add_co_u32 s100, s100, s101")
        e("s_add_co_u32 s98, s98, s100")
        e("s_add_nc_u64 s[100:101], s[8:9], s[98:99]")
        e(f"v_lshlrev_b32 v176, {LG(2 * N)}, v1")
        e("s_wait_alu depctr_va_vdst(0)")
        if not P.get("NODST", 0):  # NODST: ablation (timing only)
            for i in range(4):
                e(f"global_store_b128 v176, v[{R + 32 + 4 * i}:{R + 35 + 4 * i}], s[100:101] offset:{16 * i}" + th)
        return
    for i in range(32):
        e(f"v_max_num_f32 v{R + i}, 0, v{R + i}")
    for i in range(0, 32, 2):
        e(f"v_pk_mul_f32 v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}]")
    # amax: tree over 32 values (relu^2 >= 0)
    for i in range(16):
        e(f"v_max_num_f32 v{R + 32 + i}, v{R + i}, v{R + 16 + i}")
    for n in (8, 4, 2, 1):
        for i in range(n):
            e(f"v_max_num_f32 v{R + 32 + i}, v{R + 32 + i}, v{R + 32 + n + i}")
    e(f"v_mul_f32 v161, 0x3b124925, v{R + 32}")
    e("v_bfe_u32 v162, v161, 23, 8")
    e("v_and_b32 v163, 0x7fffff, v161")
    e("v_cmp_ne_u32_e32 vcc_lo, 0, v163")
    e("v_cmp_gt_u32_e64 s100, 0xfe, v162")
    e("s_and_b32 vcc_lo, vcc_lo, s100")
    e("v_cndmask_b32_e64 v163, 0, 1, vcc_lo")
    e("v_add_nc_u32 v162, v162, v163")
    e("v_max_u32 v162, 1, v162")
    e("v_sub_nc_u32 v164, 0xfe, v162")
    e("v_lshlrev_b32 v164, 23, v164")
    for i in range(32):
        e(f"v_mul_f32 v{R + i}, v{R + i}, v164")
    for i in range(4):
        e(f"v_cvt_scalef32_pk8_fp8_f32 v[{170 + 2 * i}:{171 + 2 * i}], v[{R + 8 * i}:{R + 7 + 8 * i}], 1.0")
    # stage (fp8 32 B per lane-row, scale byte) in LDS; remember the coordinates in v31 lanes 0/1
    if BURST:
        e("s_lshl_b32 s102, s103, 1")
        e("v_writelane_b32 v31, s104, s102")
        e("s_add_co_u32 s102, s102, 1")
        e("v_writelane_b32 v31, s105, s102")
        e(f"s_mul_i32 s102, s103, {STG}")
        e(f"v_mul_u32_u24 v165, {SR}, v1")
        e("s_lshl_b32 s97, s3, 5")
        e("s_add_co_u32 s97, s97, s102")
        e(f"v_add3_u32 v165, v165, s97, {S_OFF}")
        e("v_lshl_add_u32 v166, v1, 2, s3")
        e(f"v_add3_u32 v166, v166, s102, {SS_OFF}")
        if PADSKIP:
            e("s_wait_loadcnt 0x0")
            e(f"v_cmp_le_i32_e32 vcc_lo, 0, v{VTOK}")
            e(f"s_add_co_u32 s102, s103, {2 * MAXT}")
            e("v_writelane_b32 v31, vcc_lo, s102")
        e("s_add_co_u32 s103, s103, 1")
    else:
        e(f"v_writelane_b32 v31, s104, {2 * sidx}")
        e(f"v_writelane_b32 v31, s105, {2 * sidx + 1}")
        e(f"v_mul_u32_u24 v165, {SR}, v1")
        e("s_lshl_b32 s97, s3, 5")
        e(f"v_add3_u32 v165, v165, s97, {S_OFF + sidx * STG}")
        e("v_lshl_add_u32 v166, v1, 2, s3")
        e(f"v_add_nc_u32 v166, {SS_OFF + sidx * STG}, v166")
    e("s_wait_alu depctr_va_vdst(0)")
    if BM == 16:
        e("s_mov_b32 exec_lo, 0xffff")
    e("ds_store_b128 v165, v[170:173]")
    e("ds_store_b128 v165, v[174:177] offset:16")
    e("ds_store_b8 v166, v162")
    if BM == 16:
        e("s_mov_b32 exec_lo, -1")
    e("s_wait_dscnt 0x0")
    if final:
        e("s_barrier_signal -1")
        e("s_barrier_wait -1")
        if P.get("TSTORE", 0):
            blk_tstore(sidx)
        elif BURST:
            burst_flush()
        else:
            blk_writeout()
    else:
        e("s_barrier_signal -1")  # B0: partials read + staged tile written


def blk_tstore(sidx, dummy=False, log=False):
    """TDM store of the staged tile sidx: wave w stores Y rows 8w..8w+7 (128 B each) and their 4-B scale rows.
    dummy: if s29 < 2 (nothing staged yet) the target is the last (padding) tile of Y."""
    if not P.get("NOXW", 0):
        e("s_wait_xcnt 0x0")
    e(f"v_readlane_b32 s96, v31, {2 * sidx}")  # row0
    e(f"v_readlane_b32 s97, v31, {2 * sidx + 1}")  # block
    if dummy:
        e("s_lshl_b32 s98, s27, 5")
        e("s_sub_co_u32 s98, s98, 32")
        e("s_cmp_lt_u32 s29, 2")
        e("s_cselect_b32 s96, s98, s96")
        e("s_cselect_b32 s97, 0, s97")
    e("s_lshl_b32 s98, s3, 3")
    e("s_add_co_u32 s96, s96, s98")  # this wave's first row
    e("s_mov_b32 s99, 0")
    e("s_lshl_b32 s98, s96, 12")
    e("s_lshl_b32 s100, s97, 7")
    e("s_add_co_u32 s98, s98, s100")
    e("s_add_nc_u64 s[86:87], s[8:9], s[98:99]")
    e("s_bitset1_b32 s87, 31")
    e("s_lshl_b32 s98, s96, 7")
    e("s_lshl_b32 s100, s97, 2")
    e("s_add_co_u32 s98, s98, s100")
    e("s_add_nc_u64 s[90:91], s[10:11], s[98:99]")
    e("s_bitset1_b32 s91, 31")
    e("s_mov_b32 s84, 1")
    e(f"s_mul_i32 s85, s3, {8 * SR}")
    e(f"s_add_co_u32 s85, s85, {S_OFF + sidx * STG}")
    e("s_mov_b32 s88, 1")
    e("s_lshl_b32 s89, s3, 5")
    e(f"s_add_co_u32 s89, s89, {SS_OFF + sidx * STG}")
    if P.get("TSLEEP", 0):
        e(f"s_sleep {P['TSLEEP']}")
    if log:
        assert tdm_bound[0] + 2 <= 10, "TDM in flight would exceed 10 (store)"
        tdm_log.extend(["st", "st"])
        tdm_bound[0] += 2
    if not P.get("NOTS", 0):  # ablation (timing only)
        e("tensor_store_from_lds s[84:87], s[56:63]")
        e("tensor_store_from_lds s[88:91], s[64:71]")


def burst_flush():
    """Write the s103 staged tiles (slot k: 32 x 128 fp8 + 32 x 4 scales, coordinates in v31 lanes 2k/2k+1) to
    global; wave w writes rows 8w..8w+7 of every tile. Needs a barrier after the last staging. Resets s103."""
    e("s_wait_xcnt 0x0")
    e("s_mov_b32 s102, 0")
    lab(f".Lbl{len(out)}")
    L = out[-1][:-1]
    if not P.get("BFX0", 0):  # BFX0: ablation (timing only, unsafe)
        e("s_wait_xcnt 0x0")  # previous tile's stores have taken their SGPR bases / data VGPRs
    e("s_lshl_b32 s98, s102, 1")
    e("v_readlane_b32 s96, v31, s98")  # row0
    e("s_add_co_u32 s98, s98, 1")
    e("v_readlane_b32 s97, v31, s98")  # block
    if BF:  # lane k of v252 <- byte offset of flags[tile][block][wave] = row0 * 16 + block * 16 + wave * 4
        e("s_wait_alu depctr_va_sdst(0)")  # s96 / s97 from v_readlane
        if BM == 16:  # word 4 * (tile * 32 + block) + w, tile = row0 / 16: byte (2 * row0 + block) * 16 + 4 w
            e("s_lshl_b32 s98, s96, 1")
            e("s_add_co_u32 s98, s98, s97")
        else:
            e("s_add_co_u32 s98, s96, s97")
        e("s_lshl_b32 s98, s98, 4")
        e("s_lshl_b32 s99, s3, 2")
        e("s_add_co_u32 s98, s98, s99")
        e("v_writelane_b32 v252, s98, s102")
    if PADSKIP:
        e(f"s_add_co_u32 s98, s102, {2 * MAXT}")
        e("v_readlane_b32 s27, v31, s98")  # row-valid mask of tile k (s27 free after the prologue without TSTORE)
    e(f"s_mul_i32 s101, s102, {STG}")
    e("v_lshrrev_b32 v160, 3, v1")
    e("v_and_b32 v161, 7, v1")
    e(f"s_lshl_b32 s98, s3, {LG(BM // 4)}")
    e("v_add_nc_u32 v160, s98, v160")  # row r = 8w + l/8 (+4 for the 2nd half; BM=16: 4w + l/8)
    e(f"v_mul_u32_u24 v162, {SR}, v160")
    e("v_lshl_add_u32 v162, v161, 4, v162")
    e(f"v_add3_u32 v162, v162, s101, {S_OFF}")
    e("v_lshlrev_b32 v163, 12, v160")  # global row offset (4096 B/row)
    e("v_lshl_add_u32 v163, v161, 4, v163")
    e("v_add_nc_u32 v167, s98, v1")  # scales: lane l < 8 -> row 8w+l
    e("s_wait_alu depctr_va_vdst(0)")
    e("v_lshlrev_b32 v167, 2, v167")
    e("s_wait_alu depctr_va_vdst(0)")
    e(f"v_lshlrev_b32 v164, {0 if XSL else 5}, v167")  # row * 128 B (XSL: row * 4 B)
    e(f"v_add3_u32 v167, v167, s101, {SS_OFF}")
    e("s_wait_alu depctr_va_vdst(0)")
    e("ds_load_b128 v[168:171], v162")
    if BM == 32:
        e(f"ds_load_b128 v[172:175], v162 offset:{4 * SR}")
    e("ds_load_b32 v176, v167")
    e("s_mov_b32 s99, 0")
    e("s_lshl_b32 s98, s96, 12")
    e("s_lshl_b32 s100, s97, 7")
    e("s_add_co_u32 s98, s98, s100")
    e("s_add_nc_u64 s[100:101], s[8:9], s[98:99]")
    e("s_lshl_b32 s98, s96, 7")
    e(f"s_lshl_b32 s97, s97, {7 if XSL else 2}")  # XSL: block * 128 B
    e("s_add_co_u32 s98, s98, s97")
    e("s_add_nc_u64 s[96:97], s[10:11], s[98:99]")
    e("s_wait_dscnt 0x0")
    th = {
        "": "",
        "nt": " th:TH_STORE_NT",
        "ht": " th:TH_STORE_HT",
        "wb": " th:TH_STORE_WB",
        "lu": " th:TH_STORE_LU",
        "bp": " th:TH_STORE_BYPASS",
    }[P.get("STH", "")]
    if P.get("RGS", 3) & 1:
        if PADSKIP:  # rows r = 8w + l/8 and r + 4: store only if TileTok[row0 + r] >= 0
            e("v_lshrrev_b32_e64 v177, v160, s27")  # row-valid mask >> r
            e("v_and_b32 v177, 1, v177")
            e("v_add_nc_u32 v178, 4, v160")
            e("v_lshrrev_b32_e64 v178, v178, s27")
            e("v_and_b32 v178, 1, v178")
            e("s_mov_b32 s98, exec_lo")
            e("v_cmp_ne_u32_e32 vcc_lo, 0, v177")
            e("s_and_b32 exec_lo, s98, vcc_lo")
            e("global_store_b128 v163, v[168:171], s[100:101]" + th)
            e("v_cmp_ne_u32_e32 vcc_lo, 0, v178")
            e("s_and_b32 exec_lo, s98, vcc_lo")
            e("global_store_b128 v163, v[172:175], s[100:101] offset:16384" + th)
            e("s_mov_b32 exec_lo, s98")
        else:
            e("global_store_b128 v163, v[168:171], s[100:101]" + th + SCOPE)
            if BM == 32:
                e("global_store_b128 v163, v[172:175], s[100:101] offset:16384" + th + SCOPE)
    if P.get("RGS", 3) & 2:
        e("s_mov_b32 s98, exec_lo")
        e(f"s_mov_b32 exec_lo, {(1 << (BM // 4)) - 1:#x}")
        e("global_store_b32 v164, v176, s[96:97]" + SCOPE)
        e("s_mov_b32 exec_lo, s98")
    e("s_add_co_u32 s102, s102, 1")
    e("s_cmp_lt_u32 s102, s103")
    e(f"s_cbranch_scc1 {L}")
    if BF:  # this wave's rows of the s103 staged tiles are visible device-wide: their flags <- epoch
        e("s_wait_storecnt 0x0")
        e("s_bfm_b32 s98, s103, 0")
        e("s_mov_b32 s99, exec_lo")
        e("s_mov_b32 exec_lo, s98")
        e("v_mov_b32 v253, s18")
        e("s_wait_alu depctr_va_vdst(0)")
        e("global_store_b32 v252, v253, s[22:23] scope:SCOPE_DEV")
        e("s_mov_b32 exec_lo, s99")
    e("s_wait_xcnt 0x0")  # v160..176 are reduce temps
    e("s_mov_b32 s103, 0")


def blk_writeout():
    """Staged 32 x 128 fp8 tile + 32 x 4 scales -> global, full 128-B rows. Wave w: rows 8w..8w+7."""
    if not P.get("NOXW", 0):
        e("s_wait_xcnt 0x0")  # VMEM ops may not have consumed their SGPR/VGPR operands yet
    e("v_readlane_b32 s96, v31, 0")  # row0
    e("v_readlane_b32 s97, v31, 1")  # block
    if P.get("DUMMYST", 0):
        e("s_mov_b32 s96, 0")
        e("s_mov_b32 s97, 0")
    e("v_lshrrev_b32 v160, 3, v1")  # row in group of 4
    e("v_and_b32 v161, 7, v1")  # 16-B chunk
    e("s_lshl_b32 s98, s3, 3")
    e("v_add_nc_u32 v160, s98, v160")  # row r = 8w + l/8 (+4 for the 2nd half)
    e(f"v_mul_u32_u24 v162, {SR}, v160")
    e("v_lshl_add_u32 v162, v161, 4, v162")
    e(f"v_add_nc_u32 v162, {S_OFF}, v162")
    e("v_lshlrev_b32 v163, 12, v160")  # global row offset (4096 B/row)
    e("v_lshl_add_u32 v163, v161, 4, v163")
    e("v_lshlrev_b32 v164, 7, v1")  # scales: lane l < 8 -> row 8w+l
    e("v_lshlrev_b32 v167, 2, v1")
    e("s_wait_alu depctr_va_vdst(0)")
    e("ds_load_b128 v[168:171], v162")
    e(f"ds_load_b128 v[172:175], v162 offset:{4 * SR}")
    e("v_add_nc_u32 v167, s98, v1")
    e("s_wait_alu depctr_va_vdst(0)")
    e("v_lshlrev_b32 v167, 2, v167")
    e("v_lshlrev_b32 v164, 7, v167")
    e("v_lshrrev_b32 v164, 2, v164")
    e(f"v_add_nc_u32 v167, {SS_OFF}, v167")
    e("s_wait_alu depctr_va_vdst(0)")
    e("ds_load_b32 v176, v167")
    e("s_mov_b32 s99, 0")
    e("s_lshl_b32 s98, s96, 12")
    e("s_lshl_b32 s100, s97, 7")
    e("s_add_co_u32 s98, s98, s100")
    e("s_add_nc_u64 s[100:101], s[8:9], s[98:99]")
    e("s_lshl_b32 s98, s96, 7")
    e("s_lshl_b32 s97, s97, 2")
    e("s_add_co_u32 s98, s98, s97")
    e("s_add_nc_u64 s[96:97], s[10:11], s[98:99]")
    e("s_wait_dscnt 0x0")
    if P.get("RGS", 3) & 1:
        th = P.get("STH", "")
        th = {
            "": "",
            "nt": " th:TH_STORE_NT",
            "ht": " th:TH_STORE_HT",
            "wb": " th:TH_STORE_WB",
            "lu": " th:TH_STORE_LU",
            "bp": " th:TH_STORE_BYPASS",
        }[th]
        e("global_store_b128 v163, v[168:171], s[100:101]" + th)
        e("global_store_b128 v163, v[172:175], s[100:101] offset:16384" + th)
    if P.get("RGS", 3) & 2:
        e("s_mov_b32 s98, exec_lo")
        e("s_mov_b32 exec_lo, 0xff")
        e("global_store_b32 v164, v176, s[96:97]")
        e("s_mov_b32 exec_lo, s98")


# ------------------------------------------------------------------ BM=64 epilogue (one acc bank, 32-row partial region)
# The 256 accumulators fill the high page, so item i's partial leaves the registers at the end of item i (before
# item i+1's first WMMA). The partial region holds 32 rows a wave, so the 64 rows go through it in two passes.
# With FULLBAR every barrier is full. End of item i: store rows 0..31, barrier | reduce rows 0..31 (read, barrier,
# epilogue) | store rows 32..63, barrier. Item i+1 at RD_AT: reduce rows 32..63 (read, barrier, epilogue).


def blk_store64h(h):
    """Accumulator rows 32h..32h+31 (mt 2h, 2h+1) -> this wave's 32-row partial region."""
    e("s_wait_xcnt 0x0")
    e("s_wait_alu depctr_va_vdst(0)")  # the item's last WMMAs / the previous pass's VALU are done
    e(f"v_and_b32 v{VST}, 15, v1")
    e(f"v_lshrrev_b32 v{VST + 1}, 4, v1")
    e("s_wait_alu depctr_va_vdst(0)")
    e(f"v_mul_u32_u24 v{VTMP}, {RR}, v{VST}")
    e(f"v_lshl_add_u32 v{VTMP}, v{VST + 1}, 5, v{VTMP}")
    e(f"v_add_nc_u32 v{VTMP}, s39, v{VTMP}")
    e("s_wait_alu depctr_va_vdst(0)")
    e("s_set_vgpr_msb 0x4")  # data (src1) from the high page
    for t in range(8):
        for mt in (2 * h, 2 * h + 1):
            d = acc(t, mt, 0)
            o = (mt - 2 * h) * 16 * RR + t * 64
            e(f"ds_store_b128 v{VTMP}, v[{d}:{d + 3}] offset:{o}")
            e(f"ds_store_b128 v{VTMP}, v[{d + 4}:{d + 7}] offset:{o + 16}")
    e("s_set_vgpr_msb 0")
    e("s_wait_dscnt 0x0")
    e("s_barrier_signal -1")  # partials in LDS


def burst_flush64():
    """BM=64 burst_flush: tile k = 64 rows; wave w writes rows 8w..8w+7 and 32+8w..32+8w+7."""
    e("s_wait_xcnt 0x0")
    e("s_mov_b32 s102, 0")
    lab(f".Lbl{len(out)}")
    L = out[-1][:-1]
    e("s_wait_xcnt 0x0")
    e("s_lshl_b32 s98, s102, 1")
    e("v_readlane_b32 s96, v31, s98")  # row0
    e("s_add_co_u32 s98, s98, 1")
    e("v_readlane_b32 s97, v31, s98")  # block
    e(f"s_mul_i32 s101, s102, {STG}")
    e("v_lshrrev_b32 v160, 3, v1")
    e("v_and_b32 v161, 7, v1")
    e("s_lshl_b32 s98, s3, 3")
    e("v_add_nc_u32 v160, s98, v160")  # row r = 8w + l/8 (+4, +32, +36)
    e(f"v_mul_u32_u24 v162, {SR}, v160")
    e("v_lshl_add_u32 v162, v161, 4, v162")
    e(f"v_add3_u32 v162, v162, s101, {S_OFF}")
    e("v_lshlrev_b32 v163, 12, v160")  # global row offset (4096 B/row)
    e("v_lshl_add_u32 v163, v161, 4, v163")
    e("v_add_nc_u32 v167, s98, v1")  # scales: lane l < 8 -> row 8w+l
    e("s_wait_alu depctr_va_vdst(0)")
    e("v_lshlrev_b32 v167, 2, v167")
    e("s_wait_alu depctr_va_vdst(0)")
    e("v_lshlrev_b32 v164, 5, v167")  # row * 128 B
    e(f"v_add3_u32 v167, v167, s101, {SS_OFF}")
    e("s_wait_alu depctr_va_vdst(0)")
    e("ds_load_b128 v[168:171], v162")
    e(f"ds_load_b128 v[172:175], v162 offset:{4 * SR}")
    e(f"ds_load_b128 v[178:181], v162 offset:{32 * SR}")
    e(f"ds_load_b128 v[182:185], v162 offset:{36 * SR}")
    e("ds_load_b32 v176, v167")
    e("ds_load_b32 v177, v167 offset:128")
    e("s_mov_b32 s99, 0")
    e("s_lshl_b32 s98, s96, 12")
    e("s_lshl_b32 s100, s97, 7")
    e("s_add_co_u32 s98, s98, s100")
    e("s_add_nc_u64 s[100:101], s[8:9], s[98:99]")
    e("s_lshl_b32 s98, s96, 7")
    e("s_lshl_b32 s97, s97, 2")
    e("s_add_co_u32 s98, s98, s97")
    e("s_add_nc_u64 s[96:97], s[10:11], s[98:99]")
    e("s_wait_dscnt 0x0")
    th = {"": "", "nt": " th:TH_STORE_NT", "ht": " th:TH_STORE_HT", "wb": " th:TH_STORE_WB"}[P.get("STH", "")]
    e("global_store_b128 v163, v[168:171], s[100:101]" + th)
    e("global_store_b128 v163, v[172:175], s[100:101] offset:16384" + th)
    e(f"global_store_b128 v163, v[178:181], s[100:101] offset:{32 * 4096}" + th)
    e(f"global_store_b128 v163, v[182:185], s[100:101] offset:{36 * 4096}" + th)
    e("s_mov_b32 s98, exec_lo")
    e("s_mov_b32 exec_lo, 0xff")
    e("global_store_b32 v164, v176, s[96:97]")
    e(f"global_store_b32 v164, v177, s[96:97] offset:{32 * 128}")
    e("s_mov_b32 exec_lo, s98")
    e("s_add_co_u32 s102, s102, 1")
    e("s_cmp_lt_u32 s102, s103")
    e(f"s_cbranch_scc1 {L}")
    e("s_wait_xcnt 0x0")  # v160..185 are reduce temps / X parity-1 operands
    e("s_mov_b32 s103, 0")


def blk_reduce64h(h, cnt, final=False):
    """BM=64: reduce rows 32h..32h+31 of the item in the partial region (row0 s104, block s105; DN live rows cnt).
    Ends the region's reads with a barrier unless final; h == 1 completes the staged tile (s103 += 1)."""
    e("s_wait_xcnt 0x0")
    e("s_barrier_wait -1")
    e("s_wait_alu depctr_va_vdst(0)")  # WMMAs that read the (dead) parity-1 X operands in v128..191 are done
    if BURST and h == 0:  # all slots used: write them out (every wave staged them before an earlier barrier)
        lab(f".Lbf{len(out)}")
        L = out[-1][:-1]
        e(f"s_cmp_lt_u32 s103, {MAXT}")
        e(f"s_cbranch_scc1 {L}_s")
        burst_flush64()
        lab(f"{L}_s")
    if DN:  # wave w reduces rows 8w..8w+7 of the 32-row half
        e("v_lshrrev_b32 v128, 4, v1")
        e("v_and_b32 v129, 15, v1")
        e(f"s_mul_i32 s97, s3, {8 * RR}")
        e("s_wait_alu depctr_va_vdst(0)")
        e(f"v_mul_u32_u24 v{VTMP}, {RR}, v128")
        e(f"v_lshl_add_u32 v{VTMP}, v129, 5, v{VTMP}")
        e(f"v_add_nc_u32 v{VTMP}, s97, v{VTMP}")
        offs = [(i // 2) * 2 * RR + (i % 2) * 16 for i in range(8)]
    else:  # lane = row, wave w: columns 32w..32w+31
        e(f"v_mul_u32_u24 v{VTMP}, {RR}, v1")
        e("s_lshl_b32 s97, s3, 7")
        e(f"v_add_nc_u32 v{VTMP}, s97, v{VTMP}")
        offs = [16 * i for i in range(8)]
        if BURST and h == 0:  # coordinates of this tile in v31 lanes 2k / 2k+1
            e("s_lshl_b32 s102, s103, 1")
            e("v_writelane_b32 v31, s104, s102")
            e("s_add_co_u32 s102, s102, 1")
            e("v_writelane_b32 v31, s105, s102")
    e("s_wait_alu depctr_va_vdst(0)")
    for wp in range(4):
        e(f"v_add_nc_u32 v{224 + wp}, {P_OFF + wp * PREG}, v{VTMP}")
    e("s_wait_alu depctr_va_vdst(0)")
    for wp in range(3):
        for i in range(8):
            b = R + 32 * wp + 4 * i
            e(f"ds_load_b128 v[{b}:{b + 3}], v{224 + wp} offset:{offs[i]}")
    e("s_wait_dscnt 0x0")
    for wp in (1, 2):
        for i in range(0, 32, 2):
            e(f"v_pk_add_f32 v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}], v[{R + 32 * wp + i}:{R + 1 + 32 * wp + i}]")
    e("s_wait_alu depctr_va_vdst(0)")
    for i in range(8):
        e(f"ds_load_b128 v[{R + 32 + 4 * i}:{R + 35 + 4 * i}], v227 offset:{offs[i]}")
    e("s_wait_dscnt 0x0")
    if not final:
        e("s_barrier_signal -1")  # every wave is done reading the partial region (and the burst flush's reads)
    for i in range(0, 32, 2):
        e(f"v_pk_add_f32 v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}], v[{R + 32 + i}:{R + 33 + i}]")
    if DN:  # bf16 rows 32h + 8w + 2i + l/16, 2 rows a store, live rows only (DSKIP)
        for i in range(16):
            e(f"v_cvt_pk_bf16_f32 v{R + 32 + i}, v{R + 2 * i}, v{R + 2 * i + 1}")
        th = {"": "", "nt": " th:TH_STORE_NT", "ht": " th:TH_STORE_HT", "wb": " th:TH_STORE_WB"}[P.get("STH", "")]
        e("v_lshrrev_b32 v176, 4, v1")
        e("v_and_b32 v177, 15, v1")
        e("s_wait_alu depctr_va_vdst(0)")
        e(f"v_lshlrev_b32 v176, {LG(2 * N)}, v176")
        e("v_lshl_add_u32 v176, v177, 4, v176")
        e("s_wait_alu depctr_va_vdst(0)")
        e("s_mov_b32 s99, 0")
        e("s_lshl_b32 s98, s3, 3")
        e(f"s_add_co_u32 s98, s98, {32 * h}")
        e("s_add_co_u32 s98, s98, s104")
        e(f"s_lshl_b32 s98, s98, {LG(2 * N)}")
        e(f"s_lshl_b32 s100, s105, {LG(2 * BN)}")
        e("s_add_co_u32 s98, s98, s100")
        e("s_add_nc_u64 s[100:101], s[8:9], s[98:99]")
        DSKIP = P.get("DSKIP", 0)
        assert not DSKIP or CNT
        if DSKIP:
            lab(f".Ld{len(out)}")
            LD = out[-1][:-1]
            e("s_lshl_b32 s96, s3, 3")
            e(f"s_add_co_u32 s96, s96, {32 * h}")
            e(f"s_sub_co_i32 s96, {cnt}, s96")  # live rows in this wave's 8-row group
            e("s_cmp_le_i32 s96, 0")
            e(f"s_cbranch_scc1 {LD}_s")
        for i in range(4):
            if DSKIP:
                e(f"s_sub_co_i32 s98, s96, {2 * i}")
                e("s_cmp_gt_i32 s98, 1")
                e("s_cselect_b32 s99, -1, 0xffff")
                e("s_cmp_gt_i32 s98, 0")
                e("s_cselect_b32 exec_lo, s99, 0")
            e(f"global_store_b128 v176, v[{R + 32 + 4 * i}:{R + 35 + 4 * i}], s[100:101] offset:{i * 2 * 2 * N}" + th)
        if DSKIP:
            e("s_mov_b32 exec_lo, -1")
            lab(f"{LD}_s")
        e("s_wait_xcnt 0x0")  # the stores have read v160..177 (X parity-1 operands / the next pass follow)
        e("s_wait_alu depctr_va_vdst(0)")
        return
    for i in range(32):
        e(f"v_max_num_f32 v{R + i}, 0, v{R + i}")
    for i in range(0, 32, 2):
        e(f"v_pk_mul_f32 v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}], v[{R + i}:{R + 1 + i}]")
    for i in range(16):
        e(f"v_max_num_f32 v{R + 32 + i}, v{R + i}, v{R + 16 + i}")
    for n in (8, 4, 2, 1):
        for i in range(n):
            e(f"v_max_num_f32 v{R + 32 + i}, v{R + 32 + i}, v{R + 32 + n + i}")
    e(f"v_mul_f32 v161, 0x3b124925, v{R + 32}")
    e("v_bfe_u32 v162, v161, 23, 8")
    e("v_and_b32 v163, 0x7fffff, v161")
    e("v_cmp_ne_u32_e32 vcc_lo, 0, v163")
    e("v_cmp_gt_u32_e64 s100, 0xfe, v162")
    e("s_and_b32 vcc_lo, vcc_lo, s100")
    e("v_cndmask_b32_e64 v163, 0, 1, vcc_lo")
    e("v_add_nc_u32 v162, v162, v163")
    e("v_max_u32 v162, 1, v162")
    e("v_sub_nc_u32 v164, 0xfe, v162")
    e("v_lshlrev_b32 v164, 23, v164")
    for i in range(32):
        e(f"v_mul_f32 v{R + i}, v{R + i}, v164")
    for i in range(4):
        e(f"v_cvt_scalef32_pk8_fp8_f32 v[{170 + 2 * i}:{171 + 2 * i}], v[{R + 8 * i}:{R + 7 + 8 * i}], 1.0")
    e(f"s_mul_i32 s102, s103, {STG}")  # stage rows 32h + lane of slot s103
    e(f"v_mul_u32_u24 v165, {SR}, v1")
    e("s_lshl_b32 s97, s3, 5")
    e("s_add_co_u32 s97, s97, s102")
    e(f"v_add3_u32 v165, v165, s97, {S_OFF + h * 32 * SR}")
    e("v_lshl_add_u32 v166, v1, 2, s3")
    e(f"v_add3_u32 v166, v166, s102, {SS_OFF + h * 32 * 4}")
    e("s_wait_alu depctr_va_vdst(0)")
    e("ds_store_b128 v165, v[170:173]")
    e("ds_store_b128 v165, v[174:177] offset:16")
    e("ds_store_b8 v166, v162")
    e("s_wait_dscnt 0x0")
    if h == 1:
        e("s_add_co_u32 s103, s103, 1")
    if final:
        e("s_barrier_signal -1")  # every wave staged the tile
        e("s_barrier_wait -1")
        burst_flush64()
    e("s_wait_alu depctr_va_vdst(0)")


ST_AT = P.get("ST_AT", 1)  # deferred store before the TDM wait of step ST_AT, reduce before step RD_AT
RD_AT = P.get("RD_AT", 3)
assert 1 <= ST_AT < RD_AT < NSTEP
assert 2 + 4 * NS <= 18


def dn_tstore(final):
    """DN TDM store of this wave's staged 8 rows (s[88:91] set by blk_reduce). Not final: the reduce is skipped at
    runtime for the first item (s29 == 0); a dummy TDM load into the stage keeps the static tensorcnt counts exact."""
    assert tdm_bound[0] + 1 <= 10, "TDM in flight would exceed 10 (DN store)"
    tdm_log.append("st")
    tdm_bound[0] += 1
    st = "tensor_store_from_lds s[88:91], s[56:63]"
    if P.get("NOTS", 0):  # ablation: still one TDM op (a load into the stage), no global writes
        st = "tensor_load_to_lds s[88:91], s[56:63]"
    if final:
        e(st)
        return
    lab(f".Lt{len(out)}")
    L = out[-1][:-1]
    e("s_cmp_eq_u32 s29, 0")
    e(f"s_cbranch_scc1 {L}_d")
    e(st)
    e(f"s_branch {L}_e")
    lab(f"{L}_d")
    e("s_mov_b32 s88, 1")
    e(f"s_mov_b32 s89, {S_OFF}")
    e("s_mov_b64 s[90:91], s[8:9]")
    e("s_bitset1_b32 s91, 31")
    e("tensor_load_to_lds s[88:91], s[56:63]")
    lab(f"{L}_e")


def guarded(fn, *a):
    if (
        P.get("NOBLK", 0) == 1
        or (P.get("NOBLK", 0) == 2 and fn is blk_reduce)
        or (P.get("NOBLK", 0) == 3 and fn is blk_store)
    ):
        return
    lab(f".Lg{len(out)}")
    L = out[-1][:-1]
    e("s_cmp_eq_u32 s29, 0")
    e(f"s_cbranch_scc1 {L}_s")
    BLK[0] = True
    fn(*a)
    BLK[0] = False
    lab(f"{L}_s")


# ------------------------------------------------------------------ item body (two parities)
if BF and DN and P.get("BFW0", 0):  # experiment: check first, then the first steps in the normal order
    bf_check()
    for j in range(NS):
        issue_step(j, j)
elif BF and DN:  # first item: W of its first NS steps, then the flag check, then their X / XS
    for j in range(NS):
        issue_step(j, j, "w")
    bf_check()
    for j in range(NS):
        issue_step(j, j, "x")
elif QG:  # first item: W of its first NS steps, then the row-ready check, then their WS / X / XS
    for j in range(NS):
        issue_step(j, j, "w")
    qg_check()
    for j in range(NS):
        issue_step(j, j, "x")
else:
  for j in range(NSW if SPLIT else NS):  # first item's steps
    if SPLIT:
        issue_w(j, j)
        if j < NSX:
            issue_x(j, j)
    else:
        issue_step(j, j)
OPS = (1 + (1 if XT and not P.get("NOX", 0) else 0)) if PK else 2 - (P.get("NOWS", 0) or P.get("WSA", 0))
e("s_mov_b32 s29, 0")  # no previous item yet
e("s_mov_b32 s103, 0")  # BURST: staged tiles
e("s_barrier_signal -1")  # initial B0
INIT_TDM = (list(tdm_log), list(async_log), list(tdm_bound))


def body(bank):
    global tdm_log, async_log, tdm_bound
    tdm_log, async_log, tdm_bound = list(INIT_TDM[0]), list(INIT_TDM[1]), list(INIT_TDM[2])
    pb = 1 - bank
    lab(f".Litem{bank}")
    stamp(0)
    e("s_mov_b32 s4, s28")
    e("s_mov_b32 s5, s26")
    if DN and CNT:
        e("s_mov_b32 s102, s48")  # DN: live rows of the previous item (its deferred reduce stores only those)
    if MSKIP or (DN and CNT):
        e("s_mov_b32 s48, s27")  # s27 becomes the next item's count at swap_in_next
    if ROT:
        e("s_mov_b32 s50, s49")
    e(f"s_lshl_b32 s6, s4, {LG(BM)}")
    advance_item()
    if ROLL:
        e(f"s_mov_b32 s56, {NS}")  # issue counter: the first refill of the body is step NS
        ROLLB[0] = True
        rstart = len(out)
    groups = []
    for q in range(NCH):
        groups.append(("X", q, -1, q * 8))
        for t in range(8):
            groups.append(("W", q, t, q * 8 + t))
    ds_count, last_ds, gi, waited, next_step = [0], {}, [0], set(), [NS]
    next_w, next_x = [NSW], [NSX]  # SPLIT: next W / X step to issue (>= NSTEP: the next item's)
    valu, last_read = [0], {}

    def war_guard(key):
        if key in last_read:
            n = valu[0] - 1 - last_read[key]
            if n < 15:
                e(f"s_wait_alu depctr_va_vdst({n})")

    def emit_group(k):
        kind, q, t, _ = groups[k]
        s, c = divmod(q, CH)
        sl, p = s % NS, q % 2
        slw, slx = (s % NSW, s % NSX) if SPLIT else (sl, sl)
        war_guard(("X", p) if kind == "X" else ("W", (q * 8 + t) % 4))
        if kind == "X":
            if s not in waited:
                if s == ST_AT and BM == 32 and not ONEB:
                    guarded(blk_store, pb, ds_count)
                    if P.get("TSTORE", 0):
                        blk_tstore(bank, dummy=True, log=True)  # tile i-2 (same parity as this item)
                if s == RD_AT and BM == 64:
                    guarded(blk_reduce64h, 1, "s102")
                elif s == RD_AT:
                    guarded(blk_reduce, False, pb if P.get("TSTORE", 0) or DTS or P.get("DBATCH", 0) else 0)
                    if DTS:
                        dn_tstore(False)
                wait_step(s)
                waited.add(s)
                if s == 0:
                    stamp(1)
            for mt in range(BM // 16):
                b = XB[p] + 16 * mt
                for i in range(4):
                    if not P.get("NOXR", 0):  # NOXR: ablation (timing only): X LDS reads dropped (still counted)
                        e(
                            f"ds_load_b128 v[{b + 4 * i}:{b + 4 * i + 3}], v{VX[slx]} offset:{c * 128 + mt * 16 * XR + 32 * i}"
                        )
                    ds_count[0] += 1
            for jp in range(4):
                so = jp * ROWB + c * UNIT + 2048 if PK and not SX else jp * BK + c * 128
                e(f"ds_load_b32 v{VSC[p] + jp}, v{VWS[slw]} offset:{so}")
                ds_count[0] += 1
            e(f"ds_load_b32 v{VSC[p] + 4}, v{VXS[slx]} offset:{c * 4}")
            ds_count[0] += 1
            if BM == 64:  # scales of rows 32..63
                e(f"ds_load_b32 v{VXS2[p]}, v{VXS[slx]} offset:{32 * (BK // 32) + c * 4}")
                ds_count[0] += 1
        else:
            r = VWR + 8 * ((q * 8 + t) % 4)
            o = (t // 2) * ROWB + c * UNIT + (t % 2) * 1024 if PK else t * BK * 8 + c * 1024
            e(f"ds_load_b128 v[{r}:{r + 3}], v{VW[slw]} offset:{o}")
            e(f"ds_load_b128 v[{r + 4}:{r + 7}], v{VW[slw]} offset:{o + 512}")
            ds_count[0] += 2
        last_ds[k] = ds_count[0] - 1

    def can_issue(k, u):
        kind, q, _t, need = groups[k]
        if need > u + LA or q // CH >= (min(next_w[0], next_x[0]) if SPLIT else next_step[0]):
            return False
        if kind == "W":
            return need - 4 < u
        return (q - 1) * 8 <= u

    for u in range(NCH * 8):
        q, t = divmod(u, 8)
        if ROLL and u % 8 == 5:
            out.append("@@U")
        while gi[0] < len(groups) and can_issue(gi[0], u):
            emit_group(gi[0])
            gi[0] += 1
        need = max(last_ds[q * 9], last_ds[q * 9 + 1 + t])
        e(f"s_wait_dscnt {min(63, ds_count[0] - 1 - need):#x}")
        s, c = divmod(q, CH)
        if c == CH - 1 and t == 7:  # all LDS reads of step s done -> refill its slot
            last_of_step = max(v for k, v in last_ds.items() if groups[k][1] // CH == s)
            e(f"s_wait_dscnt {min(63, ds_count[0] - 1 - last_of_step):#x}")
            j = next_step[0]
            if SPLIT:  # refill W slot s % NSW with step s + NSW, X slot s % NSX with step s + NSX
                for nxt, fn, part in ((next_w, issue_w, "w"), (next_x, issue_x, "x")):
                    jj = nxt[0]
                    if jj < NSTEP:
                        fn(jj, jj)
                        if jj == NSTEP - 1:
                            swap_in_next(part)
                    else:
                        fn(jj - NSTEP, f"next{jj - NSTEP}")
                    nxt[0] += 1
            elif j < NSTEP:
                issue_step(j, j)
                if ROLL:
                    out.append("@@I")
                if j == NSTEP - 1:
                    if ROLL:
                        out.append("@@S<")
                    swap_in_next()
                    if ROLL:
                        out.append("@@S>")
            else:
                issue_step(j - NSTEP, f"next{j - NSTEP}")
                if ROLL:
                    out.append("@@I")
            next_step[0] += 1
        p = q % 2
        a = VWR + 8 * (u % 4)
        e("s_set_vgpr_msb 0x50")  # D, C in the high page
        for mt in range(BM // 16):
            b = XB[p] + 16 * mt
            d = acc(t, mt, bank)
            if mt >= 1 and MSKIP:
                lab(f".Lm{len(out)}")
                LM = out[-1][:-1]
                e(f"s_cmp_le_u32 s48, {16 * mt}")
                if q == 0 and P.get("MZERO", 1):  # skipped: rows 16..31 of the output must still be zeros
                    e(f"s_cbranch_scc0 {LM}_w")  # (the stock down GEMM multiplies pad rows too: non-zero = power)
                    for i in range(8):
                        e(f"v_mov_b32 v{d + i}, 0")
                    e(f"s_branch {LM}_s")
                    lab(f"{LM}_w")
                else:
                    e(f"s_cbranch_scc1 {LM}_s")
            mods = "matrix_a_fmt:MATRIX_FMT_FP4"
            if t % 2:
                mods += " matrix_a_scale:MATRIX_SCALE_ROW1"
            if mt % 2:
                mods += " matrix_b_scale:MATRIX_SCALE_ROW1"
            cin = "0" if q == 0 else f"v[{d}:{d + 7}]"
            xsc = VSC[p] + 4 if mt < 2 else VXS2[p]
            e(
                f"v_wmma_scale_f32_16x16x128_f8f6f4 v[{d}:{d + 7}], v[{a}:{a + 7}], v[{b}:{b + 15}], {cin}, "
                f"v{VSC[p] + t // 2}, v{xsc} {mods}"
            )
            last_read[("X", p)] = valu[0]
            last_read[("W", u % 4)] = valu[0]
            valu[0] += 1
            if mt >= 1 and MSKIP:
                lab(f"{LM}_s")
        e("s_set_vgpr_msb 0")
    assert gi[0] == len(groups) and next_step[0] == NSTEP + NS
    if SPLIT:
        assert next_w[0] == NSTEP + NSW and next_x[0] == NSTEP + NSX
        assert tdm_log[-NSW:] == [f"next{j}" for j in range(NSW)] and tdm_log[:NSW] == list(range(NSW))
        AX = 2 * (BK // 16 + 1)
        assert async_log[-NSX * AX :] == [f"next{j}" for j in range(NSX) for _ in range(AX)]
        assert async_log[: NSX * AX] == [j for j in range(NSX) for _ in range(AX)]
    else:
        assert tdm_log[-OPS * NS :] == [f"next{j}" for j in range(NS) for _ in range(OPS)]
    if BM == 64:  # one acc bank: the partial leaves the registers before the next item's first WMMA
        blk_store64h(0)
    if ONEB:  # one body: the partial leaves the acc bank at the item's end (not at ST_AT of the next item)
        blk_store(bank, ds_count)
    ROLLB[0] = False
    # item done: it becomes "previous"
    e("s_mov_b32 s104, s6")
    e("s_mov_b32 s105, s5")
    if BM == 64:
        blk_reduce64h(0, "s48")  # rows 0..31 (s48: this item's live rows)
        blk_store64h(1)  # rows 32..63; reduced at RD_AT of the next item (or below, final)
    if PADSKIP:
        e("s_wait_xcnt 0x0")
        e("s_lshl_b32 s98, s104, 2")
        e("s_mov_b32 s99, 0")
        e("s_add_nc_u64 s[96:97], s[22:23], s[98:99]")
        e(f"v_lshlrev_b32 v{VTOK}, 2, v1")
        e("s_wait_alu depctr_va_vdst(0)")
        e(f"global_load_b32 v{VTOK}, v{VTOK}, s[96:97]")
    stamp(2)
    if P.get("TIME", 0):
        e("v_add_nc_u32 v233, 1, v233")
    e("s_add_co_u32 s29, s29, 1")
    e("s_min_u32 s29, s29, 2")
    e("s_cmp_lg_u32 s2, 0")
    e(f"s_cbranch_scc1 .Litem{bank if ONEB else 1 - bank}")
    EPI[0] = True
    e("s_wait_dscnt 0x0")
    stamp(2, 31)
    if BURST and P.get("EARLYFL", 0):  # write tiles 0..k-1 now (staged + barriered); overlaps the final store/reduce
        burst_flush()
    if BM == 32 and not ONEB:
        blk_store(bank, [0])
    if P.get("TSTORE", 0):
        lab(f".Lfl{len(out)}")
        L = out[-1][:-1]
        e("s_cmp_lt_u32 s29, 2")
        e(f"s_cbranch_scc1 {L}_s")
        blk_tstore(pb)  # tile i-1, staged in this body
        lab(f"{L}_s")
    if BM == 64:
        blk_reduce64h(1, "s48", final=True)
    else:
        blk_reduce(final=True, sidx=bank if P.get("TSTORE", 0) or DTS or P.get("DBATCH", 0) else 0)
    if DTS:
        dn_tstore(True)
    stamp(1, 31)
    stamp(1, 29, cyc=True)
    e("s_branch .Lend")
    EPI[0] = False
    if ROLL:
        roll_body(rstart, bank)


def roll_body(start, bank):
    """Units 4..15 of the body just emitted -> a 3-iteration loop over units 4..7 (see ROLL)."""
    seg = out[start:]
    del out[start:]
    pieces, cur = [], []
    for ln in seg:
        if ln == "@@U":
            pieces.append(cur)
            cur = []
        else:
            cur.append(ln)
    pieces.append(cur)
    assert len(pieces) == NSTEP + 1, len(pieces)  # pre, units 1..15, tail (u = 125..)

    def norm(pc):
        r, skip = [], False
        for ln in pc:
            if ln == "@@S<":
                skip = True
            elif ln == "@@S>":
                skip = False
            elif not skip and ln != "@@I":
                r.append(ln)
        return r

    assert all(("@@S<" in pc) == (i == 12) for i, pc in enumerate(pieces))
    for s in range(4, 12):
        assert norm(pieces[s]) == norm(pieces[s + 4]), f"unit {s} != unit {s + 4}"
    for pc in pieces[4:16]:
        assert not any(ln.endswith(":") and not ln.startswith("\t") for ln in norm(pc)), "label inside a rolled unit"
    u12 = pieces[12]
    sw = u12[u12.index("@@S<") + 1 : u12.index("@@S>")]
    assert u12[u12.index("@@S<") - 1] == "@@I"
    t4 = []
    for ln in pieces[4]:
        if ln == "@@I":  # after the refill of step 7 / 11 / 15: swap_in_next only in the last iteration
            assert not t4 or True
            t4 += ["\ts_cmp_lg_u32 s56, 16", f"\ts_cbranch_scc1 .Lnosw{bank}"] + sw + [f".Lnosw{bank}:"]
        else:
            t4.append(ln)
    assert sum(1 for ln in pieces[4] if ln == "@@I") == 1
    body_ = pieces[0] + pieces[1] + pieces[2] + pieces[3] + [f".Lroll{bank}:"] + t4 + pieces[5] + pieces[6] + pieces[7]
    body_ += ["\ts_cmp_lg_u32 s56, 19", f"\ts_cbranch_scc1 .Lroll{bank}"] + pieces[16]
    out.extend(ln for ln in body_ if not ln.startswith("@@"))


body(0)
if not ONEB:
    body(1)
lab(".Lend")
e("s_wait_tensorcnt 0x0")
e("s_wait_asynccnt 0x0")
e("s_endpgm")
lab(".Lfunc_end")
e(f".size\t{SYM}, .Lfunc_end-{SYM}")

KA = 128 if QG else (120 if BF else (104 if CNT else 96))
out.append(
    f"""
	.rodata
	.p2align 6
	.amdhsa_kernel {SYM}
		.amdhsa_group_segment_fixed_size {LDS}
		.amdhsa_kernarg_size {KA}
		.amdhsa_user_sgpr_count 2
		.amdhsa_user_sgpr_kernarg_segment_ptr 1
		.amdhsa_wavefront_size32 1
		.amdhsa_system_sgpr_workgroup_id_x 1
		.amdhsa_system_vgpr_workitem_id 0
		.amdhsa_next_free_vgpr 512
		.amdhsa_next_free_sgpr 106
		.amdhsa_reserve_vcc 1
		.amdhsa_float_denorm_mode_32 3
		.amdhsa_float_denorm_mode_16_64 3
	.end_amdhsa_kernel
	.amdgpu_metadata
---
amdhsa.version: [ 1, 2 ]
amdhsa.kernels:
  - .name: {SYM}
    .symbol: {SYM}.kd
    .kernarg_segment_size: {KA}
    .kernarg_segment_align: 8
    .group_segment_fixed_size: {LDS}
    .private_segment_fixed_size: 0
    .wavefront_size: 32
    .sgpr_count: 108
    .vgpr_count: 512
    .max_flat_workgroup_size: 128
    .args:
"""
    + "".join(
        f"      - {{ .offset: {o}, .size: 8, .value_kind: global_buffer, .address_space: global }}\n"
        for o in range(0, 72, 8)
    )
    + "      - { .offset: 72, .size: 4, .value_kind: by_value }\n"
    + "      - { .offset: 76, .size: 4, .value_kind: by_value }\n"
    + "      - { .offset: 80, .size: 8, .value_kind: global_buffer, .address_space: global }\n"
    + "      - { .offset: 88, .size: 8, .value_kind: by_value }\n"
    + ("      - { .offset: 96, .size: 8, .value_kind: global_buffer, .address_space: global }\n" if CNT else "")
    + ("      - { .offset: 104, .size: 8, .value_kind: global_buffer, .address_space: global }\n"
       "      - { .offset: 112, .size: 4, .value_kind: by_value }\n" if BF else "")
    + ("      - { .offset: 120, .size: 8, .value_kind: global_buffer, .address_space: global }\n" if QG else "")
    + "...\n\t.end_amdgpu_metadata\n"
)
with open(P["OUT"], "w") as f:
    f.write("\n".join(out) + "\n")
print(
    f"{P['OUT']}: BK={BK} NS={NS} LA={LA} KINT={KINT} steps/wave/item={NSTEP} slot={SLOT} B, LDS={LDS} B, "
    f"{sum(1 for l in out if 'v_wmma' in l)} wmma/item"
)
