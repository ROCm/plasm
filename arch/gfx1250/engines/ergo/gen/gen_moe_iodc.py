#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""gen_moe_iodc.py: tep4/kernels/ergo_moe_dn_m16_n128_k512_iodc.{asm,inc}, the production Gluon m16 df down
(ergo_moe_dn_m16_n128_k512_df.asm, gen_moe_df.py) edited to read the --moe-asm down weights (tep4/asm/aid_pack.py cs_pack:
the buffer the _sx / _sxp downs read, W region + WS region at +1 GiB, IOD phase swap), AID-local. serve --moe-yf: the
down of the M <= 64 steps, beside ergo_asm_moe_up_sxf (16-row gather up writing this poll's flag words). The Gluon
image is edited, not regenerated.

Bytes: a 2048-B W unit (e, n32 row R, kc) of cs_pack = the Gluon super-rows 2R, 2R+1 at K chunk kc (1024 B each), and a
128-B WS unit (e, R, kc) = Gluon's WS bytes for (e, R, kc), so only addressing changes:
  entry   pid remap: AID a takes the column blocks cb with (cb >> 1) & 1 == a (cs homing), rank -> tile = rank >> 5,
          j = rank & 31, cb = ((j >> 1) << 2) | (a << 1) | (j & 1) (rank = (wgid >> 3) * 4 + (vxcc & 3))
  W       wave w (n32 row R = 4 cb + w), step s (K 512 = kc 4s .. 4s+3) reads 8 KiB contiguous at
            W_e + (nbp*4 + (s >> 1)) << 17 + half(s >> 1) << 14 + w << 15 + (s & 1) << 13,
            nbp = ((cb >> 2) << 1) | (cb & 1), half(b) = half0 ^ (b & 1), half0 = ((cb >> 1) & 1) ^ par(e << 24 + nbp << 19)
            ^ phase[e >> 1]   (par(o) = parity(o & 0x4920000))
          descriptor: the 2 TDM rows 4 KiB apart (row stride 0x8000 -> 0x1000); super-row r, chunk kc then sits at
            (r >> 1) * 8 KiB + kc * 2 KiB + (r & 1) * 1 KiB of the wave's stage (Gluon: r * 4 KiB + kc * 1 KiB): the wave term of
          the A-operand lane base and the 32 W ds_load_b128 immediates change
          K pointer: step 0 -> 1 +8 KiB, then per next step n: n odd +8 KiB, n = 2 mod 4: B1 = 0x22000 - half0 * 0x8000,
          n = 0 mod 4: B2 = 0x3C000 - B1
  WS      box unchanged; base WS_e + ((nbp >> 2) << 17) + hs << 14 + (nbp & 3) << 15,
          hs = ((cb >> 1) & 1) ^ par(e << 20 + (nbp >> 2) << 17) ^ phase[32 + (e >> 5)] (kernarg ws = buffer + 1 GiB)
  kernarg +88 wphase (u64 mask of the buffer's 32 MiB chunks, ErgoLayer.exp_dn_s), KARG 96
  poll    bounded (the production df poll spins forever): 2^18 polls, then every lane stores 0xdead0000 | tile to the error
          word at GLOBAL_SCRATCH + max_tiles * 512 and the wave goes on (max_tiles kept in v164; v100/v101 are poll temps)
The address math is replayed against aid_pack.cs_offsets below (every expert, column block, wave, step, 3 phase masks).
Instruction counts: 3 TDM ops a step as the source (tensorcnt wait 10), LDS unchanged."""
import os
import re
import subprocess
import sys

ERGO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KDIR = os.path.join(ERGO, "tep4", "kernels")
ISA = os.path.abspath(os.path.join(ERGO, "../../../../toolchain/isa"))
sys.path.insert(0, os.path.join(ERGO, "tep4", "asm"))
SRCN = "ergo_moe_dn_m16_n128_k512_df"
NAME = "ergo_moe_dn_m16_n128_k512_iodc"
POLLS = 1 << 18


def code(x):
    return x.split(";")[0].rstrip()


def one(L, pred, what):
    h = [i for i, x in enumerate(L) if pred(code(x).strip())]
    assert len(h) == 1, (what, h)
    return h[0]


def scc_dead_after(L, i):
    for x in L[i:]:
        c = code(x).strip()
        if not c or c.endswith(":"):
            return False
        op = c.split()[0]
        if re.search(r"CSELECT|CBRANCH_SCC|ADD_CO_CI|SUB_CO_CI|CMOV", op):
            return False
        if re.search(r"S_CMP|S_(ADD|SUB)_CO_[IU]32|S_AND_B|S_OR_B|S_XOR_B|S_LSHL_B|S_LSHR_B|S_ASHR|S_BFE|S_BCNT|S_MAX|S_MIN|R4_S_ADD_CO", op):
            return True
    return False


L = open(f"{KDIR}/{SRCN}.asm").read().splitlines()
L = [x for x in L if not x.startswith("; Copyright") and not x.startswith("; SPDX")]

# ---- entry: pid from the AID, cs homing
i = one(L, lambda c: c == "G1250_S_LSHR_B32 104, S_TTMP(9), R_IMM(6)", "entry lshr")
assert code(L[i - 1]).strip() == "G1250_S_WAIT_KMCNT 0"
assert code(L[i + 1]).strip() == "G1250_S_AND_B32 105, S_TTMP(9), R_IMM(63)"
assert code(L[i + 2]).strip() == "G1250_S_MUL_I32 100, 105, 101"
assert code(L[i + 3]).strip() == "R4_S_ADD_CO_U32 100, 100, 104"
assert code(L[i + 4]).strip() == "G1250_S_LOAD_B32 105, 102, 0, S_NULL"
L[i - 1:i + 5] = [
    "    G1250_ENC_SOP1 0x4c, 104, R_IMM(7), 0                 ; iodc: s_sendmsg_rtn_b32 s104, MSG_RTN_GET_SE_AID_ID",
    "    G1250_S_WAIT_KMCNT 0",
    "    G1250_S_BFE_U32 105, 104, S_LIT32, 0x30010             ; iodc: vxcc = bits[18:16]",
    "    G1250_S_AND_B32 104, 105, R_IMM(3)",
    "    G1250_S_LSHR_B32 105, 105, R_IMM(2)                    ; iodc: AID",
    "    G1250_S_LSHR_B32 100, S_TTMP(9), R_IMM(3)",
    "    G1250_S_LSHL_B32 100, 100, R_IMM(2)",
    "    R4_S_ADD_CO_U32 100, 100, 104                          ; iodc: rank among the AID's WGs",
    "    G1250_S_LSHR_B32 104, 100, R_IMM(5)                    ; iodc: tile",
    "    G1250_S_AND_B32 100, 100, R_IMM(31)                    ; iodc: j",
    "    G1250_S_AND_B32 99, 100, R_IMM(1)",
    "    G1250_S_LSHR_B32 100, 100, R_IMM(1)",
    "    G1250_S_LSHL_B32 100, 100, R_IMM(2)",
    "    G1250_S_OR_B32 100, 100, 99",
    "    G1250_S_LSHL_B32 99, 105, R_IMM(1)",
    "    G1250_S_OR_B32 100, 100, 99                            ; iodc: cb = ((j>>1)<<2) | (AID<<1) | (j&1)",
    "    G1250_S_MUL_I32 100, 100, 101",
    "    R4_S_ADD_CO_U32 100, 100, 104                          ; iodc: pid = cb * max_tiles + tile",
    "    G1250_S_LOAD_B32 105, 102, 0, S_NULL",
    "    G1250_S_WAIT_XCNT 0x0",
    "    G1250_S_LOAD_B64 102, 0, 88, S_NULL                    ; iodc: wphase pointer",
]
# the image's uses of ttmp9 are the pid (gen_moe_df perm: s100)
j = next(k for k, x in enumerate(L) if code(x).strip() == "G1250_S_WAIT_KMCNT 0x0")
L.insert(j + 1, "    G1250_S_LOAD_B64 102, 102, 0, S_NULL                   ; iodc: wphase mask (waited for with TileE)")

# ---- W / WS bases before the s_cmp_gt_i32 s6, -1 that precedes s[6:7] = s[46:47] + s[48:49]
k = one(L, lambda c: c == "G1250_S_CMP_GT_I32 6, R_NEG(1)", "anchor")
assert code(L[k + 1]).strip() == "G1250_S_ADD_NC_U64 6, 46, 48"
B = [  # WS (mask intact): s101 = WS offset from WS_e
    "    G1250_S_LSHR_B32 100, 30, R_IMM(29)                    ; iodc: e >> 5 (s30 = e << 24)",
    "    G1250_S_ADD_CO_I32 100, 100, R_IMM(32)                 ; iodc: WS chunk = 32 + (e >> 5)",
    "    G1250_S_LSHR_B64 100, 102, 100",
    "    G1250_S_LSHR_B32 101, 33, R_IMM(1)",
    "    G1250_S_XOR_B32 100, 100, 101",
    "    G1250_S_AND_B32 100, 100, R_IMM(1)                     ; iodc: phase_ws ^ h",
    "    G1250_S_LSHR_B32 101, 33, R_IMM(3)",
    "    G1250_S_LSHL_B32 101, 101, R_IMM(17)                   ; iodc: (nbp >> 2) << 17",
    "    G1250_S_LSHR_B32 99, 30, R_IMM(4)                      ; iodc: e << 20",
    "    R4_S_ADD_CO_U32 99, 99, 101",
    "    G1250_S_AND_B32 99, 99, S_LIT32, 0x4920000",
    "    G1250_S_BCNT1_I32_B32 99, 99",
    "    G1250_S_XOR_B32 99, 99, 100",
    "    G1250_S_AND_B32 99, 99, R_IMM(1)",
    "    G1250_S_LSHL_B32 99, 99, R_IMM(14)",
    "    R4_S_ADD_CO_U32 101, 101, 99",
    "    G1250_S_LSHR_B32 99, 33, R_IMM(2)",
    "    G1250_S_AND_B32 99, 99, R_IMM(1)",
    "    G1250_S_LSHL_B32 99, 99, R_IMM(1)",
    "    G1250_S_AND_B32 100, 33, R_IMM(1)",
    "    G1250_S_OR_B32 99, 99, 100                             ; iodc: nbp & 3",
    "    G1250_S_LSHL_B32 99, 99, R_IMM(15)",
    "    R4_S_ADD_CO_U32 101, 101, 99                           ; iodc: s101 = WS offset (kept to s38)",
    # W: s[48:49] = offset from W_e (minus the image's w << 16 in s2), s99 = B1
    "    G1250_S_LSHR_B32 99, 30, R_IMM(25)                     ; iodc: W chunk = e >> 1",
    "    G1250_S_LSHR_B64 102, 102, 99",
    "    G1250_S_LSHR_B32 100, 33, R_IMM(1)",
    "    G1250_S_XOR_B32 102, 102, 100",
    "    G1250_S_AND_B32 102, 102, R_IMM(1)                     ; iodc: phase ^ h",
    "    G1250_S_LSHR_B32 103, 33, R_IMM(2)",
    "    G1250_S_LSHL_B32 103, 103, R_IMM(1)",
    "    G1250_S_AND_B32 100, 33, R_IMM(1)",
    "    G1250_S_OR_B32 103, 103, 100                           ; iodc: nbp",
    "    G1250_S_LSHL_B32 103, 103, R_IMM(19)                   ; iodc: nbp * 512 KiB",
    "    R4_S_ADD_CO_U32 99, 30, 103",
    "    G1250_S_AND_B32 99, 99, S_LIT32, 0x4920000",
    "    G1250_S_BCNT1_I32_B32 99, 99",
    "    G1250_S_XOR_B32 99, 99, 102",
    "    G1250_S_AND_B32 99, 99, R_IMM(1)                       ; iodc: half0",
    "    G1250_S_LSHL_B32 100, 99, R_IMM(14)",
    "    R4_S_ADD_CO_U32 103, 103, 100",
    "    G1250_S_AND_B32 100, 54, R_IMM(3)",
    "    G1250_S_LSHL_B32 100, 100, R_IMM(15)",
    "    G1250_S_SUB_CO_I32 48, 103, 100                        ; iodc: + w * 32 KiB - w * 64 KiB (s2)",
    "    G1250_S_ASHR_I32 49, 48, R_IMM(31)",
    "    G1250_S_LSHL_B32 99, 99, R_IMM(15)",
    "    G1250_S_SUB_CO_I32 99, S_LIT32, 99, 0x22000            ; iodc: B1 = 0x22000 - half0 * 0x8000",
    "    G1250_S_MOV_B32 103, R_IMM(0)                          ; iodc: s[102:103] = loop add pair",
]
L[k:k] = B
# the image's s[48:49] = (cb * 8) << 15 (super-row base) must go: it is computed before the anchor
m = one(L, lambda c: c == "G1250_S_LSHL_B64 48, 6, R_IMM(15)", "s48")
assert m < k  # kept (SCC writer); s[48:49] is overwritten at the anchor
# W row stride 32 KiB -> 4 KiB
m = one(L, lambda c: c == "G1250_S_MOV_B32 9, S_LIT32, 0x8000", "W stride")
L[m] = "    G1250_S_MOV_B32 9, S_LIT32, 0x1000                     ; iodc: W TDM rows 4 KiB apart (8 KiB contiguous)"
# WS base
m = one(L, lambda c: c == "G1250_S_LSHL_B64 38, 22, R_IMM(12)", "WS base")
assert scc_dead_after(L, m + 1)
L[m:m + 1] = ["    G1250_S_MOV_B32 38, 101                                ; iodc: WS offset",
              "    G1250_S_MOV_B32 39, R_IMM(0)"]
# B2 after the poll
m = one(L, lambda c: c == ".df_go:", "df_go")
L.insert(m + 1, "    G1250_S_SUB_CO_I32 104, S_LIT32, 99, 0x3c000           ; iodc: B2 = 0x3C000 - B1")
assert scc_dead_after(L, m + 2)
# A-operand lane base wave term
m = one(L, lambda c: c == "G1250_S_AND_B32 23, 23, S_LIT32, 0x3000", "wave term")
assert code(L[m - 3]).strip() == "G1250_S_LSHL_B32 23, 54, R_IMM(12)"
L[m:m + 1] = ["    G1250_S_LSHR_B32 23, 54, R_IMM(1)",
              "    G1250_S_AND_B32 23, 23, R_IMM(1)",
              "    G1250_S_LSHL_B32 23, 23, R_IMM(13)",
              "    G1250_S_AND_B32 105, 54, R_IMM(1)",
              "    G1250_S_LSHL_B32 105, 105, R_IMM(10)",
              "    G1250_S_OR_B32 23, 23, 105                             ; iodc: ((w>>1)<<13) | ((w&1)<<10)"]
assert scc_dead_after(L, m + 6)
# K pointer: first advance 8 KiB, loop advance by the step pattern
m = one(L, lambda c: c == "G1250_S_ADD_NC_U64 40, 46, S_LIT32, 0x1000", "k0")
L[m] = "    G1250_S_ADD_NC_U64 40, 46, S_LIT32, 0x2000             ; iodc: step 1 = +8 KiB"
m = one(L, lambda c: c == "G1250_S_ADD_NC_U64 40, 40, S_LIT32, 0x1000", "kadv")
assert scc_dead_after(L, m + 1)
L[m:m + 1] = ["    G1250_S_AND_B32 105, 55, R_IMM(3)                      ; iodc: s55 = step just issued",
              "    G1250_S_CMP_EQ_U32 105, R_IMM(1)",
              "    G1250_S_CSELECT_B32 102, 99, S_LIT32, 0x2000",
              "    G1250_S_CMP_EQ_U32 105, R_IMM(3)",
              "    G1250_S_CSELECT_B32 102, 104, 102",
              "    G1250_S_ADD_NC_U64 40, 40, 102"]
assert scc_dead_after(L, m + 6)
# W ds_load immediates (loop: base v1, tail: base v88)
nrm = 0
for k2, x in enumerate(L):
    mm = re.match(r"(\s*G1250_DS_LOAD_B128 (\d+), (1|88))(?:, (\d+))?(\s*;.*)?$", x)
    if not mm:
        continue
    o = int(mm.group(4) or 0)
    st = o & 32768
    r = o - st
    h, rem = divmod(r, 16384)
    kc, rj = divmod(rem, 1024)
    jj, z = divmod(rj, 512)
    assert h in (0, 1) and z == 0 and kc < 4, (x, o)
    n = st + h * 16384 + kc * 2048 + jj * 512
    L[k2] = f"{mm.group(1)}, {n}" + f"    ; iodc: {o} -> {n}"
    nrm += 1
assert nrm == 32, nrm
# bounded poll (error word at GLOBAL_SCRATCH + max_tiles * 512)
m = one(L, lambda c: c == "G1250_S_LSHR_B32 100, 30, R_IMM(29)", "block B")
L.insert(m, "    G1250_V_MOV_B32_E32 164, 101                           ; iodc: v164 = max_tiles (poll error word)")
m = one(L, lambda c: c == "G1250_S_CBRANCH_SCC0 .df_go", "poll skip")
L.insert(m + 1, f"    G1250_S_MOV_B32 105, S_LIT32, {POLLS:#x}                ; iodc: poll bound")
m = one(L, lambda c: c == "R4_S_CBRANCH_VCCNZ .df_poll", "poll loop")
assert code(L[m - 1]).strip() == "G1250_S_WAIT_ALU 0x0f9f" and code(L[m - 2]).strip() == "G1250_V_CMP_NE_U32_E32 R_IMM(0), 100"
assert code(L[m + 1]).strip() == "G1250_S_MOV_B32 S_VCC_LO, 101"
L[m:m + 1] = [
    "    G1250_S_CBRANCH_VCCZ .df_done                           ; iodc: all 128 words hold the epoch",
    "    G1250_S_ADD_CO_I32 105, 105, R_NEG(1)",
    "    G1250_S_CMP_LG_U32 105, R_IMM(0)",
    "    G1250_S_CBRANCH_SCC1 .df_poll",
    "    G1250_S_LSHR_B32 105, 104, R_IMM(9)                     ; iodc: timeout: tile",
    "    G1250_S_OR_B32 105, 105, S_LIT32, 0xdead0000",
    "    G1250_V_MOV_B32_E32 101, 105",
    "    G1250_V_LSHLREV_B32_E32 100, R_IMM(9), 164",
    "    G1250_S_WAIT_ALU 0x0f9f",
    "    G1250_GLOBAL_STORE_B32 100, 101, 96, 0, M_SCOPE_DEV     ; iodc: error word",
    ".df_done:",
]
# v164: the image's highest VGPR is v163 (VGPRS 164, 176 allocated); v100/v101 are loaded later by the image
assert not any(re.search(r"\b164\b", code(x)) for x in L if "iodc:" not in x and "LSHLREV_B32_E32 100, R_IMM(9), 164" not in x)
d = one(L, lambda c: "G1250_KERNEL_DESC_FULL" in c, "desc")
f = [x.strip() for x in code(L[d]).split("G1250_KERNEL_DESC_FULL")[1].split(",")]
assert f[2] == "88" and (int(f[3], 16) & 63) == 10, f   # kernarg 88 -> 96; VGPR granules: 11 x 16 = 176
f[2] = "96"
L[d] = "    G1250_KERNEL_DESC_FULL " + ", ".join(f)


def model():
    """Replay of the edited SALU address math against aid_pack.cs_offsets, and the pid remap's coverage."""
    import numpy as np
    from aid_pack import cs_offsets
    E_, N_, K_, WSR = 64, 8192, 4096, 1 << 30
    w_off, ws_off, size = cs_offsets(E_, N_, K_)
    rng = np.random.default_rng(0)
    for mask in (0, int(rng.integers(0, 1 << 62)), (1 << 34) - 1):
        ph = lambda off: (mask >> (off >> 25)) & 1
        for e in range(E_):
            s30 = e << 24
            for cb in range(64):
                hs = (bin(((s30 >> 4) + ((cb >> 3) << 17)) & 0x4920000).count("1") ^ ((mask >> (32 + (s30 >> 29))) & 1) ^ ((cb >> 1) & 1)) & 1
                ws_b = ((cb >> 3) << 17) + (hs << 14) + (((((cb >> 2) & 1) << 1) | (cb & 1)) << 15)
                nbp = ((cb >> 2) << 1) | (cb & 1)
                half0 = (bin((s30 + (nbp << 19)) & 0x4920000).count("1") ^ ((mask >> (s30 >> 25)) & 1) ^ ((cb >> 1) & 1)) & 1
                b1 = 0x22000 - (half0 << 15)
                for w in range(4):
                    R, k40 = 4 * cb + w, 0
                    for s in range(8):
                        addr = e * (1 << 24) + k40 + (nbp << 19) + (half0 << 14) - (w << 15) + (w << 16)
                        for kk in range(4):
                            o = int(w_off[e, R, 4 * s + kk]); o ^= ph(o) << 14
                            assert addr + kk * 2048 == o, (e, cb, w, s, kk)
                        o = int(ws_off[e, R, 4 * s]); o ^= ph(o) << 14
                        assert WSR + e * (1 << 20) + ws_b + (w << 12) + s * 512 == o and o + 512 <= size
                        k40 += 0x2000 if s % 2 == 0 else (b1 if s % 4 == 1 else 0x3C000 - b1)
    for mt in (1, 9, 40, 157, 1086):
        seen = set()
        for g in range(mt * 64):
            rank, aid = ((g >> 3) << 2) + (g & 3), (g % 8) >> 2
            j = rank & 31
            seen.add((rank >> 5, ((j >> 1) << 2) | (aid << 1) | (j & 1)))
        assert len(seen) == mt * 64 and all(t < mt for t, _ in seen)


model()
head = ["; Copyright (C) 2026 Advanced Micro Devices, Inc.", "; SPDX-License-Identifier: MIT",
        f"; {NAME}.asm - {SRCN}.asm reading the --moe-asm down weights (cs_pack layout, AID-local), bounded poll.",
        "; Written by gen/gen_moe_iodc.py, which describes the edits."]
open(f"{KDIR}/{NAME}.asm", "w").write("\n".join(head + L) + "\n")
inc = [x for x in open(f"{KDIR}/{SRCN}.inc").read().splitlines() if x.startswith("%define")]
inc = [x.replace(SRCN.upper(), NAME.upper()).replace("KARG_SIZE 88", "KARG_SIZE 96").replace("VGPRS 164", "VGPRS 165") for x in inc]
inc.append(f"%define {NAME.upper()}_KA_WPHASE 88    ; 8 B global_buffer *u8")
open(f"{KDIR}/{NAME}.inc", "w").write("\n".join(head[:2] + [f"; {NAME}.inc - launch metadata, as {SRCN}.inc (gen/gen_moe_iodc.py)"] + inc) + "\n")
subprocess.run(["nasm", "-f", "bin", "-Wall", "-Werror", f"-I{ISA}/", f"{KDIR}/{NAME}.asm", "-o", os.devnull], check=True)
print(NAME)
