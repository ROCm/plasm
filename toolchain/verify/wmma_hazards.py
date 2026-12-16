#!/usr/bin/env python3
"""Static gfx1250 WMMA co-execution hazard analyzer (SPG 4.6.12.1 / LLVM GCNHazardRecognizer.cpp).

Implements the exact gfx1250 rules from llvm/lib/Target/AMDGPU/GCNHazardRecognizer.cpp
(commit 110ee549001e, L1208-1238 & L2734-2953):
  - Wait states are counted ONLY in VALU instructions (v_*, including v_nop).
    SALU, s_nop, SMEM, VMEM, DS, TDM, and barriers count as 0 wait states.
  - Category 0 (latency 8): v_wmma_*_f16, v_wmma_*_bf16, v_wmma_*_16x16x128_{fp8,bf8},
    v_wmma_scale_*_f8f6f4 (not both FP4):
      WMMA -> dependent VALU: 4 VALU/v_nop
      WMMA -> dependent WMMA (D0 -> A1/B1): 5 VALU/v_nop
  - Category 6 (latency 4): v_wmma_*_16x16x64_{fp8,bf8},
    v_wmma_scale_*_f8f6f4 (both A and B are MATRIX_FMT_FP4):
      WMMA -> dependent VALU: 1 VALU/v_nop
      WMMA -> dependent WMMA (D0 -> A1/B1): 2 VALU/v_nop
  - Category 1 (latency 16): v_wmma_*_iu8:
      WMMA -> dependent VALU: 8 VALU/v_nop
      WMMA -> dependent WMMA (D0 -> A1/B1): 9 VALU/v_nop
  - Dependent VALU (hasWMMAToVALURegOverlap): any non-WMMA VALU that reads any VGPR in D0,
    or writes any VGPR in (D0 | A0 | B0 | C0).
  - Dependent WMMA (hasWMMAToWMMARegOverlap): any WMMA whose A1 or B1 overlaps D0.
"""
from __future__ import annotations

import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from amdgpu import wrap_amdgpu_elf

INST_RE = re.compile(r"^\s*([a-z0-9_]+)(?:\s+(.*?))?\s*//\s*([0-9A-Fa-f]+):\s*(.*)$")
VGPR_RANGE_RE = re.compile(r"\bv\[(\d+):(\d+)\]")
VGPR_SINGLE_RE = re.compile(r"\bv(\d+)\b")
BRANCH_TARGET_RE = re.compile(r"\b([0-9A-Fa-f]+)\s+<")
# Fallback for relative branch target printed by llvm-objdump: e.g. `s_cbranch_scc0 1234` or `0x...`
BRANCH_HEX_RE = re.compile(r"//\s*([0-9A-Fa-f]+):.*$")


@dataclass
class Insn:
    idx: int
    addr: int
    mnemonic: str
    operands: str
    raw_line: str
    is_valu: bool
    is_wmma: bool
    wmma_cat: int | None
    vdefs: frozenset[int]
    vuses: frozenset[int]
    wmma_d: frozenset[int] = frozenset()
    wmma_a: frozenset[int] = frozenset()
    wmma_b: frozenset[int] = frozenset()
    wmma_c: frozenset[int] = frozenset()
    branch_target: int | None = None
    is_uncond_branch: bool = False
    is_terminator: bool = False


def _parse_vregs(expr: str) -> set[int]:
    regs: set[int] = set()
    for m in VGPR_RANGE_RE.finditer(expr):
        a, b = int(m.group(1)), int(m.group(2))
        regs.update(range(a, b + 1))
    # Remove bracketed ranges before matching single vN
    stripped = VGPR_RANGE_RE.sub("", expr)
    for m in VGPR_SINGLE_RE.finditer(stripped):
        regs.add(int(m.group(1)))
    return regs


def _split_operands(ops: str) -> list[str]:
    """Split comma-separated AMDGPU operands respecting [...] brackets."""
    parts: list[str] = []
    cur: list[str] = []
    depth = 0
    for ch in ops:
        if ch == "[":
            depth += 1
        elif ch == "]":
            depth -= 1
        elif ch == "," and depth == 0:
            parts.append("".join(cur).strip())
            cur = []
            continue
        cur.append(ch)
    if cur:
        parts.append("".join(cur).strip())
    return parts


def _classify_wmma(mnemonic: str, operands: str) -> int:
    m = mnemonic.lower()
    ops = operands.lower()
    if "iu8" in m:
        return 1
    if "16x16x64_fp8" in m or "16x16x64_bf8" in m:
        return 6
    if "f8f6f4" in m:
        # Both A and B must be FP4 for Category 6 (latency 4); otherwise Category 0 (latency 8)
        a_fp4 = "matrix_a_fmt:matrix_fmt_fp4" in ops
        b_fp4 = "matrix_b_fmt:matrix_fmt_fp4" in ops
        return 6 if (a_fp4 and b_fp4) else 0
    # Default: bf16, f16, 16x16x128_fp8/bf8 -> Category 0 (latency 8)
    return 0


