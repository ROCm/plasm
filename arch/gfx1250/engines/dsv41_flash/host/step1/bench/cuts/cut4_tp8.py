# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Cut a production TP8 object at exact program points, with goto/nop/draft support.
Kept code retains identical instruction bytes and addresses (or 256-byte aligned shifts after
conditional cuts); removed code becomes s_code_end filler; at every cut all waves jump via
s[102:103] to a clean exit stub that drains waits, synchronizes all 16 waves, restores the
exit's live registers dynamically per rank, and runs the ORIGINAL kernel exit at its original address."""

from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import co2s
from cfg import Cfg
from spine import pending

SR = re.compile(r"s_cselect|s_cbranch_scc|s_cmov|s_add_co_ci|s_sub_co_ci|s_addc|s_subb")
SW = re.compile(
    r"s_(cmpk?_|bitcmp|and_|or_|xor_|not_|nand|nor_|xnor|andn2|orn2|lshl_b|lshr_b|ashr_i|bfe_|"
    r"add_co_[iu]32|sub_co_[iu]32|addk_co|min_|max_|abs|bcnt|lshl\d_add|wqm|quadmask|\w*saveexec)"
)


def scc_live(c: Cfg, k: int) -> bool:
    st = [k]
    seen = set()
    while st:
        k = st.pop()
        if k in seen:
            continue
        seen.add(k)
        t = c.I[k][1]
        if SR.match(t):
            return True
        if SW.match(t) and not re.match(r"s_add_nc|s_sub_nc", t):
            continue
        st += c.succ[k]
    return False


