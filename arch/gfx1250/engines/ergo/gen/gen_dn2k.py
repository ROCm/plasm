#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""gen_dn2k.py: k_cb_dn2k_mNN_ergo, the BF16 GEMM of o_proj and shared down for steps of up to NN = 16, 32, 48, 64 rows:
Y[M, 8192] = X[M, 2048] W[8192, 2048]^T, output to Y or into the all-reduce inboxes of the four GPUs.

  gen_dn2k.py --all SERVE_DIR                                         the engine's four images and ergo_dn2k.inc
  gen_dn2k.py --tiles T --waves 8|16 --out k.asm [--bin k.bin]        one image, T = NN / 16

One workgroup a CU (256): 32 output columns, all 2048 columns of K, so that nothing is reduced across workgroups. Wave w of NW takes the
K range [w, w + 1) * 2048 / NW. An LDS CELL holds 16 rows of X or of W over that range; a wave owns CELLS of them and streams T cells of X
and 2 of W through them (X first: it is in L2, W comes from HBM). The partial sums meet in LDS behind one barrier, wave u then adds and
stores rows 8 u .. 8 u + 7.
Kernarg: the 96 bytes of cb_disp_dense. Y = 0: the output goes to Inbox0..3, rows of 16 KiB (k_cb_dense_push.inc); Y = 1: quarter r of the
columns to Inbox r only, rows of 4 KiB (k_cb_dense_opush.inc), both as x + 0.0 (0x8000 = "not arrived"); any other Y: to Y, which
must be an address of at least 4 GiB, because the kernel looks at its high half only (the engine allocates VRAM from 1 TiB)."""
import argparse
import os
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../serve/kernels/gen"))
from mono.asm import Asm, S, V                                  # noqa: E402
from mono.build import fix_hazards                              # noqa: E402

N, K, NWG = 8192, 2048, 256
KARG = S(0, 2)
YP, XP, WP, INB, MR = S(8, 2), S(10, 2), S(12, 2), S(16, 8), S(24)
W, C, T0, T1, KOFF, CELL0 = S(25), S(26), S(27), S(28), S(29), S(30)
XA, WA, P = S(32, 2), S(34, 2), S(36, 2)
D0, D1X, D1W = S(40, 4), S(44, 8), S(52, 8)
D1L = S(60, 8)                                                  # last X cell: M - 16 (T - 1) rows
VL, VA, VS0 = V(0), V(1), V(2, 2)
VB = 4                                                          # first free VGPR


class Gen:
    def __init__(self, tiles, waves, cells=None, prof=False):
        self.T, self.NW, self.prof, self.ns = tiles, waves, prof, 0
        self.kb = K * 2 // waves                                # bytes of a row of a cell
        self.nb = self.kb // 64                                 # K blocks of 32
        self.row = self.kb + self.kb // 256 * 16                # 16 B of padding after every 256
        self.cell = 16 * self.row
        want = tiles + 2
        self.cells = cells or max(2, min(want, 327680 // (waves * self.cell)) if tiles > 1 else 2)
        self.cells = min(self.cells, want)
        self.lds = waves * self.cells * self.cell
        assert self.lds <= 327680
        assert self.cells * self.cell >= tiles * 2048, "partial sums do not fit the cells"

    def stamp(self, a):
        """--prof: REALTIME (100 MHz) into the next pair; order: entry, arguments, every cell landed, sums stored, barrier passed, end"""
        if self.prof:
            a.i(f"s_sendmsg_rtn_b64 {S(72 + 2 * self.ns, 2)}, sendmsg(MSG_RTN_GET_REALTIME)")
            self.ns += 1

    def stamps_out(self, a):
        """16 dwords a wave at Part + 1024 * workgroup + 64 * wave"""
        if self.prof:
            a.exec_(1)
            a.s_load(P, KARG, 0x38)
            a.i("s_wait_storecnt 0")
            self.stamp(a)
            a.wait0("km")
            a.i(f"s_lshl_b32 {T0}, ttmp9, 10")
            a.i(f"s_lshl_b32 {T1}, {W}, 6")
            a.sadd(T0, T0, T1)
            a.i(f"v_mov_b32_e32 {VS0[0]}, {T0}")
            for i in range(self.ns):
                a.i(f"v_mov_b32_e32 {VS0[1]}, {S(72 + 2 * i)}")
                a.store(VS0[0], VS0[1], P, 4 * i, "DEV")

    def addr(self, a, d, base, off):
        a.i(f"s_add_co_u32 {d[0]}, {base[0]}, {off}")
        a.i(f"s_add_co_ci_u32 {d[1]}, {base[1]}, 0")

    def tdm(self, a, what, c):
        """load cell `what` = ('x', t) | ('w', g) into LDS cell c of this wave"""
        kind, i = what
        base = XA if kind == "x" else WA
        self.addr(a, P, base, 16 * 4096 * i)
        a.sadd(D0[1], CELL0, c * self.cell)
        a.smov(D0[2], P[0])
        a.i(f"s_or_b32 {D0[3]}, {P[1]}, 0x80000000")
        d1 = D1W if kind == "w" else D1L if i == self.T - 1 else D1X
        a.i(f"tensor_load_to_lds {D0}, {d1}")

    def shape(self, a, d1, rows):
        for i, x in enumerate((0x07500000, self.kb << 16, None, self.kb << 16, None, 4096, 0, 0)):
            if x is None:
                x = rows << 16 if i == 2 else rows
                if isinstance(rows, S):
                    if i == 2:
                        a.i(f"s_lshl_b32 {d1[i]}, {rows}, 16")
                    else:
                        a.smov(d1[i], rows)
                    continue
            a.smov(d1[i], x)

    def ds_cell(self, a, dst, c, tag):
        """LDS cell c -> dst (8 VGPRs a K block), WMMA operand layout"""
        for j in range(2 * self.nb):
            a.ds_load(dst.sub(4 * j, 4), VA, c * self.cell + 32 * j + 16 * (j // 8), tag)

    def emit(self):
        T, NW, nb = self.T, self.NW, self.nb
        a = self.a = Asm()
        x = [V(VB + 8 * nb * t, 8 * nb) for t in range(T)]
        r = VB + 8 * nb * T
        acc = [V(r + 16 * t, 16) for t in range(T)]
        r += 16 * T
        two = r + 16 * nb <= 256
        w = [V(r + (8 * nb * g if two else 0), 8 * nb) for g in range(2)]
        self.vmax = max(r + 8 * nb * (2 if two else 1), VB + 8 * NW + 12)

        a.t("    G1250_S_SETREG_IMM32_B32 HWREG(26, 0, 2), 0x2")
        a.t("    G1250_S_SETREG_IMM32_B32 HWREG(26, 2, 1), 0x1")
        self.stamp(a)
        a.s_load(S(8, 4), KARG, 0x00)                           # Y, X
        a.s_load(WP, KARG, 0x10)
        a.s_load(INB, KARG, 0x18)
        a.s_load(MR, KARG, 0x48)
        a.i(f"s_bfe_u32 {W}, ttmp8, 0x50019")
        a.i(f"s_mov_b32 {C}, ttmp9")
        a.i(f"v_and_b32_e32 {VL}, 31, v0")
        a.smul(KOFF, W, self.kb)
        a.smul(CELL0, W, self.cells * self.cell)
        a.c("lane l: row l & 15 of a cell, second half of a K block for l >= 16")
        a.i(f"v_and_b32_e32 {VA}, 15, {VL}")
        a.i(f"v_and_b32_e32 {VS0[0]}, 16, {VL}")
        a.i(f"v_mul_u32_u24_e32 {VA}, 0x{self.row:x}, {VA}")
        a.i(f"v_add3_u32 {VA}, {VA}, {VS0[0]}, {CELL0}")
        self.shape(a, D1X, 16)
        self.shape(a, D1W, 16)
        a.smov(D0[0], 1)
        a.smul(T1, C, 32 * 4096)
        a.sadd(T1, T1, KOFF)
        a.wait0("km")
        self.stamp(a)
        a.i(f"s_sub_co_u32 {T0}, {MR}, {16 * (T - 1)}")
        a.i(f"s_max_i32 {T0}, {T0}, 1")                         # (a smaller M is slower, not wrong)
        self.shape(a, D1L, T0)
        self.addr(a, XA, XP, KOFF)
        self.addr(a, WA, WP, T1)

        # static schedule: loads in the order x0 .. , w0, w1; a cell is free when its rows are in registers
        order = [("x", t) for t in range(T)] + [("w", 1)]
        order.insert(min(self.cells - 1, T), ("w", 0))          # W is on its way from the start
        free, where, issued, landed = list(range(self.cells)), {}, [], 0
        todo = list(order)

        def issue():
            while todo and free:
                q = todo.pop(0)
                where[q] = free.pop(0)
                self.tdm(a, q, where[q])
                issued.append(q)
        issue()
        done_w = 0
        for n in range(len(order)):
            q = issued[n]
            a.c(f"{q[0]}{q[1]}")
            a.i(f"s_wait_tensorcnt {len(issued) - n - 1}")
            self.stamp(a)
            if q[0] == "x":
                self.ds_cell(a, x[q[1]], where[q], q)
            else:
                assert two or done_w == q[1], "W registers overwritten before use"
                self.ds_cell(a, w[q[1]], where[q], q)
            if todo:
                a.wait0("ds")
                free.append(where[q])
                issue()
            # products as soon as their operands are here
            have = set(issued[:n + 1])
            ready = [g for g in range(done_w, 2) if ("w", g) in have and all(("x", t) in have for t in range(T))]
            for g in ready:
                for t in range(T):
                    a.dneed(("x", t))
                for b in range(nb):
                    a.dneed(("w", g))
                    for t in range(T):
                        a.wmma(acc[t].sub(8 * g, 8), w[g].sub(8 * b, 8), x[t].sub(8 * b, 8), first=b == 0)
                done_w = g + 1
        assert done_w == 2

        a.c("partial sums -> own cells: tile t: 16 rows x 32 columns F32, row stride 128 B")
        a.wait0("ds")
        a.i(f"v_and_b32_e32 {VA}, 15, {VL}")
        a.i(f"v_lshlrev_b32_e32 {VA}, 7, {VA}")
        a.i(f"v_lshlrev_b32_e32 {VS0[0]}, 1, {VS0[0]}")
        a.i(f"v_add3_u32 {VA}, {VA}, {VS0[0]}, {CELL0}")
        for t in range(T):
            for i, o in enumerate((0, 16, 64, 80)):
                a.ds_store(VA, acc[t].sub(4 * i, 4), 2048 * t + o)
        a.c("the pointers of the stores, while the others arrive")
        a.wait0("ds")
        self.stamp(a)
        a.i("s_barrier_signal -1")
        a.c("wave u: rows 8 u .. 8 u + 7, lane l: row l >> 2, columns 8 (l & 3) ..")
        end = ".dn_end"
        a.i(f"s_lshl_b32 {T0}, {W}, 3")
        a.i(f"s_sub_co_i32 {T1}, {MR}, {T0}")
        a.i(f"s_max_i32 {T1}, {T1}, 0")
        a.i(f"s_min_i32 {T1}, {T1}, 8")
        a.i(f"s_lshl_b32 {T1}, {T1}, 2")                        # lanes in use
        a.i(f"s_lshl_b32 {CELL0}, {W}, 10")
        a.i(f"v_lshlrev_b32_e32 {VA}, 5, {VL}")
        a.i(f"v_add_nc_u32_e32 {VA}, {CELL0}, {VA}")
        a.i(f"v_lshrrev_b32_e32 {VS0[0]}, 2, {VL}")
        a.i(f"v_add_nc_u32_e32 {VS0[0]}, {T0}, {VS0[0]}")
        a.i(f"v_lshlrev_b32_e32 {VS0[0]}, 14, {VS0[0]}")        # row * 16 KiB
        a.i(f"v_and_b32_e32 {VS0[1]}, 3, {VL}")
        a.i(f"v_lshl_add_u32 {VS0[0]}, {VS0[1]}, 4, {VS0[0]}")
        a.i(f"s_lshl_b32 {C}, {C}, 6")
        a.i(f"v_add_nc_u32_e32 {VS0[0]}, {C}, {VS0[0]}")        # + column * 2
        a.i("s_barrier_wait -1")
        self.stamp(a)
        a.i(f"s_cmp_eq_u32 {T1}, 0")
        a.br("scc1", end)
        s = [V(VB + 8 * p, 8) for p in range(NW)]
        ad = V(VB + 8 * NW + 4, 8)
        own = self.cells * self.cell
        per = 65535 // own                                      # partials within reach of one address register
        for p in range(NW):
            if p and p % per == 0:
                a.i(f"v_add_nc_u32_e32 {ad[p // per]}, 0x{p * own:x}, {VA}")
        for p in range(NW):
            for i in range(2):
                a.ds_load(s[p].sub(4 * i, 4), ad[p // per] if p >= per else VA, p % per * own + 16 * i, ("p", p))
        step = 1
        while step < NW:                                        # fixed order: ((0 + 1) + (2 + 3)) + ..
            for p in range(0, NW, 2 * step):
                a.dneed(("p", p + 2 * step - 1))
                for i in range(0, 8, 2):
                    a.i(f"v_pk_add_f32 {s[p].sub(i, 2)}, {s[p].sub(i, 2)}, {s[p + step].sub(i, 2)}")
            step *= 2
        o = V(VB + 8 * NW, 4)
        for i in range(4):
            a.i(f"v_cvt_pk_bf16_f32 {o[i]}, {s[0][2 * i]}, {s[0][2 * i + 1]}")
        a.i(f"s_lshl_b32 {T1}, -1, {T1}")
        push = a.newlabel("push")
        a.c("EXEC: the lanes of rows < M")
        self.exec_rows(a)
        a.i(f"s_cmp_eq_u32 {YP[1]}, 0")
        a.br("scc1", push)
        a.store(VS0[0], o, YP, 0, "DEV")
        a.br("", end)
        a.label(push)
        for i in range(4):
            a.i(f"v_pk_add_bf16 {o[i]}, {o[i]}, 0")             # -0.0 -> +0.0
        every = a.newlabel("all")
        a.i(f"s_cmp_eq_u32 {YP[0]}, 0")
        a.br("scc1", every)
        a.i(f"v_lshrrev_b32_e32 {VS0[1]}, 2, {VS0[0]}")         # row * 4 KiB + column byte in the quarter
        a.i(f"v_bfi_b32 {VS0[0]}, 0xfff, {VS0[0]}, {VS0[1]}")
        a.i(f"s_lshr_b32 {T0}, {C}, 12")                        # C = column byte: quarter
        a.i(f"s_lshl_b32 m0, {T0}, 1")
        a.i(f"s_movrels_b64 {P}, {INB.sub(0, 2)}")
        a.store(VS0[0], o, P, 0, "SYS")
        a.br("", end)
        a.label(every)
        for g in range(4):
            a.store(VS0[0], o, INB.sub(2 * g, 2), 0, "SYS")
        a.label(end)
        self.stamps_out(a)
        a.i("s_endpgm")
        return a

    def exec_rows(self, a):
        a.i(f"s_not_b32 {T0}, {T1}")                            # T1 = -1 << lanes; lanes = 32: a shift by 0
        a.i(f"s_cmp_eq_u32 {T1}, -1")
        a.i(f"s_cselect_b32 {T0}, -1, {T0}")
        a.exec_(T0)

    def text(self, name):
        code = self.emit().encode()
        size = sum(ln.count("0x") for ln in (z.split(";")[0] for z in code) if "dd " in ln) * 4
        pref = min(255, (size * 21 // 20 + 127) // 128)
        rsrc1 = 0xC00F0000 | ((self.vmax + 15) // 16 - 1)
        head = ["; Copyright (C) 2026 Advanced Micro Devices, Inc.", "; SPDX-License-Identifier: MIT",
                f"; {name}: BF16 GEMM [M, 2048] x [8192, 2048]^T -> BF16, M <= {16 * self.T}, 256 workgroups of {self.NW} waves, LDS {self.lds}",
                f"; generated by gen/gen_dn2k.py --tiles {self.T} --waves {self.NW} --cells {self.cells}; regenerate, do not edit.", "bits 64",
                '%include "gfx1250_ext.inc"',
                f"    G1250_KERNEL_DESC_FULL {self.lds}, 0, 96, 0x{rsrc1:08X}, 0x00000384, 0x{pref << 4:x}, 0x0408, 0"]
        return "\n".join(head + code + ["dn_end_of_code:", "    times 4096 dd 0xBF800000            ; instruction prefetch reads past s_endpgm", ""])


ENGINE = ((1, 8, 2), (2, 8, 2), (3, 16, 2), (4, 16, 2))         # tiles, waves, cells (measured: serve/tests/dn2k_bench.py)


def write(g, out, binary=None):
    name = os.path.splitext(os.path.basename(out))[0]
    with open(out, "w") as f:
        f.write(g.text(name))
    b = binary or os.path.splitext(out)[0] + ".bin"
    n = fix_hazards(out, b)
    print(f"{name}: {os.path.getsize(b) - 256 - 16384} B, {g.vmax} VGPRs, {g.cells} cells, LDS {g.lds}, block {32 * g.NW}, {n} waits")


def engine(serve):
    t = ["; Copyright (C) 2026 Advanced Micro Devices, Inc.", "; SPDX-License-Identifier: MIT",
         "; ergo_dn2k.inc - generated by gen/gen_dn2k.py --all: the images k_cb_dn2k_mNN_ergo for cb_disp_dense, records as in cb_dg_geom",
         "cb_dn2k_geom:                           ; rows, workgroups a launch, 1, LDS bytes, threads a workgroup"]
    for z in ENGINE:
        g = Gen(*z)
        with tempfile.TemporaryDirectory() as d:
            write(g, f"{serve}/kernels/k_cb_dn2k_m{16 * g.T}_ergo.asm", f"{d}/k.bin")
        t.append(f"    dd 64, {NWG}, 1, {g.lds}, {32 * g.NW}, 0, 0, 0   ; k_cb_dn2k_m{16 * g.T}_ergo")
    with open(f"{serve}/ergo_dn2k.inc", "w") as f:
        f.write("\n".join(t) + "\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--tiles", type=int, choices=(1, 2, 3, 4))
    ap.add_argument("--waves", type=int, choices=(8, 16))
    ap.add_argument("--cells", type=int, help="LDS cells a wave (default: as many as fit)")
    ap.add_argument("--prof", action="store_true", help="time stamps into Part")
    ap.add_argument("--out")
    ap.add_argument("--all", metavar="SERVE_DIR")
    ap.add_argument("--bin")
    z = ap.parse_args()
    if z.all:
        return engine(z.all)
    if not (z.tiles and z.waves and z.out):
        ap.error("--all, or --tiles, --waves and --out")
    write(Gen(z.tiles, z.waves, z.cells, z.prof), z.out, z.bin)


if __name__ == "__main__":
    main()