def parse_disasm(disasm: str) -> list[Insn]:
    insns: list[Insn] = []
    for line in disasm.splitlines():
        m = INST_RE.match(line)
        if not m:
            continue
        mnem = m.group(1).lower()
        ops = (m.group(2) or "").strip()
        addr = int(m.group(3), 16)
        is_valu = mnem.startswith("v_")
        is_wmma = mnem.startswith("v_wmma_") or mnem.startswith("v_swmmac_")
        vdefs: set[int] = set()
        vuses: set[int] = set()
        wmma_d: set[int] = set()
        wmma_a: set[int] = set()
        wmma_b: set[int] = set()
        wmma_c: set[int] = set()
        wmma_cat: int | None = None

        if is_wmma:
            wmma_cat = _classify_wmma(mnem, ops)
            parts = _split_operands(ops)
            if len(parts) >= 4:
                wmma_d = _parse_vregs(parts[0])
                wmma_a = _parse_vregs(parts[1])
                wmma_b = _parse_vregs(parts[2])
                wmma_c = _parse_vregs(parts[3])
                # Also include scale VGPRs if present (parts[4], parts[5]) in A/B/C read set
                for extra in parts[4:]:
                    # Strip modifier words like matrix_a_fmt:...
                    tok = extra.split()[0] if extra.split() else ""
                    wmma_c |= _parse_vregs(tok)
            vdefs = set(wmma_d)
            vuses = wmma_a | wmma_b | wmma_c
        elif is_valu:
            if mnem in ("v_nop", "v_nop_e32"):
                pass
            elif mnem.startswith("v_cmp_") or mnem.startswith("v_cmpx_"):
                # VOPC: writes vcc/exec/sdst, reads all VGPR operands
                parts = _split_operands(ops)
                for p in parts:
                    vuses |= _parse_vregs(p)
            elif mnem.startswith("v_readfirstlane") or mnem.startswith("v_readlane"):
                # Dest is SGPR, reads VGPR src0
                parts = _split_operands(ops)
                for p in parts[1:]:
                    vuses |= _parse_vregs(p)
            elif mnem.startswith("v_writelane"):
                parts = _split_operands(ops)
                if parts:
                    vdefs = _parse_vregs(parts[0])
                    vuses = set(vdefs)  # partial lane write preserves other lanes
                for p in parts[1:]:
                    vuses |= _parse_vregs(p)
            elif mnem.startswith("v_fmac_") or mnem.startswith("v_mac_") or mnem.startswith("v_dot"):
                # Dest is also read (accumulated)
                parts = _split_operands(ops)
                if parts:
                    vdefs = _parse_vregs(parts[0])
                    vuses |= vdefs
                for p in parts[1:]:
                    vuses |= _parse_vregs(p)
            elif mnem.startswith("v_dual_"):
                # Dual-issue VALU separated by ::
                for sub in ops.split("::"):
                    sub = sub.strip()
                    sp = sub.split(None, 1)
                    if len(sp) == 2:
                        ps = _split_operands(sp[1])
                        if ps:
                            vdefs |= _parse_vregs(ps[0])
                        for p in ps[1:]:
                            vuses |= _parse_vregs(p)
            else:
                parts = _split_operands(ops)
                if parts:
                    vdefs = _parse_vregs(parts[0])
                for p in parts[1:]:
                    vuses |= _parse_vregs(p)

        branch_target: int | None = None
        is_uncond = False
        is_term = mnem == "s_endpgm"
        if mnem == "s_branch" or mnem.startswith("s_cbranch_"):
            is_uncond = mnem == "s_branch"
            # llvm-objdump prints: `s_cbranch_scc0 1234 <kernel+0x...>` OR signed imm16 pc-rel
            # Check hex target in `<kernel+0xHEX>` first, or hex before `<`
            mt = re.search(r"<[^+]+\+0x([0-9a-fA-F]+)>", ops)
            if mt:
                branch_target = int(mt.group(1), 16)
            else:
                # Decode signed 16-bit simm from raw encoding word (first 32-bit hex after // addr:)
                ew = m.group(4).strip().split()[0]
                if len(ew) == 8:
                    word = int(ew, 16)
                    simm16 = word & 0xFFFF
                    if simm16 >= 0x8000:
                        simm16 -= 0x10000
                    branch_target = addr + 4 + simm16 * 4

        insns.append(
            Insn(
                idx=len(insns),
                addr=addr,
                mnemonic=mnem,
                operands=ops,
                raw_line=line.strip(),
                is_valu=is_valu,
                is_wmma=is_wmma,
                wmma_cat=wmma_cat,
                vdefs=frozenset(vdefs),
                vuses=frozenset(vuses),
                wmma_d=frozenset(wmma_d),
                wmma_a=frozenset(wmma_a),
                wmma_b=frozenset(wmma_b),
                wmma_c=frozenset(wmma_c),
                branch_target=branch_target,
                is_uncond_branch=is_uncond,
                is_terminator=is_term,
            )
        )
    return insns