def make(
    n: str,
    cuts,
    out: str,
    ex: dict,
    bound=None,
    aim=(),
    goto=(),
    nop=(),
    title: str = "",
    c: Cfg | None = None,
    drain: bool = True,
    part: str = "target",
):
    c = c or Cfg(n)
    base = c.base
    X = ex["X"]
    gate_end = ex["endpgms"][1]
    LAYER = ex["layer_reg"]
    BOUND_REG = ex["bound_reg"]
    BOUND_VAL = ex.get("bound_val", 40 if part == "target" else 43)
    BOUND = f"s_cmp_lg_u32 {BOUND_REG}, {BOUND_VAL}"

    if part == "target":
        stubt = [
            "s_mov_b32 exec_lo, -1",
            "s_wait_storecnt 0x0",
            "s_wait_loadcnt 0x0",
            "s_wait_dscnt 0x0",
            "s_wait_asynccnt 0x0",
            "s_wait_tensorcnt 0x0",
            "s_wait_kmcnt 0x0",
            "s_barrier_signal -1",
            "s_barrier_wait 0xffff",
            f"v_mov_b32_e32 {ex['v_t']}, v0",
            f"s_mov_b32 {ex['s_b']}, {ex['s_rot']}",
            f"v_readlane_b32 {ex['s_m']}, {ex['m_vreg']}, {ex['m_lane']}",
            f"s_load_b64 {ex['cyc_pair']}, {ex['fp_pair']}, 0x138 nv",
            "s_wait_kmcnt 0x0",
        ]
    else:
        # Draft normal exit uses v0 (never clobbered), s_rot (never clobbered), and v255[1..5] (never clobbered)
        stubt = [
            "s_mov_b32 exec_lo, -1",
            "s_wait_storecnt 0x0",
            "s_wait_loadcnt 0x0",
            "s_wait_dscnt 0x0",
            "s_wait_asynccnt 0x0",
            "s_wait_tensorcnt 0x0",
            "s_wait_kmcnt 0x0",
            "s_barrier_signal -1",
            "s_barrier_wait 0xffff",
        ]
    if not drain:
        stubt.remove("s_wait_storecnt 0x0")
    STUBN = sum(8 if x.startswith(("v_readlane_b32", "s_load_b64")) else 4 for x in stubt)

    T, L = co2s.convert([[a - base, t, w] for a, t, w in c.I])
    L = {a + base for a in L}
    jump = {c.at[a] for a, l in cuts if l is None}
    cond = {c.at[a]: l for a, l in cuts if l is not None}
    P = pending(c, 0)
    ch = []
    for k in list(jump) + list(cond):
        assert not P.get(k), (n, title, "barrier signalled but not waited for", hex(c.I[k][0]), P[k])
    for k in cond:
        assert not scc_live(c, k), (n, title, "SCC live at conditional cut", hex(c.I[k][0]), c.I[k][1])

    old = c.succ
    c.succ = [[] if k in jump else o for k, o in enumerate(old)]
    for a in aim:
        k = c.at[a]
        assert c.I[k][1].startswith("s_cbranch"), (n, title, hex(a), c.I[k][1])
        T[k] = c.I[k][1].split()[0] + " .L_stub"
        c.succ[k] = [k + 1]
        ch.append({"at": hex(a), "added": 0, "changed": 1, "bytes": 4, "kind": "branch re-aimed to exit"})
    for a, g in goto:
        k = c.at[a]
        assert g in L, (n, title, "goto target missing label", hex(g))
        n4 = len(c.I[k][2])
        T[k] = "\n    ".join([f"s_branch .L_{g - base:05x}"] + ["s_nop 0"] * (n4 - 1))
        c.succ[k] = [c.at[g]]
        ch.append(
            {"at": hex(a), "added": 0, "changed": 1, "bytes": 4 * n4, "kind": f"branch over removed part to {g:#x}"}
        )
    for a in nop:
        k = c.at[a]
        n4 = len(c.I[k][2])
        T[k] = "\n    ".join(["s_nop 0"] * n4)
        c.succ[k] = [k + 1]
        ch.append({"at": hex(a), "added": 0, "changed": 1, "bytes": 4 * n4, "kind": "removed: s_nop"})

    keep = c.reach([0]) - jump
    stub = c.reach([X])
    assert not (keep & stub), (n, title, "normal exit reachable without hitting a cut")
    c.succ = old
    for k in cond:
        assert k in keep, (n, title, "conditional cut not in reachable kept code!", hex(c.I[k][0]))
    ends_in_keep = [k for k in keep if c.I[k][1] == "s_endpgm"]
    assert ends_in_keep == [gate_end], (
        n,
        title,
        "unexpected s_endpgm in keep:",
        [hex(c.I[k][0]) for k in ends_in_keep],
    )
    keep |= stub

    if bound:
        kb, nl = bound
        if isinstance(kb, tuple):
            kb, breg, bval = kb
            bstr = f"s_cmp_lg_u32 {breg}, {bval}"
        else:
            breg, bval, bstr = BOUND_REG, BOUND_VAL, BOUND
        assert T[kb] == bstr and kb in keep, (n, title, T[kb], bstr, kb in keep)
        T[kb] = f"s_cmp_lg_u32 {breg}, {nl}"
        ch.append({"at": hex(c.I[kb][0]), "added": 0, "changed": 1, "bytes": 4, "kind": f"loop bound {bval} -> {nl}"})

    jmp = [
        "s_get_pc_i64 s[102:103]",
        ".Lp{0}:",
        "s_add_co_u32 s102, s102, (.L_stub-.Lp{0})&0xffffffff",
        "s_add_co_ci_u32 s103, s103, (.L_stub-.Lp{0})>>32",
        "s_set_pc_i64 s[102:103]",
    ]
    ind = lambda v, k: [("" if x.endswith(":") else "    ") + x.format(k) for x in v]

    gap = []
    q = 0
    while q < len(c.I):
        if q in keep or c.I[q][1] == "s_code_end":
            q += 1
            continue
        j = q
        while j not in keep and c.I[j][1] != "s_code_end" and (j == q or j not in jump):
            j += 1
        gap.append((q, j))
        q = j
    room = lambda g: c.I[g[1]][0] - c.I[g[0]][0] - (24 if g[0] in jump else 0)
    SX = X
    hop = 0
    tail_stub = False
    if not any(j == X and room((q, j)) >= STUBN for q, j in gap):
        cands = [j for q, j in gap if j < X and room((q, j)) >= STUBN + 4 and j not in jump]
        if cands:
            SX = cands[-1]
        else:
            tail_stub = True
            SX = -1
        hop = 4
        stubt = stubt + ["s_branch .L_exit"]
        STUBN += 4

    N = len(c.I)
    end = next(k for k in range(N) if c.I[k][1] == "s_code_end")
    size = c.I[-1][0] + 4
    o = []
    cur = base
    off = 0
    seg = []
    k = 0
    gone = 0

    def pad(to, w, why):
        nonlocal cur
        assert to >= cur and (to - cur) % 4 == 0, (n, title, hex(to), hex(cur))
        if to > cur:
            o.append(f"    .fill {(to - cur) // 4}, 4, {w}    // {why}")
            cur = to

    while k < end:
        a, t, w = c.I[k]
        if k in jump:
            if a in L:
                o.append(f".L_{a - base:05x}:")
            o.append(f"    // CUT at {a:#x}: {c.co(k)}")
            o += ind(jmp, k)
            cur += 24
            ch.append({"at": hex(a), "added": 4, "bytes": 24, "kind": "jump to exit"})
        if k not in keep:
            j = k
            while j < end and j not in keep and (j == k or j not in jump):
                j += 1
            b = c.I[j][0]
            gone += b - a
            to = b - (STUBN if j == SX else 0)
            off = 0 if to >= cur else off
            while to + off < cur:
                off += 256
            pad(to + off, "0xbf9f0000", "removed code")
            if j == SX:
                o.append(".L_stub:")
                o += ["    " + x for x in stubt]
                cur += STUBN
                ch.append(
                    {
                        "at": hex(cur - STUBN),
                        "added": len(stubt),
                        "bytes": STUBN,
                        "kind": "exit stub: drain + bar_all + reg restore",
                    }
                )
            k = j
            continue
        if t == "s_nop 0" and cur != a + off:
            j = k
            while j < end and c.I[j][1] == "s_nop 0" and (j == k or c.I[j][0] not in L):
                j += 1
            b = c.I[j][0]
            if b % 256 == 0:
                if a in L:
                    o.append(f".L_{a - base:05x}:")
                off = 0 if b >= cur else off
                while b + off < cur:
                    off += 256
                pad(b + off, "0xbf800000", "s_nop alignment")
                k = j
                continue
        if a in L:
            o.append(f".L_{a - base:05x}:")
        if hop and k == X:
            o.append(".L_exit:")
        if k in cond:
            o.append(f"    // CUT in layer {cond[k]} at {a:#x}: {c.co(k)}")
            o += [f"    s_cmp_lg_u32 {LAYER}, {cond[k]}", f"    s_cbranch_scc1 .Ls{k}"] + ind(jmp, k) + [f".Ls{k}:"]
            cur += 32
            ch.append({"at": hex(a), "added": 6, "bytes": 32, "kind": f"jump to exit in layer {cond[k]}"})
        if seg and seg[-1][1] == a and seg[-1][2] + seg[-1][1] - seg[-1][0] == cur:
            seg[-1][1] = a + 4 * len(w)
        else:
            seg.append([a, a + 4 * len(w), cur])
        o.append("    " + T[k])
        cur += 4 * len(w)
        k += 1

    if tail_stub:
        o.append(".L_stub:")
        o += ["    " + x for x in stubt]
        cur += STUBN
        ch.append(
            {
                "at": hex(cur - STUBN),
                "added": len(stubt),
                "bytes": STUBN,
                "kind": "exit stub in tail padding: drain + bar_all + hop",
            }
        )
    pad(max(size, cur + 4 * (N - end) - (cur - c.I[end][0] if off == 0 else 0)), "0xbf9f0000", "original padding")
    src = Path(f"asm/{n}.s").read_text().splitlines()
    h = src.index("body_0:")
    e = src.index(".L_end:")
    f = next(i for i in range(e, len(src)) if src[i].strip() == ".rodata")
    txt = (
        [
            "// Copyright (C) 2026 Advanced Micro Devices, Inc. All rights reserved.",
            "// SPDX-License-Identifier: MIT",
            f"// TEST ONLY. {title}: cut from production object {n}. Never use in a server.",
        ]
        + src[1 : h + 1]
        + o
        + [".L_end:", "    .size body_0, .L_end-body_0", ""]
        + src[f:]
    )
    Path(out + ".s").write_text("\n".join(txt) + "\n")
    r = co2s.assemble(out + ".s", out + ".hsaco")
    assert r.returncode == 0, f"{out}: assemble failed:\n{r.stderr[:3000]}"
    return {
        "name": Path(out).name,
        "source": n,
        "cuts": [(hex(a), l) for a, l in cuts],
        "removed_bytes": gone,
        "changes": ch,
        "segments": [[hex(x) for x in s] for s in seg],
    }
