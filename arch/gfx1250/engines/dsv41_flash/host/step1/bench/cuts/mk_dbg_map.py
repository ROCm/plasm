# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Map a debug build to a matching scheduled kernel for offline TP8 diagnostics."""

import argparse
import difflib
import re
from pathlib import Path

import co2s
import lines


def split_bbs(insts):
    """Split disasm list [(off, text, words)] into basic blocks (lists of indices)."""
    n = len(insts)
    at = {x[0]: i for i, x in enumerate(insts)}
    leaders = {0}
    for i, (a, t, w) in enumerate(insts):
        op = t.split()[0]
        nx = a + 4 * len(w)
        if op in ("s_endpgm", "s_code_end"):
            if i + 1 < n:
                leaders.add(i + 1)
        elif op == "s_branch" or op.startswith("s_cbranch"):
            d = w[0] & 0xFFFF
            d -= (d & 0x8000) << 1
            tgt = nx + 4 * d
            if tgt in at:
                leaders.add(at[tgt])
            if i + 1 < n:
                leaders.add(i + 1)
        elif op == "s_set_pc_i64":
            p = insts[i - 3 : i]
            if len(p) == 3 and p[0][1].startswith("s_get_pc_i64"):
                d = p[1][2][1] | (p[2][2][1] << 32)
                d -= (d >> 63) << 64
                tgt = p[0][0] + 4 + d
                if tgt in at:
                    leaders.add(at[tgt])
            if i + 1 < n:
                leaders.add(i + 1)
    L = sorted(leaders)
    bbs = []
    for idx, s in enumerate(L):
        e = L[idx + 1] if idx + 1 < len(L) else n
        bbs.append(list(range(s, e)))
    return bbs


def norm_insn(t: str) -> str:
    op = t.split()[0]
    if op == "s_branch" or op.startswith("s_cbranch"):
        return op
    return t


def align_chains(orig_insts, dbg_insts, dbg_chains):
    """Align DWARF inline chains from un-rescheduled dbg_hsaco onto rescheduled orig_hsaco."""
    o_end = next((i for i, x in enumerate(orig_insts) if x[1] == "s_code_end"), len(orig_insts))
    d_end = next((i for i, x in enumerate(dbg_insts) if x[1] == "s_code_end"), len(dbg_insts))
    obbs = split_bbs(orig_insts[:o_end])
    dbbs = split_bbs(dbg_insts[:d_end])
    out = [""] * len(orig_insts)
    exact_bbs = 0
    if len(obbs) == len(dbbs):
        for ob, db in zip(obbs, dbbs):
            if len(ob) == len(db):
                exact_bbs += 1
                for oi, di in zip(ob, db):
                    out[oi] = dbg_chains[di]
            else:
                ot = [norm_insn(orig_insts[i][1]) for i in ob]
                dt = [norm_insn(dbg_insts[i][1]) for i in db]
                sm = difflib.SequenceMatcher(None, ot, dt, autojunk=False)
                mapped = {}
                for a, b, sz in sm.get_matching_blocks():
                    for k in range(sz):
                        mapped[a + k] = db[b + k]
                last_di = db[0]
                for idx_o, oi in enumerate(ob):
                    if idx_o in mapped:
                        last_di = mapped[idx_o]
                    out[oi] = dbg_chains[last_di]
    else:
        # Fallback: global SequenceMatcher on normalized op+text
        ot = [norm_insn(orig_insts[i][1]) for i in range(o_end)]
        dt = [norm_insn(dbg_insts[i][1]) for i in range(d_end)]
        sm = difflib.SequenceMatcher(None, ot, dt, autojunk=False)
        mapped = {}
        for a, b, sz in sm.get_matching_blocks():
            for k in range(sz):
                mapped[a + k] = b + k
        last_di = 0
        for oi in range(o_end):
            if oi in mapped:
                last_di = mapped[oi]
            out[oi] = dbg_chains[last_di]
    return out, len(obbs), len(dbbs), exact_bbs


def main():
    if not __debug__:
        raise RuntimeError("map validation requires Python assertions")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag", help="target_r0 through draft_r7")
    parser.add_argument("src_dir", type=Path)
    parser.add_argument("debug", type=Path, help="DWARF mirror before rescheduling")
    parser.add_argument("scheduled", type=Path, help="mirror stripped and rescheduled like orig")
    args = parser.parse_args()
    tag, src_dir = args.tag, args.src_dir
    if not re.fullmatch(r"(target|draft)_r[0-7]", tag):
        parser.error("expected target_rN or draft_rN")
    raw_dbg_hsaco, resched_hsaco = args.debug, args.scheduled
    ROOT = Path.cwd()
    (ROOT / "asm").mkdir(exist_ok=True)
    orig_path = ROOT / "orig" / f"{tag}.hsaco"
    orig_b = orig_path.read_bytes()
    v4_b = resched_hsaco.read_bytes()
    orig_s = co2s.sections(orig_b)
    v4_s = co2s.sections(v4_b)
    assert orig_s[".rodata"]["data"] == v4_s[".rodata"]["data"], f"{tag}: .rodata DIFFERS from orig!"
    orig_base = orig_s[".text"]["addr"]
    orig_insts = co2s.disasm(str(orig_path), orig_base)
    v4_insts = co2s.disasm(str(resched_hsaco), v4_s[".text"]["addr"])
    assert len(orig_insts) == len(v4_insts), f"{tag}: insn count {len(orig_insts)} != {len(v4_insts)}"
    op_diffs = [
        i for i, (x, y) in enumerate(zip(orig_insts, v4_insts)) if x[0] != y[0] or x[1].split()[0] != y[1].split()[0]
    ]
    assert not op_diffs, f"{tag}: addr/opcode diffs at {op_diffs[:5]}"
    byte_diffs = sum(1 for x, y in zip(orig_insts, v4_insts) if x[2] != y[2])

    # Extract full DWARF inline source chains from raw_dbg_hsaco and align onto orig/
    O_dbg = lines.chains(str(raw_dbg_hsaco))
    F = lines.Fun(str(src_dir))
    dbg_chains = [" < ".join(f"{x[0][:-3]}.{F(*x)}:{x[1]}" for x in ch if x[1]) for _, _, ch in O_dbg]

    dbg_b = raw_dbg_hsaco.read_bytes()
    dbg_s = co2s.sections(dbg_b)
    dbg_insts = co2s.disasm(str(raw_dbg_hsaco), dbg_s[".text"]["addr"])

    mapped_chains, _n_ob, _n_db, _exact_bb = align_chains(orig_insts, dbg_insts, dbg_chains)
    map_path = ROOT / "asm" / f"{tag}.map"
    with open(map_path, "w") as f:
        f.writelines(f"{a + orig_base:06x}\t{t}\t{ch}\n" for (a, t, _), ch in zip(orig_insts, mapped_chains))
    non_empty = sum(1 for ch in mapped_chains if ch)
    print(
        tag,
        "mapped",
        non_empty,
        "of",
        len(mapped_chains),
        "instructions,",
        byte_diffs,
        "operand differences from scheduled mirror",
    )


if __name__ == "__main__":
    main()