VALU_WAIT = {0: 4, 1: 8, 6: 1}
WMMA_WAIT = {0: 5, 1: 9, 6: 2}


def check_wmma_hazards(disasm: str) -> list[str]:
    """Return a list of gfx1250 WMMA co-execution hazard violation descriptions."""
    insns = parse_disasm(disasm)
    addr_to_idx = {ins.addr: ins.idx for ins in insns}
    violations: list[str] = []
    seen_pairs: set[tuple[int, int]] = set()

    for w in insns:
        if not w.is_wmma or w.wmma_cat is None:
            continue
        req_valu = VALU_WAIT[w.wmma_cat]
        req_wmma = WMMA_WAIT[w.wmma_cat]
        max_w = max(req_valu, req_wmma)
        wmma_all_regs = w.wmma_d | w.wmma_a | w.wmma_b | w.wmma_c

        # Forward BFS over CFG tracking (insn_idx, valu_dist_since_wmma)
        # Keep minimum valu_dist visited per insn_idx to avoid exponential blowup while
        # guaranteeing we find the shortest (worst-case) VALU path.
        best_dist: dict[int, int] = {}
        stack: list[tuple[int, int]] = []

        def enqueue_succs(cur_idx: int, dist: int):
            cur = insns[cur_idx]
            if cur.is_terminator:
                return
            succs: list[int] = []
            if cur.branch_target is not None and cur.branch_target in addr_to_idx:
                succs.append(addr_to_idx[cur.branch_target])
            if not cur.is_uncond_branch and cur_idx + 1 < len(insns):
                succs.append(cur_idx + 1)
            for nxt in succs:
                if dist < max_w and (nxt not in best_dist or dist < best_dist[nxt]):
                    best_dist[nxt] = dist
                    stack.append((nxt, dist))

        enqueue_succs(w.idx, 0)
        while stack:
            cur_idx, dist = stack.pop()
            if dist > best_dist.get(cur_idx, max_w):
                continue
            cur = insns[cur_idx]
            if cur.is_wmma:
                # WMMA -> WMMA: hazard iff cur.A1 or cur.B1 overlaps w.D0
                if dist < req_wmma and ((cur.wmma_a & w.wmma_d) or (cur.wmma_b & w.wmma_d)):
                    pair = (w.idx, cur.idx)
                    if pair not in seen_pairs:
                        seen_pairs.add(pair)
                        ov = sorted((cur.wmma_a | cur.wmma_b) & w.wmma_d)
                        violations.append(
                            f"0x{w.addr:x} ({w.mnemonic}) -> 0x{cur.addr:x} ({cur.mnemonic}): "
                            f"WMMA->WMMA D->A/B overlap v{ov} at VALU dist={dist} < required {req_wmma}"
                        )
            elif cur.is_valu:
                # WMMA -> VALU: hazard iff cur reads D0 (RAW) or writes D0/A0/B0/C0 (WAR/WAW)
                raw = cur.vuses & w.wmma_d
                war_waw = cur.vdefs & wmma_all_regs
                if dist < req_valu and (raw or war_waw):
                    pair = (w.idx, cur.idx)
                    if pair not in seen_pairs:
                        seen_pairs.add(pair)
                        kind = []
                        if raw:
                            kind.append(f"RAW v{sorted(raw)}")
                        if war_waw:
                            kind.append(f"WAR/WAW v{sorted(war_waw)}")
                        violations.append(
                            f"0x{w.addr:x} ({w.mnemonic}) -> 0x{cur.addr:x} ({cur.mnemonic} {cur.operands}): "
                            f"WMMA->VALU {'+'.join(kind)} at VALU dist={dist} < required {req_valu}"
                        )
            next_dist = dist + (1 if cur.is_valu else 0)
            if next_dist < max_w:
                enqueue_succs(cur_idx, next_dist)

    return violations


def disasm_bin(bin_path: Path, skip_desc: int = 256, objdump: str = "/opt/rocm/llvm/bin/llvm-objdump") -> str:
    raw = bin_path.read_bytes()
    code = raw[skip_desc:]
    with tempfile.NamedTemporaryFile(suffix=".o", delete=False) as tf:
        tf.write(wrap_amdgpu_elf(code, bin_path.stem, "gfx1250"))
        tmp = Path(tf.name)
    try:
        return subprocess.check_output([objdump, "-d", "--mcpu=gfx1250", str(tmp)], text=True)
    finally:
        tmp.unlink(missing_ok=True)


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        p = Path(arg)
        d = disasm_bin(p)
        vs = check_wmma_hazards(d)
        if vs:
            print(f"HAZARD FAIL: {p} ({len(vs)} violation(s))")
            for v in vs[:10]:
                print("  ", v)
            if len(vs) > 10:
                print(f"   ... ({len(vs)-10} more)")
        else:
            print(f"HAZARD PASS: {p}")
