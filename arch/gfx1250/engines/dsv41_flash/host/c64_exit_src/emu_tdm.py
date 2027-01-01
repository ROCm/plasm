# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Instruction-level gfx1250 multi-wave CPU emulator & FP64 verifier for Kernel 37 vs gu_mid.

Decodes actual assembled .bin images via llvm-mc -mcpu=gfx1250 and executes all waves
of a workgroup with:
  - exact IEEE-754 F32 WMMA (FP8xFP4 and FP8xFP8 with UE8M0 scales)
  - exact SwiGLU, BF16 RNE, DPP max, ds_bpermute, v_cvt_pk_fp8_f32
  - strict WMMA 4-VALU source/dest hazard checking, FIFO LOADCNT/DSCNT checking,
    LDS/global bounds checking, and 64-bank LDS conflict accounting.
"""

import math
import re
import struct
import subprocess
from pathlib import Path

import numpy as np

# ---- Exact FP4 (E2M1), FP8 (E4M3FN / gfx1250 OCP E4M3), UE8M0 helpers ----
FP4_LUT = np.array(
    [0.0, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0, 6.0, -0.0, -0.5, -1.0, -1.5, -2.0, -3.0, -4.0, -6.0], dtype=np.float32
)


def build_fp8_lut():
    lut = np.zeros(256, dtype=np.float32)
    for b in range(256):
        s = -1.0 if (b & 0x80) else 1.0
        e = (b >> 3) & 0xF
        m = b & 0x7
        if e == 15 and m == 7:
            lut[b] = np.nan
        elif e == 0:
            lut[b] = s * (m / 8.0) * (2.0**-6)
        else:
            lut[b] = s * (1.0 + m / 8.0) * (2.0 ** (e - 7))
    return lut


FP8_LUT = build_fp8_lut()
FP8_FINITE_VALS = FP8_LUT.copy()
FP8_FINITE_VALS[0x7F] = np.nan
FP8_FINITE_VALS[0xFF] = np.nan


def f32_to_fp8_byte(val):
    """Exact OCP E4M3FN (gfx1250 v_cvt_pk_fp8_f32) round-to-nearest-even."""
    if math.isnan(val):
        return 0x7F
    sign = 0x80 if math.copysign(1.0, val) < 0 else 0
    a = abs(float(val))
    if a == 0.0:
        return sign
    if a >= 448.0:
        return sign | 0x7E
    # Nearest finite positive E4M3 code (0..126)
    best_b = 0
    best_d = float("inf")
    for b in range(127):
        v = float(FP8_LUT[b])
        d = abs(a - v)
        if d < best_d or (d == best_d and (b & 1) == 0):
            best_d = d
            best_b = b
    return sign | best_b


def ue8m0_scale(code):
    return np.float32(math.ldexp(1.0, int(code) - 127))


def f2u(x):
    return struct.unpack("<I", struct.pack("<f", np.float32(x)))[0]


def u2f(u):
    return np.float32(struct.unpack("<f", struct.pack("<I", u & 0xFFFFFFFF))[0])


def decode_bin(bin_path):
    raw = Path(bin_path).read_bytes()
    lds, _scr, ka = struct.unpack_from("<III", raw, 0)
    entry = struct.unpack_from("<q", raw, 16)[0]
    r3, r1 = struct.unpack_from("<II", raw, 44)
    vgprs = ((r1 & 63) + 1) * 16
    code = raw[entry:]
    hex_in = " ".join(f"0x{b:02x}" for b in code) + "\n"
    p = subprocess.run(
        ["/opt/rocm/llvm/bin/llvm-mc", "-disassemble", "-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1250", "--show-encoding"],
        input=hex_in,
        text=True,
        capture_output=True,
        check=True,
    )
    insns = {}
    order = []
    pc = 0
    for l in p.stdout.splitlines():
        if not l.strip() or l.strip().startswith(".text"):
            continue
        m = re.search(r"encoding:\s*\[([^\]]+)\]", l)
        assert m, l
        bs = [int(x.strip(), 16) for x in m.group(1).split(",")]
        sz = len(bs)
        txt = l.split("//")[0].split(";")[0].strip()
        assert "Invalid" not in txt, f"Invalid operand in {bin_path} +{pc:x}: {txt}"
        insns[pc] = (sz, txt, bytes(bs))
        order.append(pc)
        pc += sz
    assert pc == len(code)
    return {"lds": lds, "vgprs": vgprs, "ka": ka, "rsrc3": r3, "code": code, "insns": insns}


class MemSpace:
    def __init__(self):
        self.regions = []  # (base, bytearray, writable, name)
        self.next_base = 0x100000000

    def alloc(self, size, data=None, writable=True, name="buf"):
        base = self.next_base
        self.next_base = (base + size + 0xFFFF) & ~0xFFFF
        buf = bytearray(size)
        if data is not None:
            buf[: len(data)] = data
        self.regions.append((base, buf, writable, name))
        return base, buf

    def _find(self, addr, size, write=False):
        for base, buf, wr, name in self.regions:
            if base <= addr and addr + size <= base + len(buf):
                if write and not wr:
                    raise RuntimeError(f"Write to read-only region {name} at 0x{addr:x}")
                return buf, addr - base
        raise RuntimeError(f"OOB {'write' if write else 'read'} addr=0x{addr:x} size={size}")

    def read(self, addr, size):
        buf, off = self._find(addr, size, False)
        return bytes(buf[off : off + size])

    def write(self, addr, data):
        buf, off = self._find(addr, len(data), True)
        buf[off : off + len(data)] = data


def parse_reg_span(tok):
    tok = re.sub(r"\.[lh]$", "", tok)
    m = re.match(r"([vs])\[(\d+):(\d+)\]$", tok)
    if m:
        return m.group(1), int(m.group(2)), int(m.group(3)) - int(m.group(2)) + 1
    m = re.match(r"([vs])(\d+)$", tok)
    if m:
        return m.group(1), int(m.group(2)), 1
    return None


def split_ops(s):
    # split operands while ignoring modifiers (offset:, th:, scope:, quad_perm:, row_xmask:, row_mask:, bank_mask:, op_sel:, matrix_*)
    parts = [p.strip() for p in s.split(",")]
    return parts


class WaveState:
    def __init__(self, wid, wg_id, karg_addr, n_vgprs):
        self.wid = wid
        self.pc = 0
        self.done = False
        self.at_barrier = False
        self.s = [0] * 106
        self.s[0] = karg_addr & 0xFFFFFFFF
        self.s[1] = (karg_addr >> 32) & 0xFFFFFFFF
        self.ttmp9 = wg_id
        self.scc = 0
        self.vcc = 0
        self.exec_lo = 0xFFFFFFFF
        self.v = np.zeros((n_vgprs, 32), dtype=np.uint32)
        self.v[0, :] = np.arange(wid * 32, wid * 32 + 32, dtype=np.uint32)
        self.pending_vmem = []  # list of (set_of_vregs, [(vreg, lane, val), ...])
        self.pending_ds = []  # list of (set_of_vregs, [(vreg, lane, val), ...], lds_ranges)
        self.pending_async = []
        self.wmma_n = 0
        self.wmma_id = {}
        self.pending_tdm = []  # list of (lds_lo, lds_hi, bytes_data)
        self.valu_clk = 0
        self.wmma_src_used = {}  # vreg -> valu_clk
        self.wmma_dst_written = {}  # vreg -> valu_clk
        self.hazard_errors = []
        self.xq = []
        self.km = []


def run_wg(kinfo, mem, wg_id, karg_addr, n_waves, max_steps=400000):
    lds = bytearray(max(kinfo["lds"], 1))
    waves = [WaveState(w, wg_id, karg_addr, kinfo["vgprs"]) for w in range(n_waves)]
    insns = kinfo["insns"]
    code = kinfo["code"]
    bank64_conflicts = {
        "ds_load_b128": 0,
        "ds_store_b128": 0,
        "ds_load_b64": 0,
        "ds_store_b64": 0,
        "ds_load_b32": 0,
        "ds_store_b32": 0,
    }
    wmma_count = 0
    tdm_count = 0
    nd = (kinfo["lds"] + 3) // 4
    lw_e = np.full(nd, -1)
    lw_w = np.full(nd, -1)
    lr_e = np.full(nd, -1)
    lr_w = np.full(nd, -1)  # epoch and wave of last write / read (-2: several)
    epoch = [0]

    def lds_mark(w, op, a, n, data=None):
        i = slice(a // 4, (a + n) // 4)
        assert a % 4 == 0
        if op == "r":
            if ((lw_e[i] == epoch[0]) & (lw_w[i] != w.wid)).any():
                w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: LDS read races a write at {a}")
            lr_w[i] = np.where((lr_e[i] == epoch[0]) & (lr_w[i] != w.wid), -2, w.wid)
            lr_e[i] = epoch[0]
        else:
            # Cross-wave write-write or write-read races in same epoch are always fatal.
            # Same-wave reuse of wave-private LDS is legal when no pending DS loads overlap it.
            if ((lw_e[i] == epoch[0]) & (lw_w[i] != w.wid)).any():
                w.hazard_errors.append(
                    f"w{w.wid} +{w.pc:x}: LDS address {a} written by multiple waves between barriers"
                )
            if ((lr_e[i] == epoch[0]) & (lr_w[i] != w.wid)).any():
                w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: LDS write races a read at {a}")
            for item in w.pending_ds:
                if len(item) >= 3 and item[2]:
                    rlo, rhi = item[2]
                    if not (a + n <= rlo or a >= rhi):
                        w.hazard_errors.append(
                            f"w{w.wid} +{w.pc:x}: ds_store [{a},{a + n}) WAR against pending ds_load [{rlo},{rhi})!"
                        )
            lw_w[i] = w.wid
            lw_e[i] = epoch[0]

    def xadd(w, kind, sregs, vregs):
        w.xq.append((kind, set(sregs), set(vregs)))

    def xs(w, regs):
        for k, sr, vr in w.xq:
            if sr & set(regs):
                w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: SGPR {sorted(sr & set(regs))} changed before s_wait_xcnt")
        for q in w.km:
            if q & set(regs):
                w.hazard_errors.append(
                    f"w{w.wid} +{w.pc:x}: SGPR {sorted(q & set(regs))} written while a scalar load is pending"
                )

    def xe(w):
        if any(k != "s" for k, _, _ in w.xq):
            w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: EXEC changed before s_wait_xcnt")

    def read_s(w, tok):
        if tok == "ttmp9":
            return w.ttmp9
        if tok == "vcc_lo":
            return w.vcc
        if tok == "exec_lo":
            return w.exec_lo
        if tok == "1.0":
            return 0x3F800000
        if tok == "-1.0":
            return 0xBF800000
        if tok == "0.5":
            return 0x3F000000
        if tok.startswith("lit("):
            return int(tok[4:-1], 0) & 0xFFFFFFFF
        if tok.startswith(("0x", "-0x")):
            return int(tok, 16) & 0xFFFFFFFF
        if re.match(r"^-?\d+$", tok):
            return int(tok) & 0xFFFFFFFF
        sp = parse_reg_span(tok)
        assert sp and sp[0] == "s" and sp[2] == 1, f"bad s src: {tok}"
        for q in w.km:
            if sp[1] in q:
                w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: s{sp[1]} read before s_wait_kmcnt")
        return w.s[sp[1]] & 0xFFFFFFFF

    def check_v_read(w, vr_list, check_wmma_dst=True):
        for vr in vr_list:
            if check_wmma_dst and vr in w.wmma_dst_written and w.valu_clk - w.wmma_dst_written[vr] < 4:
                w.hazard_errors.append(
                    f"w{w.wid} +{w.pc:x}: VALU read WMMA dst v{vr} after {w.valu_clk - w.wmma_dst_written[vr]} VALUs"
                )
            for pset, _ in w.pending_vmem:
                if vr in pset:
                    w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: RAW v{vr} against pending VMEM load")
            for item in w.pending_ds:
                pset = item[0]
                if vr in pset:
                    w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: RAW v{vr} against pending DS load")

    def read_v_or_s(w, tok):
        sp = parse_reg_span(tok)
        if sp and sp[0] == "v":
            assert sp[2] == 1
            vr = sp[1]
            check_v_read(w, [vr], check_wmma_dst=True)
            return w.v[vr].copy()
        val = read_s(w, tok)
        return np.full(32, val, dtype=np.uint32)

    def check_v_write(w, vr_list, is_valu=False):
        for k, sr, vq in w.xq:
            if vq & set(vr_list):
                w.hazard_errors.append(
                    f"w{w.wid} +{w.pc:x}: VGPR {sorted(vq & set(vr_list))} changed before s_wait_xcnt"
                )
        for vr in vr_list:
            if (is_valu or not kinfo.get("lax")) and vr in w.wmma_src_used and w.valu_clk - w.wmma_src_used[vr] < 4:
                w.hazard_errors.append(
                    f"w{w.wid} +{w.pc:x}: overwrite WMMA src v{vr} after {w.valu_clk - w.wmma_src_used[vr]} VALUs"
                )
            for pset, _ in w.pending_vmem:
                if vr in pset:
                    w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: WAW v{vr} against pending VMEM load")
            for item in w.pending_ds:
                pset = item[0]
                if vr in pset:
                    w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: WAW v{vr} against pending DS load")

    def commit_pending(w, queue, cnt):
        while len(queue) > cnt:
            item = queue.pop(0)
            writes = item[1]
            for vr, l, val in writes:
                w.v[vr, l] = val

    def active_lanes(w):
        return [l for l in range(32) if (w.exec_lo >> l) & 1]

    def step_wave(w):
        nonlocal wmma_count, tdm_count
        sz, txt, _raw_b = insns[w.pc]
        toks = txt.split(None, 1)
        op = toks[0]
        rest = toks[1] if len(toks) > 1 else ""

        # strip trailing modifiers from operands
        def parse_mods(s):
            mods = {}
            for m in re.finditer(r"(\w+):(\[[^\]]+\]|\S+)", s):
                mods[m.group(1)] = m.group(2)
            clean = re.sub(r"\s+\w+:(\[[^\]]+\]|\S+)", "", s).strip()
            ops = [x.strip() for x in clean.split(",") if x.strip()] if clean else []
            return ops, mods

        ops, mods = parse_mods(rest)
        next_pc = w.pc + sz

        if op == "s_endpgm":
            if w.pending_tdm:
                w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: s_endpgm with {len(w.pending_tdm)} unclosed TDM loads")
            w.done = True
            return
        if op in (
            "s_sendmsg",
            "v_nop",
            "global_prefetch_b8",
            "s_wait_xcnt",
            "s_wait_kmcnt",
            "s_wait_storecnt",
            "s_wait_alu",
        ):
            if op == "v_nop":
                w.valu_clk += 1
            if op == "s_wait_xcnt":
                w.xq = []
            if op == "s_wait_kmcnt":
                w.km = []
                w.xq = [q for q in w.xq if q[0] != "s"]
            if op == "s_wait_alu":
                a_txt = " ".join(ops)
                m_va = re.search(r"va_vdst\((\d+)\)", a_txt)
                m_vm = re.search(r"vm_vsrc\((\d+)\)", a_txt)
                va = int(m_va.group(1)) if m_va else None
                vm = int(m_vm.group(1)) if m_vm else None
                if va is None and vm is None and ops:
                    try:
                        v_imm = int(ops[0], 0)
                        va = (v_imm >> 12) & 0xF
                        vm = (v_imm >> 2) & 0x7
                        if va == 0xF:
                            va = None
                        if vm == 0x7:
                            vm = None
                    except ValueError:
                        pass
                if va == 0:
                    w.wmma_src_used.clear()
                    w.wmma_dst_written.clear()
                elif (
                    va is not None and va < 15
                ):  # only the last va WMMAs may still run: older ones have read their sources
                    for d in (w.wmma_src_used, w.wmma_dst_written):
                        for vr in [q for q in d if w.wmma_n - w.wmma_id.get((id(d), q), 0) >= va]:
                            del d[vr]
                if vm == 0:
                    w.xq = []
            w.pc = next_pc
            return
        if op == "s_wait_loadcnt":
            cnt = int(ops[0], 0)
            commit_pending(w, w.pending_vmem, cnt)
            nl = sum(q[0] == "l" for q in w.xq) - cnt
            nq = []
            for q in w.xq:
                if q[0] == "l" and nl > 0:
                    nl -= 1
                else:
                    nq.append(q)
            w.xq = nq
            w.pc = next_pc
            return
        if op == "s_wait_dscnt":
            cnt = int(ops[0], 0)
            commit_pending(w, w.pending_ds, cnt)
            w.pc = next_pc
            return
        if op == "s_wait_asynccnt":
            cnt = int(ops[0], 0)
            while len(w.pending_async) > cnt:
                for a, dat in w.pending_async.pop(0):
                    lds[a : a + len(dat)] = dat
            w.pc = next_pc
            return
        if op.startswith("global_load_async_to_lds_b"):
            nb = int(op[len("global_load_async_to_lds_b") :]) // 8
            lp = parse_reg_span(ops[0])
            vp = parse_reg_span(ops[1])
            bp = parse_reg_span(ops[2])
            off = int(mods.get("offset", "0"), 0)
            check_v_read(w, [lp[1], vp[1]], check_wmma_dst=True)
            xadd(w, "a", [bp[1], bp[1] + 1], [lp[1], vp[1]])
            base = w.s[bp[1]] | (w.s[bp[1] + 1] << 32)
            wr = []
            for l in active_lanes(w):
                a = int(w.v[lp[1], l]) + off
                assert 0 <= a and a + nb <= kinfo["lds"], f"LDS OOB async {a}"
                lds_mark(w, "w", a, nb)
                wr.append((a, mem.read(base + int(w.v[vp[1], l]) + off, nb)))
            w.pending_async.append(wr)
            w.pc = next_pc
            return
        if op == "s_bitcmp1_b32":
            w.scc = (read_s(w, ops[0]) >> (read_s(w, ops[1]) & 31)) & 1
            w.pc = next_pc
            return
        if op == "s_wait_tensorcnt":
            cnt = int(ops[0], 0)
            while len(w.pending_tdm) > cnt:
                lo, hi, tdata = w.pending_tdm.pop(0)
                lds[lo:hi] = tdata
            w.pc = next_pc
            return
        if op == "tensor_load_to_lds":
            d0p = parse_reg_span(ops[0])
            d1p = parse_reg_span(ops[1])
            assert d0p and d0p[0] == "s" and d0p[2] == 4, ops
            assert d1p and d1p[0] == "s" and d1p[2] == 8, ops
            d0 = [w.s[d0p[1] + i] for i in range(4)]
            d1 = [w.s[d1p[1] + i] for i in range(8)]
            assert d0[0] == 1, f"TDM D0[0]={d0[0]}"
            assert (d0[3] & 0x80000000) != 0, f"TDM D0[3]=0x{d0[3]:x} missing type=2 bit"
            assert d1[0] == 0x00020000, f"TDM D1[0]=0x{d1[0]:x}"
            dim0 = (d1[1] >> 16) & 0xFFFF
            dim1 = (d1[2] >> 16) & 0xFFFF
            tile0 = (d1[3] >> 16) & 0xFFFF
            tile1 = d1[4] & 0xFFFF
            stride = d1[5] | ((d1[6] & 0xFFFF) << 32)
            assert tile0 == dim0 and tile1 == dim1 >= 1 and stride >= dim0 and d1[7] == 0, f"bad TDM D1={d1}"
            nbytes = dim0 * dim1 * 4
            lds_lo = d0[1]
            lds_hi = lds_lo + nbytes
            assert 0 <= lds_lo and lds_hi <= kinfo["lds"], f"TDM LDS OOB [{lds_lo},{lds_hi}) > {kinfo['lds']}"
            # WAR check against all pending DS loads
            for item in w.pending_ds:
                if len(item) >= 3 and item[2]:
                    rlo, rhi = item[2]
                    if not (lds_hi <= rlo or lds_lo >= rhi):
                        w.hazard_errors.append(
                            f"w{w.wid} +{w.pc:x}: TDM WAR overwrites [{lds_lo},{lds_hi}) while ds_load [{rlo},{rhi}) in flight!"
                        )
            # WAW check against pending TDM loads
            for plo, phi, _ in w.pending_tdm:
                if not (lds_hi <= plo or lds_lo >= phi):
                    w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: TDM WAW overlaps pending TDM [{plo},{phi})!")
            gaddr = d0[2] | ((d0[3] & 0x01FFFFFF) << 32)
            tdata = b"".join(mem.read(gaddr + 4 * stride * q, dim0 * 4) for q in range(dim1))
            assert len(w.pending_tdm) < 10, "more than 10 tensor loads in flight"
            tdm_count += 1
            w.pending_tdm.append((lds_lo, lds_hi, tdata))
            w.pc = next_pc
            return
        if op == "s_barrier_signal":
            assert not w.pending_ds and not w.pending_async, f"+{w.pc:x}: barrier with LDS work in flight"
            w.pc = next_pc
            return
        if op == "s_barrier_wait":
            w.at_barrier = True
            w.pc = next_pc
            return
        if op.startswith(("s_branch", "s_cbranch")):
            dw = struct.unpack_from("<I", code, w.pc)[0]
            imm = dw & 0xFFFF
            if imm & 0x8000:
                imm -= 0x10000
            tgt = w.pc + 4 + imm * 4
            take = (
                op == "s_branch"
                or (op == "s_cbranch_scc0" and w.scc == 0)
                or (op == "s_cbranch_scc1" and w.scc == 1)
                or (op == "s_cbranch_execz" and w.exec_lo == 0)
            )
            assert op in ("s_branch", "s_cbranch_scc0", "s_cbranch_scc1", "s_cbranch_execz"), op
            w.pc = tgt if take else next_pc
            return

        # ---- SALU ----
        if op.startswith("s_") and not op.startswith(("s_cmp", "s_load")):
            if ops[0] == "exec_lo" or "saveexec" in op:
                xe(w)
            q = parse_reg_span(ops[0])
            if q:
                xs(w, range(q[1], q[1] + q[2]))
        if op == "s_mov_b32":
            val = read_s(w, ops[1])
            if ops[0] == "exec_lo":
                w.exec_lo = val
            else:
                sp = parse_reg_span(ops[0])
                w.s[sp[1]] = val
        elif op == "s_mov_b64":
            sp = parse_reg_span(ops[0])
            val = int(ops[1], 0)
            w.s[sp[1]] = val & 0xFFFFFFFF
            w.s[sp[1] + 1] = (val >> 32) & 0xFFFFFFFF
        elif op == "s_and_saveexec_b32":
            sp = parse_reg_span(ops[0])
            src = read_s(w, ops[1])
            w.s[sp[1]] = w.exec_lo
            w.exec_lo = w.exec_lo & src
            w.scc = 1 if w.exec_lo != 0 else 0
        elif op == "s_add_co_u32":
            sp = parse_reg_span(ops[0])
            res = read_s(w, ops[1]) + read_s(w, ops[2])
            w.s[sp[1]] = res & 0xFFFFFFFF
            w.scc = 1 if res >= 0x100000000 else 0
        elif op == "s_add_co_ci_u32":
            sp = parse_reg_span(ops[0])
            res = read_s(w, ops[1]) + read_s(w, ops[2]) + w.scc
            w.s[sp[1]] = res & 0xFFFFFFFF
            w.scc = 1 if res >= 0x100000000 else 0
        elif op == "s_sub_co_u32":
            sp = parse_reg_span(ops[0])
            a, b = read_s(w, ops[1]), read_s(w, ops[2])
            w.s[sp[1]] = (a - b) & 0xFFFFFFFF
            w.scc = 1 if b > a else 0
        elif op == "s_mul_i32":
            sp = parse_reg_span(ops[0])
            w.s[sp[1]] = (read_s(w, ops[1]) * read_s(w, ops[2])) & 0xFFFFFFFF
        elif op == "s_mul_hi_u32":
            sp = parse_reg_span(ops[0])
            w.s[sp[1]] = ((read_s(w, ops[1]) * read_s(w, ops[2])) >> 32) & 0xFFFFFFFF
        elif op == "s_lshl_b32":
            sp = parse_reg_span(ops[0])
            r = (read_s(w, ops[1]) << (read_s(w, ops[2]) & 31)) & 0xFFFFFFFF
            w.s[sp[1]] = r
            w.scc = 1 if r != 0 else 0
        elif op == "s_lshr_b32":
            sp = parse_reg_span(ops[0])
            r = (read_s(w, ops[1]) >> (read_s(w, ops[2]) & 31)) & 0xFFFFFFFF
            w.s[sp[1]] = r
            w.scc = 1 if r != 0 else 0
        elif op == "s_and_b32":
            sp = parse_reg_span(ops[0])
            r = read_s(w, ops[1]) & read_s(w, ops[2])
            w.s[sp[1]] = r
            w.scc = 1 if r != 0 else 0
        elif op == "s_xor_b32":
            sp = parse_reg_span(ops[0])
            r = read_s(w, ops[1]) ^ read_s(w, ops[2])
            w.s[sp[1]] = r
            w.scc = 1 if r != 0 else 0
        elif op == "s_or_b32":
            sp = parse_reg_span(ops[0])
            r = read_s(w, ops[1]) | read_s(w, ops[2])
            w.s[sp[1]] = r
            w.scc = 1 if r != 0 else 0
        elif op == "s_ctz_i32_b32":
            v = read_s(w, ops[1])
            sp = parse_reg_span(ops[0])
            w.s[sp[1]] = (v & -v).bit_length() - 1 if v else 0xFFFFFFFF
        elif op == "s_not_b32":
            v = ~read_s(w, ops[1]) & 0xFFFFFFFF
            sp = parse_reg_span(ops[0])
            w.s[sp[1]] = v
            w.scc = int(v != 0)
        elif op == "s_cmp_eq_u32":
            w.scc = 1 if read_s(w, ops[0]) == read_s(w, ops[1]) else 0
        elif op == "s_cmp_ge_u32":
            w.scc = 1 if read_s(w, ops[0]) >= read_s(w, ops[1]) else 0
        elif op == "s_cmp_lt_u32":
            w.scc = 1 if read_s(w, ops[0]) < read_s(w, ops[1]) else 0
        elif op == "s_cmp_eq_u64":
            sp = parse_reg_span(ops[0])
            v64 = w.s[sp[1]] | (w.s[sp[1] + 1] << 32)
            w.scc = 1 if v64 == int(ops[1], 0) else 0
        elif op == "s_cselect_b32":
            sp = parse_reg_span(ops[0])
            w.s[sp[1]] = read_s(w, ops[1]) if w.scc else read_s(w, ops[2])
        elif op.startswith("s_load_b"):
            bits = int(op[len("s_load_b") :])
            nbytes = bits // 8
            sp = parse_reg_span(ops[0])
            bp = parse_reg_span(ops[1])
            off = int(ops[2], 0) if len(ops) > 2 else 0
            base = w.s[bp[1]] | (w.s[bp[1] + 1] << 32)
            for q in w.km:
                if q & {bp[1], bp[1] + 1}:
                    w.hazard_errors.append(f"w{w.wid} +{w.pc:x}: base read before s_wait_kmcnt")
            data = mem.read(base + off, nbytes)
            xs(w, range(sp[1], sp[1] + sp[2]))
            xadd(w, "s", [bp[1], bp[1] + 1], [])
            w.km.append(set(range(sp[1], sp[1] + sp[2])))
            for j in range(nbytes // 4):
                w.s[sp[1] + j] = struct.unpack_from("<I", data, j * 4)[0]

        # ---- VALU ----
        elif op == "v_readfirstlane_b32":
            sp = parse_reg_span(ops[0])
            vp = parse_reg_span(ops[1])
            check_v_read(w, [vp[1]], check_wmma_dst=True)
            al = active_lanes(w)
            w.s[sp[1]] = int(w.v[vp[1], al[0]])
        elif op == "v_readlane_b32":
            sp = parse_reg_span(ops[0])
            vp = parse_reg_span(ops[1])
            check_v_read(w, [vp[1]], check_wmma_dst=True)
            ln = read_s(w, ops[2]) & 31
            w.s[sp[1]] = int(w.v[vp[1], ln])
        elif op in ("v_permlane16_swap_b32", "v_permlane16_swap_b32_e32"):
            w.valu_clk += 1
            dp = parse_reg_span(ops[0])
            sp = parse_reg_span(ops[1])
            assert dp and dp[0] == "v" and sp and sp[0] == "v", f"bad permlane16_swap: {txt}"
            assert w.exec_lo == 0xFFFFFFFF, f"w{w.wid} +{w.pc:x}: permlane16_swap with partial exec=0x{w.exec_lo:x}"
            d, s = dp[1], sp[1]
            check_v_read(w, [d, s], check_wmma_dst=True)
            check_v_write(w, [d, s], is_valu=True)
            d_hi = w.v[d, 16:32].copy()
            s_lo = w.v[s, 0:16].copy()
            w.v[d, 16:32] = s_lo
            w.v[s, 0:16] = d_hi
        elif op in (
            "v_mov_b32_e32",
            "v_and_b32_e32",
            "v_xor_b32_e32",
            "v_lshlrev_b32_e32",
            "v_lshrrev_b32_e32",
            "v_add_nc_u32_e32",
            "v_sub_nc_u32_e32",
            "v_mul_lo_u32",
            "v_cndmask_b32_e32",
            "v_perm_b32",
            "v_add_f32_e32",
            "v_mul_f32_e32",
            "v_min_num_f32_e32",
            "v_max_num_f32_e32",
            "v_exp_f32_e32",
            "v_rcp_f32_e32",
            "v_max_num_f32_dpp",
            "v_mov_b32_dpp",
            "v_cvt_pk_fp8_f32",
        ):
            w.valu_clk += 1
            dp = parse_reg_span(ops[0])
            assert dp is not None, f"bad dp in {txt} -> ops={ops} mods={mods}"
            d = dp[1]
            al = active_lanes(w)
            if op == "v_mov_b32_e32":
                a = read_v_or_s(w, ops[1])
                res = a
            elif op == "v_and_b32_e32":
                res = read_v_or_s(w, ops[1]) & read_v_or_s(w, ops[2])
            elif op == "v_xor_b32_e32":
                res = read_v_or_s(w, ops[1]) ^ read_v_or_s(w, ops[2])
            elif op == "v_lshlrev_b32_e32":
                sh = read_v_or_s(w, ops[1]) & 31
                res = (read_v_or_s(w, ops[2]) << sh).astype(np.uint32)
            elif op == "v_lshrrev_b32_e32":
                sh = read_v_or_s(w, ops[1]) & 31
                res = (read_v_or_s(w, ops[2]) >> sh).astype(np.uint32)
            elif op == "v_add_nc_u32_e32":
                res = (read_v_or_s(w, ops[1]).astype(np.uint64) + read_v_or_s(w, ops[2]).astype(np.uint64)).astype(
                    np.uint32
                )
            elif op == "v_sub_nc_u32_e32":
                res = (read_v_or_s(w, ops[1]).astype(np.int64) - read_v_or_s(w, ops[2]).astype(np.int64)).astype(
                    np.uint32
                )
            elif op == "v_mul_lo_u32":
                res = (read_v_or_s(w, ops[1]).astype(np.uint64) * read_v_or_s(w, ops[2]).astype(np.uint64)).astype(
                    np.uint32
                )
            elif op == "v_cndmask_b32_e32":
                a = read_v_or_s(w, ops[1])
                b = read_v_or_s(w, ops[2])
                mask = np.array([(w.vcc >> l) & 1 for l in range(32)], dtype=bool)
                res = np.where(mask, b, a).astype(np.uint32)
            elif op == "v_perm_b32":
                s0 = read_v_or_s(w, ops[1])
                s1 = read_v_or_s(w, ops[2])
                sel = read_v_or_s(w, ops[3])
                res = np.zeros(32, dtype=np.uint32)
                for l in al:
                    bs = struct.pack("<II", int(s1[l]), int(s0[l]))
                    out_b = bytearray(4)
                    sv = int(sel[l])
                    for bi in range(4):
                        idx = (sv >> (bi * 8)) & 0xFF
                        out_b[bi] = bs[idx] if idx < 8 else 0
                    res[l] = struct.unpack("<I", out_b)[0]
            elif op in ("v_add_f32_e32", "v_mul_f32_e32", "v_min_num_f32_e32", "v_max_num_f32_e32"):
                a = read_v_or_s(w, ops[1]).view(np.float32)
                b = read_v_or_s(w, ops[2]).view(np.float32)
                if op == "v_add_f32_e32":
                    f = (a + b).astype(np.float32)
                elif op == "v_mul_f32_e32":
                    f = (a * b).astype(np.float32)
                elif op == "v_min_num_f32_e32":
                    f = np.fmin(a, b).astype(np.float32)
                else:
                    f = np.fmax(a, b).astype(np.float32)
                res = f.view(np.uint32)
            elif op == "v_exp_f32_e32":
                a = read_v_or_s(w, ops[1]).view(np.float32)
                res = np.exp2(a).astype(np.float32).view(np.uint32)
            elif op == "v_rcp_f32_e32":
                a = read_v_or_s(w, ops[1]).view(np.float32)
                res = (np.float32(1.0) / a).astype(np.float32).view(np.uint32)
            elif op == "v_max_num_f32_dpp":
                a = read_v_or_s(w, ops[1]).view(np.float32)
                b = read_v_or_s(w, ops[2]).view(np.float32)
                sw = np.zeros(32, dtype=np.float32)
                if "quad_perm" in mods:
                    qp = [int(x) for x in mods["quad_perm"].strip("[]").split(",")]
                    for l in range(32):
                        sw[l] = a[(l & ~3) + qp[l & 3]]
                elif "row_xmask" in mods:
                    xm = int(mods["row_xmask"], 0)
                    for l in range(32):
                        sw[l] = a[(l & 16) | ((l & 15) ^ xm)]
                else:
                    raise RuntimeError(f"Unsupported DPP mods: {mods}")
                res = np.fmax(sw, b).astype(np.float32).view(np.uint32)
            elif op == "v_mov_b32_dpp":
                a = read_v_or_s(w, ops[1])
                sw = np.zeros(32, dtype=np.uint32)
                if "quad_perm" in mods:
                    qp = [int(x) for x in mods["quad_perm"].strip("[]").split(",")]
                    for l in range(32):
                        sw[l] = a[(l & ~3) + qp[l & 3]]
                elif "row_xmask" in mods:
                    xm = int(mods["row_xmask"], 0)
                    for l in range(32):
                        sw[l] = a[(l & 16) | ((l & 15) ^ xm)]
                else:
                    raise RuntimeError(f"Unsupported DPP mods: {mods}")
                res = sw
            elif op == "v_cvt_pk_fp8_f32":
                a = read_v_or_s(w, ops[1]).view(np.float32)
                b = read_v_or_s(w, ops[2]).view(np.float32)
                hi = ops[0].endswith(".h") or ("op_sel" in mods and mods["op_sel"].endswith(",1]"))
                res = w.v[d].copy()
                for l in al:
                    b0 = f32_to_fp8_byte(a[l])
                    b1 = f32_to_fp8_byte(b[l])
                    pk = b0 | (b1 << 8)
                    if hi:
                        res[l] = (int(res[l]) & 0xFFFF) | (pk << 16)
                    else:
                        res[l] = (int(res[l]) & 0xFFFF0000) | pk
            check_v_write(w, [d], is_valu=True)
            for l in al:
                w.v[d, l] = res[l]
        elif op.startswith("v_cmp_"):
            w.valu_clk += 1
            a = read_v_or_s(w, ops[1])
            b = read_v_or_s(w, ops[2])
            if op == "v_cmp_eq_u32_e32":
                cond = a == b
            elif op == "v_cmp_ne_u32_e32":
                cond = a != b
            elif op == "v_cmp_gt_u32_e32":
                cond = a > b
            elif op == "v_cmp_lt_u32_e32":
                cond = a < b
            else:
                raise RuntimeError(f"Unsupported cmp: {op}")
            vcc = 0
            for l in active_lanes(w):
                if cond[l]:
                    vcc |= 1 << l
            w.vcc = vcc

        # ---- WMMA ----
        elif op == "v_wmma_scale_f32_16x16x128_f8f6f4":
            wmma_count += 1
            dp = parse_reg_span(ops[0])
            ap = parse_reg_span(ops[1])
            bp = parse_reg_span(ops[2])
            cp = parse_reg_span(ops[3])
            sap = parse_reg_span(ops[4])
            sbp = parse_reg_span(ops[5])
            a_is_fp4 = mods.get("matrix_a_fmt", "MATRIX_FMT_FP8") == "MATRIX_FMT_FP4"
            b_is_fp4 = mods.get("matrix_b_fmt", "MATRIX_FMT_FP8") == "MATRIX_FMT_FP4"
            assert not a_is_fp4
            # Check RAW against pending VMEM/DS loads on all WMMA inputs, and WAW on dst
            src_vregs = list(range(ap[1], ap[1] + ap[2])) + list(range(bp[1], bp[1] + bp[2])) + [sap[1], sbp[1]]
            check_v_read(w, src_vregs + list(range(cp[1], cp[1] + 8)), check_wmma_dst=False)
            check_v_write(w, list(range(dp[1], dp[1] + 8)), is_valu=False)
            w.wmma_n += 1
            for vr in src_vregs:
                w.wmma_src_used[vr] = w.valu_clk
                w.wmma_id[id(w.wmma_src_used), vr] = w.wmma_n
            # Decode A[16, 128] FP8 + SA[16, 4] UE8M0
            # Layout from GM_LOAD_X: v[a+0..3]=k[0..15/16..31], v[a+4..7]=k[64..79/80..95],
            #                        v[a+8..11]=k[32..47/48..63], v[a+12..15]=k[96..111/112..127]
            # Wait: lane l has row = l & 15, half = l >> 4.
            # SA was permuted [b0, b1, b2, b3] -> [b0, b2, b1, b3].
            # In permuted scale dword: byte0 = k0..31, byte1 = k64..95, byte2 = k32..63, byte3 = k96..127.
            a_sc_off = 16 if mods.get("matrix_a_scale") == "MATRIX_SCALE_ROW1" else 0
            b_sc_off = 16 if mods.get("matrix_b_scale") == "MATRIX_SCALE_ROW1" else 0
            A = np.zeros((16, 4, 32), dtype=np.float32)  # [row][sub32_group_in_perm_order][32]
            SA = np.zeros((16, 4), dtype=np.float32)
            for row in range(16):
                # sub0: a+0..3 (half0=0..15, half1=16..31), sub1: a+4..7, sub2: a+8..11, sub3: a+12..15
                s_dw = int(w.v[sap[1], row + a_sc_off])
                for g in range(4):
                    SA[row, g] = ue8m0_scale((s_dw >> (g * 8)) & 0xFF)
                    base_r = ap[1] + g * 4
                    b_lo = b"".join(struct.pack("<I", int(w.v[base_r + j, row])) for j in range(4))
                    b_hi = b"".join(struct.pack("<I", int(w.v[base_r + j, row + 16])) for j in range(4))
                    A[row, g, :16] = FP8_LUT[np.frombuffer(b_lo, dtype=np.uint8)]
                    A[row, g, 16:] = FP8_LUT[np.frombuffer(b_hi, dtype=np.uint8)]
            # Decode B[16, 4, 32] (FP4 if b_is_fp4 else FP8) + SB[16, 4]
            B = np.zeros((16, 4, 32), dtype=np.float32)
            SB = np.zeros((16, 4), dtype=np.float32)
            for col in range(16):
                s_dw = int(w.v[sbp[1], col + b_sc_off])
                for g in range(4):
                    SB[col, g] = ue8m0_scale((s_dw >> (g * 8)) & 0xFF)
                if b_is_fp4:
                    # gu_pack_tp4:
                    #   +0   (v[b+0..3]): lane col (0..15) = p[0..15] (k0..31 -> sub0), lane col+16 = p[32..47] (k64..95 -> sub1)
                    #   +512 (v[b+4..7]): lane col (0..15) = p[16..31] (k32..63 -> sub2), lane col+16 = p[48..63] (k96..127 -> sub3)
                    for g, (reg_off, lane_off) in enumerate([(0, 0), (0, 16), (4, 0), (4, 16)]):
                        raw16 = b"".join(
                            struct.pack("<I", int(w.v[bp[1] + reg_off + j, col + lane_off])) for j in range(4)
                        )
                        u8 = np.frombuffer(raw16, dtype=np.uint8)
                        lo = u8 & 0xF
                        hi = (u8 >> 4) & 0xF
                        vals = np.empty(32, dtype=np.float32)
                        vals[0::2] = FP4_LUT[lo]
                        vals[1::2] = FP4_LUT[hi]
                        B[col, g, :] = vals
                else:
                    for g in range(4):
                        base_r = bp[1] + g * 4
                        b_lo = b"".join(struct.pack("<I", int(w.v[base_r + j, col])) for j in range(4))
                        b_hi = b"".join(struct.pack("<I", int(w.v[base_r + j, col + 16])) for j in range(4))
                        B[col, g, :16] = FP8_LUT[np.frombuffer(b_lo, dtype=np.uint8)]
                        B[col, g, 16:] = FP8_LUT[np.frombuffer(b_hi, dtype=np.uint8)]
            # Accumulate D = C + sum_g (SA[r,g]*SB[c,g]) * dot(A[r,g], B[c,g]) in F32.
            # Output layout: lane l has col = l&15, half = l>>4, reg i (0..7) = row (half*8 + i).
            sm = np.zeros((16, 16), dtype=np.float32)
            for g in range(4):
                dot = (A[:, g].astype(np.float64) @ B[:, g].astype(np.float64).T).astype(np.float32)
                sm = (sm + (SA[:, g][:, None] * SB[:, g][None, :]).astype(np.float32) * dot).astype(np.float32)
            acc = w.v[cp[1] : cp[1] + 8].copy().view(np.float32)  # [i][lane]
            add = np.concatenate([sm[:8], sm[8:]], axis=1)
            w.v[dp[1] : dp[1] + 8] = (acc + add).astype(np.float32).view(np.uint32)
            for vr in range(dp[1], dp[1] + 8):
                w.wmma_dst_written[vr] = w.valu_clk
                w.wmma_id[id(w.wmma_dst_written), vr] = w.wmma_n

        # ---- Global Load / Store ----
        elif op.startswith("global_load_b"):
            bits = int(op[len("global_load_b") :])
            nbytes = bits // 8
            dp = parse_reg_span(ops[0])
            vp = parse_reg_span(ops[1])
            bp = parse_reg_span(ops[2])
            off = int(mods.get("offset", "0"), 0)
            base = w.s[bp[1]] | (w.s[bp[1] + 1] << 32)
            vregs = list(range(dp[1], dp[1] + nbytes // 4))
            check_v_read(w, [vp[1]], check_wmma_dst=True)
            check_v_write(w, vregs)
            writes = []
            for l in active_lanes(w):
                addr = base + int(w.v[vp[1], l]) + off
                data = mem.read(addr, nbytes)
                for j in range(nbytes // 4):
                    writes.append((dp[1] + j, l, struct.unpack_from("<I", data, j * 4)[0]))
            w.pending_vmem.append((set(vregs), writes))
            xadd(w, "l", [bp[1], bp[1] + 1], [vp[1]])
        elif op.startswith("global_store_b"):
            bits = int(op[len("global_store_b") :])
            nbytes = bits // 8
            vp = parse_reg_span(ops[0])
            dp = parse_reg_span(ops[1])
            bp = parse_reg_span(ops[2])
            off = int(mods.get("offset", "0"), 0)
            base = w.s[bp[1]] | (w.s[bp[1] + 1] << 32)
            d_nregs = max(1, nbytes // 4)
            xadd(w, "w", [bp[1], bp[1] + 1], [vp[1]] + list(range(dp[1], dp[1] + d_nregs)))
            check_v_read(w, [vp[1]] + list(range(dp[1], dp[1] + d_nregs)), check_wmma_dst=True)
            for l in active_lanes(w):
                addr = base + int(w.v[vp[1], l]) + off
                if nbytes == 1:
                    data = bytes([int(w.v[dp[1], l]) & 0xFF])
                elif nbytes == 2:
                    data = struct.pack("<H", int(w.v[dp[1], l]) & 0xFFFF)
                else:
                    data = b"".join(struct.pack("<I", int(w.v[dp[1] + j, l])) for j in range(nbytes // 4))
                mem.write(addr, data)

        elif op == "global_atomic_add_f32":
            vp = parse_reg_span(ops[0])
            dp = parse_reg_span(ops[1])
            bp = parse_reg_span(ops[2])
            off = int(mods.get("offset", "0"), 0)
            base = w.s[bp[1]] | (w.s[bp[1] + 1] << 32)
            xadd(w, "w", [bp[1], bp[1] + 1], [vp[1], dp[1]])
            check_v_read(w, [vp[1], dp[1]], check_wmma_dst=True)
            for l in active_lanes(w):
                a = base + int(w.v[vp[1], l]) + off
                x = np.frombuffer(mem.read(a, 4), np.float32)[0] + u2f(int(w.v[dp[1], l]))
                mem.write(a, np.float32(x).tobytes())
        # ---- LDS Load / Store / bpermute ----
        elif op in ("ds_load_b128", "ds_load_b64", "ds_load_b32"):
            nbytes = 16 if op == "ds_load_b128" else (8 if op == "ds_load_b64" else 4)
            dp = parse_reg_span(ops[0])
            vp = parse_reg_span(ops[1])
            off = int(mods.get("offset", "0"), 0)
            vregs = list(range(dp[1], dp[1] + nbytes // 4))
            check_v_read(w, [vp[1]], check_wmma_dst=True)
            check_v_write(w, vregs)
            al = active_lanes(w)
            # Check 64-bank conflict: two 16-lane phases for b128, single 32-lane phase for b64/b32
            phases = (range(16), range(16, 32)) if nbytes == 16 else (range(32),)
            for ph in phases:
                bmap = {}
                for l in ph:
                    if l not in al:
                        continue
                    a = int(w.v[vp[1], l]) + off
                    assert 0 <= a and a + nbytes <= kinfo["lds"], f"LDS OOB load {a} >= {kinfo['lds']}"
                    for j in range(nbytes // 4):
                        bk = ((a + j * 4) // 4) % 64
                        if bk in bmap and bmap[bk] != a + j * 4:
                            bank64_conflicts[op] += 1
                        bmap[bk] = a + j * 4
            writes = []
            r_lo = 1 << 60
            r_hi = 0
            for l in al:
                a = int(w.v[vp[1], l]) + off
                assert 0 <= a and a + nbytes <= kinfo["lds"], f"LDS OOB load {a}"
                r_lo = min(r_lo, a)
                r_hi = max(r_hi, a + nbytes)
                for plo, phi, _ in w.pending_tdm:
                    if not (a + nbytes <= plo or a >= phi):
                        w.hazard_errors.append(
                            f"w{w.wid} +{w.pc:x}: ds_load [{a},{a + nbytes}) RAW against pending TDM [{plo},{phi})!"
                        )
                lds_mark(w, "r", a, nbytes)
                for j in range(nbytes // 4):
                    writes.append((dp[1] + j, l, struct.unpack_from("<I", lds, a + j * 4)[0]))
            w.pending_ds.append((set(vregs), writes, (r_lo, r_hi) if r_hi > r_lo else None))
        elif op in ("ds_store_b128", "ds_store_b64", "ds_store_b32"):
            nbytes = 16 if op == "ds_store_b128" else (8 if op == "ds_store_b64" else 4)
            vp = parse_reg_span(ops[0])
            dp = parse_reg_span(ops[1])
            off = int(mods.get("offset", "0"), 0)
            check_v_read(w, [vp[1]] + list(range(dp[1], dp[1] + nbytes // 4)), check_wmma_dst=True)
            al = active_lanes(w)
            phases = (range(16), range(16, 32)) if nbytes == 16 else (range(32),)
            for ph in phases:
                bmap = {}
                for l in ph:
                    if l not in al:
                        continue
                    a = int(w.v[vp[1], l]) + off
                    assert 0 <= a and a + nbytes <= kinfo["lds"], f"LDS OOB store {a}"
                    for j in range(nbytes // 4):
                        bk = ((a + j * 4) // 4) % 64
                        if bk in bmap and bmap[bk] != a + j * 4:
                            bank64_conflicts[op] += 1
                        bmap[bk] = a + j * 4
            for l in al:
                a = int(w.v[vp[1], l]) + off
                assert 0 <= a and a + nbytes <= kinfo["lds"], f"LDS OOB store {a}"
                lds_mark(
                    w, "w", a, nbytes, b"".join(struct.pack("<I", int(w.v[dp[1] + j, l])) for j in range(nbytes // 4))
                )
                for j in range(nbytes // 4):
                    struct.pack_into("<I", lds, a + j * 4, int(w.v[dp[1] + j, l]))
            w.pending_ds.append((set(), []))
        elif op == "ds_bpermute_b32":
            dp = parse_reg_span(ops[0])
            ap = parse_reg_span(ops[1])
            sp = parse_reg_span(ops[2])
            check_v_read(w, [ap[1], sp[1]], check_wmma_dst=True)
            check_v_write(w, [dp[1]])
            src_vals = w.v[sp[1]].copy()
            writes = []
            for l in active_lanes(w):
                src_l = (int(w.v[ap[1], l]) >> 2) & 31
                writes.append((dp[1], l, int(src_vals[src_l])))
            w.pending_ds.append(({dp[1]}, writes))
        else:
            raise RuntimeError(f"Unhandled instruction +{w.pc:x}: {txt}")

        w.pc = next_pc

    steps = 0
    while any(not w.done for w in waves):
        progressed = False
        for w in waves:
            if not w.done and not w.at_barrier:
                step_wave(w)
                steps += 1
                progressed = True
        if not progressed:
            if all(w.at_barrier or w.done for w in waves):
                assert all(w.at_barrier for w in waves), "DIVERGENT BARRIER (some waves exited early!)"
                epoch[0] += 1
                for w in waves:
                    w.at_barrier = False
            else:
                raise RuntimeError("Deadlock")
        assert steps < max_steps, f"Max steps exceeded at pcs={[hex(w.pc) for w in waves]}"
    hazards = [e for w in waves for e in w.hazard_errors]
    if not kinfo.get("ignore_hazards"):
        assert not hazards, f"WMMA HAZARDS DETECTED: {hazards[:5]}"
    return {"steps": steps, "wmma": wmma_count, "tdm": tdm_count, "bank64_conflicts": bank64_conflicts}


def gu_pack_tp4_py(src_u8, sc_u8):
    # src_u8: [576, 2560], sc_u8: [576, 160]
    d_out = np.zeros(36 * 40 * 1024, dtype=np.uint8)
    s_out = np.zeros(36 * 40 * 64, dtype=np.uint8)
    for blk in range(36):
        for k in range(40):
            t = blk * 40 + k
            d = d_out[t * 1024 : (t + 1) * 1024]
            s = s_out[t * 64 : (t + 1) * 64]
            for r in range(16):
                row = blk * 16 + r
                p = src_u8[row, k * 64 : (k + 1) * 64]
                d[r * 16 : r * 16 + 16] = p[0:16]
                d[r * 16 + 512 : r * 16 + 528] = p[16:32]
                d[r * 16 + 256 : r * 16 + 272] = p[32:48]
                d[r * 16 + 768 : r * 16 + 784] = p[48:64]
                s[r * 4 : r * 4 + 4] = sc_u8[row, k * 4 : (k + 1) * 4]
    return d_out, s_out


def bf16_rne_f64(x):
    # exact F32 -> BF16 RNE
    u = f2u(np.float32(x))
    u = (u + 0x7FFF + ((u >> 16) & 1)) & 0xFFFF0000
    return float(u2f(u))


def fp64_golden_routed(X_u8, XS_u8, W1_raw, S1_raw, W3_raw, S3_raw, tok_ids, tok_w, n_toks, pad_k640=True):
    # Decode X[n_toks, 5120] and W1/W3[576, 5120] in float64
    X64 = np.zeros((n_toks, 5120), dtype=np.float64)
    for r in range(n_toks):
        t = tok_ids[r]
        vals = FP8_LUT[X_u8[t]].astype(np.float64)
        for g in range(160):
            vals[g * 32 : (g + 1) * 32] *= float(ue8m0_scale(XS_u8[t, g]))
        X64[r] = vals

    def dec_w(W_raw, S_raw):
        W64 = np.zeros((576, 5120), dtype=np.float64)
        lo = FP4_LUT[W_raw & 0xF].astype(np.float64)
        hi = FP4_LUT[(W_raw >> 4) & 0xF].astype(np.float64)
        W64[:, 0::2] = lo
        W64[:, 1::2] = hi
        for g in range(160):
            sc = np.array([float(ue8m0_scale(c)) for c in S_raw[:, g]], dtype=np.float64)[:, None]
            W64[:, g * 32 : (g + 1) * 32] *= sc
        return W64

    W1 = dec_w(W1_raw, S1_raw)
    W3 = dec_w(W3_raw, S3_raw)
    G = X64 @ W1.T
    U = X64 @ W3.T
    Y = np.zeros((n_toks, 576), dtype=np.float64)
    for r in range(n_toks):
        g = np.minimum(G[r], 10.0)
        u = np.clip(U[r], -10.0, 10.0)
        sig = 1.0 / (1.0 + np.exp(-g))
        y = g * sig * u * float(tok_w[r])
        for c in range(576):
            Y[r, c] = bf16_rne_f64(y[c])
    out_d = np.zeros((n_toks, 640), dtype=np.uint8)
    out_s = np.zeros((n_toks, 20), dtype=np.uint8)
    for r in range(n_toks):
        for grp in range(18):
            sl = Y[r, grp * 32 : (grp + 1) * 32]
            amax = float(np.max(np.abs(sl)))
            v = max(amax, 1e-4) / 448.0
            code = max(1, min(254, math.ceil(math.log2(v)) + 127))
            inv = math.ldexp(1.0, 127 - code)
            out_s[r, grp] = code
            for c in range(32):
                out_d[r, grp * 32 + c] = f32_to_fp8_byte(max(-448.0, min(448.0, sl[c] * inv)))
        if pad_k640:
            out_d[r, 576:640] = 0
            out_s[r, 18:20] = 127
    return Y, out_d, out_s


def fp64_golden_shared(X_u8, XS_u8, shW1, shS1, shW3, shS3, first_tok, n_toks, pad_k640=True):
    X64 = np.zeros((n_toks, 5120), dtype=np.float64)
    for r in range(n_toks):
        t = first_tok + r
        vals = FP8_LUT[X_u8[t]].astype(np.float64)
        for g in range(160):
            vals[g * 32 : (g + 1) * 32] *= float(ue8m0_scale(XS_u8[t, g]))
        X64[r] = vals

    def dec_sh(W_u8, S_u8):
        W64 = FP8_LUT[W_u8].astype(np.float64)
        for grp in range(18):
            for g in range(160):
                W64[grp * 32 : (grp + 1) * 32, g * 32 : (g + 1) * 32] *= float(ue8m0_scale(S_u8[grp, g]))
        return W64

    G = X64 @ dec_sh(shW1, shS1).T
    U = X64 @ dec_sh(shW3, shS3).T
    Y = np.zeros((n_toks, 576), dtype=np.float64)
    for r in range(n_toks):
        g = np.minimum(G[r], 10.0)
        u = np.clip(U[r], -10.0, 10.0)
        y = g / (1.0 + np.exp(-g)) * u
        for c in range(576):
            Y[r, c] = bf16_rne_f64(y[c])
    out_d = np.zeros((n_toks, 640), dtype=np.uint8)
    out_s = np.zeros((n_toks, 20), dtype=np.uint8)
    for r in range(n_toks):
        for grp in range(18):
            sl = Y[r, grp * 32 : (grp + 1) * 32]
            amax = float(np.max(np.abs(sl)))
            v = max(amax, 1e-4) / 448.0
            code = max(1, min(254, math.ceil(math.log2(v)) + 127))
            inv = math.ldexp(1.0, 127 - code)
            out_s[r, grp] = code
            for c in range(32):
                out_d[r, grp * 32 + c] = f32_to_fp8_byte(max(-448.0, min(448.0, sl[c] * inv)))
        if pad_k640:
            out_d[r, 576:640] = 0
            out_s[r, 18:20] = 127
    return Y, out_d, out_s


def dequant_mxfp8(d_u8, s_u8):
    n = d_u8.shape[0]
    out = np.zeros((n, 576), dtype=np.float64)
    for r in range(n):
        for grp in range(18):
            sc = float(ue8m0_scale(s_u8[r, grp]))
            out[r, grp * 32 : (grp + 1) * 32] = FP8_LUT[d_u8[r, grp * 32 : (grp + 1) * 32]].astype(np.float64) * sc
    return out


def pack_task(expert_id, n_toks, slot_id, tok_ids, tok_w):
    buf = bytearray(208)
    struct.pack_into("<IIII", buf, 0, expert_id, n_toks, slot_id, 0)
    for r in range(16):
        tid = tok_ids[r] if r < n_toks else tok_ids[0]
        tw = tok_w[r] if r < n_toks else 0.0
        struct.pack_into("<I", buf, 16 + r * 4, tid)
        struct.pack_into("<f", buf, 80 + r * 4, tw)
    return bytes(buf)


def pack_kargs(
    x, xs, w1, w1s, w3, w3s, tk, out, outs, T, exp_w, exp_s, flags, nt_ptr, sh_w1, sh_w1s, sh_w3, sh_w3s, sh_M
):
    buf = bytearray(160)
    struct.pack_into(
        "<QQQQQQQQQIIIIIIIIQ",
        buf,
        0,
        x,
        xs,
        w1,
        w1s,
        w3,
        w3s,
        tk,
        out,
        outs,
        T,
        5120,
        576,
        640,
        20,
        exp_w,
        exp_s,
        flags,
        nt_ptr,
    )
    struct.pack_into("<QQQQI", buf, 0x70, sh_w1, sh_w1s, sh_w3, sh_w3s, sh_M)
    return bytes(buf)
