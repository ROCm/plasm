# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Instrument TP8 gate+p2z target and STOP draft with 30 per-CTA raw clock stamp sites.

Zero new barriers, zero new waits, spare buffer recv[rank] + STOP_OFF + 65536 (32 KiB: 32 sites x 256 CTAs x 4 B).
All L10/L24 sites are guarded by hx.unlikely((Ly == 10/24) & (t == 0)) so hot-path codegen, VGPRs, scratch=0,
and all 9/9 run_resched_tp8_v4.py passes stay intact.
"""

from __future__ import annotations

import argparse
import difflib
import shutil
from pathlib import Path


def once(text: str, needle: str, repl: str, label: str = "") -> str:
    n = text.count(needle)
    assert n == 1, f"{label or needle[:60]}: expected 1 match, got {n}"
    return text.replace(needle, repl, 1)


def make_diff(base_dir: Path, mod_dir: Path, out_diff: Path) -> None:
    chunks = []
    for p in sorted(mod_dir.glob("*.py")):
        b = base_dir / p.name
        old = b.read_text().splitlines(keepends=True) if b.exists() else []
        new = p.read_text().splitlines(keepends=True)
        if old != new:
            chunks.extend(difflib.unified_diff(old, new, fromfile=f"a/{p.name}", tofile=f"b/{p.name}"))
    out_diff.write_text("".join(chunks))


def instrument_target() -> None:
    shutil.copytree(TARGET_BASE, TARGET_OUT)

    # ---- 1. step.py: STAMP_PAD, stamp_if helper, Entry/L10/L24 sites ----
    sp = TARGET_OUT / "step.py"
    s = sp.read_text()

    s = once(
        s,
        "EX1_STAMP_PAD = 12288 # (Item 1 / §2.1) layer 0 EX1 completion stamps (256 CTAs x 4 B, indexed by block_idx.x)\n",
        "EX1_STAMP_PAD = 12288 # (Item 1 / §2.1) layer 0 EX1 completion stamps (256 CTAs x 4 B, indexed by block_idx.x)\n"
        "STAMP_PAD = 65536     # (stamp1229) 32 sites x 256 CTAs x 4 B = 32 KiB spare region inside 52 MiB recv\n",
        "step:STAMP_PAD",
    )

    s = once(
        s,
        "def _atab_once(fp, name):\n"
        '    """(Item 1) Non-CSE pointer load from ATAB (cold/entry-only): prevents LLVM from hoisting/keeping recv bases live across body."""\n'
        '    return hx.gload(fp + i64((len(FPTRS) + ATAB.index(name)) * 8), fx.Int64, scope="agent")\n',
        "def _atab_once(fp, name):\n"
        '    """(Item 1) Non-CSE pointer load from ATAB (cold/entry-only): prevents LLVM from hoisting/keeping recv bases live across body."""\n'
        '    return hx.gload(fp + i64((len(FPTRS) + ATAB.index(name)) * 8), fx.Int64, scope="agent")\n\n\n'
        "@ASTRewriter.transform\n"
        "def stamp_if(cond, fp, rank, b, site):\n"
        "    if hx.unlikely(cond):\n"
        '        hx.gstore(_atab_once(fp, f"recv{rank}") + i64(STOP_OFF + STAMP_PAD + site * 1024) + i64(b) * 4,\n'
        "                  fx.Int32(hx.clock()))\n",
        "step:stamp_if",
    )

    # Entry site 0: entry_front done (b < 96)
    s = once(
        s,
        "                    if b < FS.FRONT_CTAS:\n"
        "                        entry_front(fp, sm, b, TENTRY_ROW, FS.NE, FS.TOPK, last=True)   # (v2) R -> aRout for layer 0's column owners\n",
        "                    if b < FS.FRONT_CTAS:\n"
        "                        entry_front(fp, sm, b, TENTRY_ROW, FS.NE, FS.TOPK, last=True)   # (v2) R -> aRout for layer 0's column owners\n"
        "                        stamp_if(t == 0, fp, rank, b, 0)\n",
        "step:ENT_FRONT_DONE",
    )

    # Entry sites 1 & 2: engram slot 0 done (bb < TPL=50) and slot 1 done (50 <= bb < 100)
    s = once(
        s,
        "                        ES.stage_engkv_ent(ckv, FS.FRONT_CTAS, CTAS - FS.FRONT_CTAS, ES.ED_ENT, SL)\n"
        "                        hx.wait_storecnt0()\n",
        "                        ES.stage_engkv_ent(ckv, FS.FRONT_CTAS, CTAS - FS.FRONT_CTAS, ES.ED_ENT, SL)\n"
        "                        hx.wait_storecnt0()\n"
        "                        _eb = b - fx.Int32(FS.FRONT_CTAS)\n"
        "                        _etpl = fx.Int32(ES.ENT * ES.KS_ENT // 8)\n"
        "                        stamp_if((te == 0) & (_eb >= 0) & (_eb < _etpl), fp, rank, b, 1)\n"
        "                        stamp_if((te == 0) & (_eb >= _etpl) & (_eb < fx.Int32(ES.NSLOT) * _etpl), fp, rank, b, 2)\n",
        "step:ENT_ENG_DONE",
    )

    # Helper closures inside layer_part for L10 and L24 (zero live regs; expanded at call sites)
    s = once(
        s,
        "    def lfl(bit):                  # lflags bit test (re-read at each use: not live across the layer)\n"
        '        return (ltab(fp, Ly, "lflags")() & fx.Int64(bit)) != fx.Int64(0)\n',
        "    def lfl(bit):                  # lflags bit test (re-read at each use: not live across the layer)\n"
        '        return (ltab(fp, Ly, "lflags")() & fx.Int64(bit)) != fx.Int64(0)\n\n'
        "    def st_l10(site, t_=None, b_=None):\n"
        "        if fx.const_expr(not DRS):\n"
        "            S.stamp_if((Ly == fx.Int32(10)) & ((t if t_ is None else t_) == 0), fp, rank, b if b_ is None else b_, site)\n\n"
        "    def st_l24(site, t_=None, b_=None):\n"
        "        if fx.const_expr(not DRS):\n"
        "            S.stamp_if((Ly == fx.Int32(24)) & ((t if t_ is None else t_) == 0), fp, rank, b if b_ is None else b_, site)\n",
        "step:st_l10_l24",
    )

    # L10 site 3: end of wqkv (56 producers) passed into stage_A
    s = once(
        s,
        "    stage_A(cwith(c, newA=newA, **pub, **v3a, apflag=apfl, aptag=aptg, attpost=lc + i64(ATT_POST), part2=plog(P2A), p2z=plog(P2ZA),\n"
        '                  x1a=plog(X1A), anw=ltab(fp, Lp, "anw")(), norm_eps=D.RMS_EPS, axn=fptr(fp, "axn")))\n',
        "    stage_A(cwith(c, newA=newA, **pub, **v3a, apflag=apfl, aptag=aptg, attpost=lc + i64(ATT_POST), part2=plog(P2A), p2z=plog(P2ZA),\n"
        '                  x1a=plog(X1A), anw=ltab(fp, Lp, "anw")(), norm_eps=D.RMS_EPS, axn=fptr(fp, "axn"), st_l10=st_l10))\n',
        "step:stage_A",
    )

    # L10 sites 4, 5 (inside stage_C around a2_gather) and site 6 (wqb done right after stage_C)
    s = once(
        s,
        "    stage_C(cwith(c, **v3a, preC=preC))\n",
        "    stage_C(cwith(c, **v3a, preC=preC, st_l10=st_l10))\n    st_l10(6)\n",
        "step:stage_C",
    )

    # L24 site 20 (rx front after select_ma_prep)
    s = once(
        s,
        "                        TK.select_ma_prep(cs_, (nmp_rx > fx.Int32(TK.MC_G_MIN_N)).select(fx.Int32(TK.MC_G), fx.Int32(TK.MC_G_SHORT)),\n"
        '                                          fptr(fp, "mchist") + i64(MA_KB) + i64((Ly >> 2) & 3) * TK.MA_KEEP)\n',
        "                        TK.select_ma_prep(cs_, (nmp_rx > fx.Int32(TK.MC_G_MIN_N)).select(fx.Int32(TK.MC_G), fx.Int32(TK.MC_G_SHORT)),\n"
        '                                          fptr(fp, "mchist") + i64(MA_KB) + i64((Ly >> 2) & 3) * TK.MA_KEEP)\n'
        "                        st_l24(20)\n",
        "step:L24_RX_FRONT",
    )

    # L24 sites 21, 22 (inside stage_score_rx_local)
    s = once(
        s,
        "                            SC.stage_score_rx_local(cs_, rx_g_)\n",
        "                            SC.stage_score_rx_local(cwith(cs_, st_l24=st_l24), rx_g_)\n",
        "step:L24_SCORE",
    )

    # L24 sites 23, 24 (inside select_ma) and site 25 (fallback select_mc if mdone == 0)
    s = once(
        s,
        "                        if isrx:\n"
        '                            mdone = TK.select_ma(cwith(cs_, ts=None, rx_lds=cs_["ifp4"]), mh + i64(Ly) * TK.MC_LAYER,\n',
        "                        if isrx:\n"
        '                            mdone = TK.select_ma(cwith(cs_, ts=None, rx_lds=cs_["ifp4"], st_l24=st_l24), mh + i64(Ly) * TK.MC_LAYER,\n',
        "step:L24_SELECT_MA",
    )
    s = once(
        s,
        "                                         oc=mh + i64(MC_OC_SLOT) * TK.MC_LAYER)\n                    else:\n",
        "                                         oc=mh + i64(MC_OC_SLOT) * TK.MC_LAYER)\n"
        "                            st_l24(25)\n"
        "                    else:\n",
        "step:L24_SELECT_FALLBACK",
    )

    # L24 site 26 (picks visible inside stage_D) and L10 site 7 (attention done on b < DCT)
    s = once(
        s,
        "        cD = cwith(c, **v3f, **v3a, dpre=1)\n",
        "        cD = cwith(c, **v3f, **v3a, dpre=1, st_l24=st_l24)\n",
        "step:stage_D_cD",
    )
    s = once(
        s,
        "        stage_D(cD)\n",
        "        stage_D(cD)\n        if b < DCT:\n            st_l10(7)\n",
        "step:L10_ATTN_DONE",
    )

    # L10 site 8: mix1 done (group 191)
    s = once(
        s,
        "                                  cnt3=lc + i64(AMIX_L1), done=lc + i64(ASINK)))\n",
        "                                  cnt3=lc + i64(AMIX_L1), done=lc + i64(ASINK)))\n"
        "                st_l10(8, tqa)\n",
        "step:L10_MIX1_DONE",
    )

    # L10 site 9: wo_b done (160)
    s = once(
        s,
        "    AS.stage_F3(cwith(c, **v3f, NEF=AS.NWOA // 32))\n",
        "    AS.stage_F3(cwith(c, **v3f, NEF=AS.NWOA // 32))\n    if b < FS.NOWN:\n        st_l10(9)\n",
        "step:L10_WOB_DONE",
    )

    # L10 site 10: EX1 sum done (160)
    s = once(
        s,
        "        AS.tp3_sum(cwith(c, ylds=sm + FLO + Y2L), par * 2, hx.epoch32(tep, Ly, 0), own3, on_miss=_ex1_miss)   # (S3 epz)\n",
        "        AS.tp3_sum(cwith(c, ylds=sm + FLO + Y2L), par * 2, hx.epoch32(tep, Ly, 0), own3, on_miss=_ex1_miss)   # (S3 epz)\n"
        "        st_l10(10, tq6)\n",
        "step:L10_EX1_DONE",
    )

    # L10 site 11: post1 published (160)
    # L10 sites 12..15: router start (12), poll end (13), loop end (14), published (15)
    s = once(
        s,
        "                               part2=plog(P2F), p2z=plog(P2ZF), cnt=lc + i64(LY.FFN_POST), cnt2=lc + i64(LY.MIX_POST), pld=pld, **fpf), TR)\n"
        "    else:\n"
        '        FS.router_gate_pre(dict(t=tq6, b=b, sm=sm + FLO, gate=ltab(fp, Ly, "gatef")(), ne=RNE))\n'
        '        FS.router_v2(dict(t=tq6, b=b, w=tq6 // 32, l=tq6 % 32, sm=sm + FLO, gate=ltab(fp, Ly, "gatef")(), xn=fptr(fp, "xn"),\n'
        '                          x8pub=lc + i64(LY.X8_PUB), x8n=FS.CL, x1g=plog(X1F), part2=plog(P2F), p2z=plog(P2ZF), nw=ltab(fp, Ly, "nw")(),\n'
        '                          postcnt=lc + i64(LY.FFN_POST), norm_eps=D.RMS_EPS, scores=fptr(fp, "plog"),\n'
        "                          tag=hx.epoch32(tep, Ly, 1), gate_pre=True, ne=RNE, **fpf,\n"
        "                          **(dict(rflag=plog(FS.RFL_OFF) + i64(par) * 1024) if FS.RFLAG and not RTK else {})), TR)\n",
        "                               part2=plog(P2F), p2z=plog(P2ZF), cnt=lc + i64(LY.FFN_POST), cnt2=lc + i64(LY.MIX_POST), pld=pld, **fpf), TR)\n"
        "        st_l10(11, tq6)\n"
        "    else:\n"
        "        st_l10(12, tq6)\n"
        '        FS.router_gate_pre(dict(t=tq6, b=b, sm=sm + FLO, gate=ltab(fp, Ly, "gatef")(), ne=RNE))\n'
        '        FS.router_v2(dict(t=tq6, b=b, w=tq6 // 32, l=tq6 % 32, sm=sm + FLO, gate=ltab(fp, Ly, "gatef")(), xn=fptr(fp, "xn"),\n'
        '                          x8pub=lc + i64(LY.X8_PUB), x8n=FS.CL, x1g=plog(X1F), part2=plog(P2F), p2z=plog(P2ZF), nw=ltab(fp, Ly, "nw")(),\n'
        '                          postcnt=lc + i64(LY.FFN_POST), norm_eps=D.RMS_EPS, scores=fptr(fp, "plog"),\n'
        "                          tag=hx.epoch32(tep, Ly, 1), gate_pre=True, ne=RNE, st_l10=st_l10, **fpf,\n"
        "                          **(dict(rflag=plog(FS.RFL_OFF) + i64(par) * 1024) if FS.RFLAG and not RTK else {})), TR)\n"
        "        st_l10(15, tq6)\n",
        "step:L10_POST1_ROUTER",
    )

    # L10 site 16: x8 published (6)
    s = once(
        s,
        "                MS.f0_row(crr, prow)\n"
        "                if fx.const_expr(RTOPK != FS.TOPK):   # (w40b) target f0_row already published x4 + xflag directly!\n"
        "                    MS.x8_pub(crr, prow)\n",
        "                MS.f0_row(crr, prow)\n"
        "                if fx.const_expr(RTOPK != FS.TOPK):   # (w40b) target f0_row already published x4 + xflag directly!\n"
        "                    MS.x8_pub(crr, prow)\n"
        "                st_l10(16)\n",
        "step:L10_X8_PUB",
    )

    # L10 site 17: top-k published (6), site 18: topk_take done (240), site 19: routed-up start (240)
    s = once(
        s,
        '                FS.topk_v3_row(dict(t=t, b=b, w=w, l=l, sm=sm + FLO, scores=fptr(fp, "plog"), gbias=ltab(fp, Ly, "gbias")(),\n'
        "                                    tag=hx.epoch32(tep, Ly, 1), ne=RNE, ktop=RTOPK, tkgrp=tkg),\n"
        "                               b - FS.TKCTA0, MS.O_PID, MS.O_WTS, True)\n"
        "                if rr_ < TR:\n"
        "                    MS.shdn_prefetch(crr, ss_)\n"
        "            FS.topk_take(dict(w=w, l=l, sm=sm + FLO, tkpub=tkg + i64((b % 8) * 640), tag=hx.epoch32(tep, Ly, 1)), TR * RTOPK, MS.O_PID, MS.O_WTS)   # (tkgrp) copy b % 8\n",
        '                FS.topk_v3_row(dict(t=t, b=b, w=w, l=l, sm=sm + FLO, scores=fptr(fp, "plog"), gbias=ltab(fp, Ly, "gbias")(),\n'
        "                                    tag=hx.epoch32(tep, Ly, 1), ne=RNE, ktop=RTOPK, tkgrp=tkg),\n"
        "                               b - FS.TKCTA0, MS.O_PID, MS.O_WTS, True)\n"
        "                st_l10(17)\n"
        "                if rr_ < TR:\n"
        "                    MS.shdn_prefetch(crr, ss_)\n"
        "            FS.topk_take(dict(w=w, l=l, sm=sm + FLO, tkpub=tkg + i64((b % 8) * 640), tag=hx.epoch32(tep, Ly, 1)), TR * RTOPK, MS.O_PID, MS.O_WTS)   # (tkgrp) copy b % 8\n"
        "            st_l10(18)\n",
        "step:L10_TOPK",
    )
    s = once(
        s,
        "        if fx.const_expr(not UD):\n"
        '            MS.moe_union(crr, moe_ids == "ids")\n'
        "            MS.ug_union(crr, rr_ * MS.NRC + ss_, TR)\n"
        "        else:   # (udir) the helpers out for the UG's second round (ug_union_help, part 1); the first round here\n"
        "            if hx.wave_s() == 0:\n"
        '                hx.nb_wake(E["HWOFF"], Ly - E["L0"] + 1)\n'
        "            MS.ug_union(dict(crr, u16=1), rr_ * MS.NRC + ss_, TR)\n",
        "        st_l10(19)\n"
        "        if fx.const_expr(not UD):\n"
        '            MS.moe_union(crr, moe_ids == "ids")\n'
        "            MS.ug_union(crr, rr_ * MS.NRC + ss_, TR)\n"
        "        else:   # (udir) the helpers out for the UG's second round (ug_union_help, part 1); the first round here\n"
        "            if hx.wave_s() == 0:\n"
        '                hx.nb_wake(E["HWOFF"], Ly - E["L0"] + 1)\n'
        "            MS.ug_union(dict(crr, u16=1), rr_ * MS.NRC + ss_, TR)\n",
        "step:L10_UG_START",
    )
    sp.write_text(s)

    # ---- 2. attention.py: L10 sites 3, 4, 5 and L24 site 26 ----
    ap = TARGET_OUT / "attention.py"
    a = ap.read_text()

    a = once(
        a,
        '        if fx.const_expr("a2flag" in c):   # (v3 e3) this 32-col block\'s q / kv (+ its ss share) out\n'
        "            if c0 >= QL:\n"
        "                hx.wait_storecnt0()\n"
        "                hx.bar_lds()\n"
        "                if t == 0:\n"
        '                    hx.put(c["a2flag"] + i64(b // 4) * 8, I32(0), c["a2tag"])\n',
        '        if fx.const_expr("a2flag" in c):   # (v3 e3) this 32-col block\'s q / kv (+ its ss share) out\n'
        "            if c0 >= QL:\n"
        "                hx.wait_storecnt0()\n"
        "                hx.bar_lds()\n"
        "                if t == 0:\n"
        '                    hx.put(c["a2flag"] + i64(b // 4) * 8, I32(0), c["a2tag"])\n'
        '        if fx.const_expr("st_l10" in c):\n'
        '            c["st_l10"](3, t, b)\n',
        "attn:L10_WQKV_END",
    )

    a = once(
        a,
        '    if fx.const_expr("a2flag" in c):   # (v3 e3) the q blocks of A2 (wave 0: 2 tags a lane)\n'
        "        a2_gather(c)\n",
        '    if fx.const_expr("a2flag" in c):   # (v3 e3) the q blocks of A2 (wave 0: 2 tags a lane)\n'
        '        if fx.const_expr("st_l10" in c):\n'
        '            c["st_l10"](4, t, b)\n'
        "        a2_gather(c)\n"
        '        if fx.const_expr("st_l10" in c):\n'
        '            c["st_l10"](5, t, b)\n',
        "attn:L10_QPOLL",
    )

    a = once(
        a,
        '            if fx.const_expr(USE_FP4_REG and ("dpre" in c) and dw):\n'
        "                if hx.unlikely(dwv == (I32(0) != I32(0))):\n"
        "                    _kg_rows(c, t, r0, jj, sm, o, RPC, TR, poll)\n"
        "                    hx.bar_lds()\n",
        '            if fx.const_expr(USE_FP4_REG and ("dpre" in c) and dw):\n'
        "                if hx.unlikely(dwv == (I32(0) != I32(0))):\n"
        "                    _kg_rows(c, t, r0, jj, sm, o, RPC, TR, poll)\n"
        "                    hx.bar_lds()\n"
        '                    if fx.const_expr("st_l24" in c):\n'
        '                        c["st_l24"](26, t, b)\n',
        "attn:L24_PICKS_VIS",
    )
    ap.write_text(a)

    # ---- 3. front.py: L10 router poll end (13) and loop end (14) ----
    fp_p = TARGET_OUT / "front.py"
    f = fp_p.read_text()

    f = once(
        f,
        '        wait_own3(c["pflag"], q[0] // 4, q[1] // 4, q[2] // 4, c["ptag"])\n        hx.acquire_se()\n',
        '        wait_own3(c["pflag"], q[0] // 4, q[1] // 4, q[2] // 4, c["ptag"])\n'
        "        hx.acquire_se()\n"
        '        if fx.const_expr("st_l10" in c):\n'
        '            c["st_l10"](13, t, b)\n',
        "front:L10_RTR_POLL_END",
    )

    f = once(
        f,
        "            if l == 0:\n"
        '                hx.lstore(sm + RS_OFF + w * 4, rsq(ss * F32(1.0 / H) + F32(c["norm_eps"])))\n'
        "    hx.bar_lds()\n",
        "            if l == 0:\n"
        '                hx.lstore(sm + RS_OFF + w * 4, rsq(ss * F32(1.0 / H) + F32(c["norm_eps"])))\n'
        "    hx.bar_lds()\n"
        '    if fx.const_expr("st_l10" in c):\n'
        '        c["st_l10"](14, t, b)\n',
        "front:L10_RTR_LOOP_END",
    )
    fp_p.write_text(f)

    # ---- 4. index_score.py: L24 scores start (21) and scores end (22) ----
    isp = TARGET_OUT / "index_score.py"
    isc = isp.read_text()

    isc = once(
        isc,
        "    bx = TK._rx_bx(b, G)\n    if bx < TR * G:\n        r = bx // G\n",
        "    bx = TK._rx_bx(b, G)\n"
        "    if bx < TR * G:\n"
        '        if fx.const_expr("st_l24" in c):\n'
        '            c["st_l24"](21, t, b)\n'
        "        r = bx // G\n",
        "index_score:L24_SCORE_START",
    )
    isc = once(
        isc,
        "                if l < 16:\n"
        "                    hx.lstore(sm + TK.O_RXS + k_idxs[ti] * 4, v)\n"
        "            hx.bar()\n",
        "                if l < 16:\n"
        "                    hx.lstore(sm + TK.O_RXS + k_idxs[ti] * 4, v)\n"
        "            hx.bar()\n"
        '            if fx.const_expr("st_l24" in c):\n'
        '                c["st_l24"](22, t, b)\n',
        "index_score:L24_SCORE_END",
    )
    isp.write_text(isc)

    # ---- 5. topk.py: L24 select pass 1 end (23) and pass 2 end (24) ----
    tkp = TARGET_OUT / "topk.py"
    tk = tkp.read_text()

    tk = once(
        tk,
        "            hx.wait_count(ctr + i64((r * 8 + 6) * 4), G, 8, acq=False)   # (the bins / counts below: agent-scope loads)\n"
        "        hx.bar()\n",
        "            hx.wait_count(ctr + i64((r * 8 + 6) * 4), G, 8, acq=False)   # (the bins / counts below: agent-scope loads)\n"
        "        hx.bar()\n"
        '        if fx.const_expr("st_l24" in c):\n'
        '            c["st_l24"](23, t, b)\n',
        "topk:L24_SEL_P1_END",
    )
    tk = once(
        tk,
        "                    hx.wait_count(ctr + i64((r * 8 + 5) * 4), G, 8, acq=False)\n"
        "        hx.bar()   # (select_mc rewrites O_MC when this returns 0)\n"
        "    return done\n",
        "                    hx.wait_count(ctr + i64((r * 8 + 5) * 4), G, 8, acq=False)\n"
        "        hx.bar()   # (select_mc rewrites O_MC when this returns 0)\n"
        '        if fx.const_expr("st_l24" in c):\n'
        '            c["st_l24"](24, t, b)\n'
        "    return done\n",
        "topk:L24_SEL_P2_END",
    )
    tkp.write_text(tk)

    for p in sorted(TARGET_OUT.glob("*.py")):
        compile(p.read_text(), str(p), "exec")
    make_diff(TARGET_BASE, TARGET_OUT, ROOT / "target_stamp.diff")
    print("TARGET_STAMP_INSTRUMENT_OK")


def instrument_draft() -> None:
    shutil.copytree(DRAFT_BASE, DRAFT_OUT)

    sp = DRAFT_OUT / "step.py"
    s = sp.read_text()

    s = once(
        s,
        "OUTH_HOST_STOP_OFF = 2056  # (Item 1) coherent host->GPU STOP word inside 4 KiB pinned outh page\n",
        "OUTH_HOST_STOP_OFF = 2056  # (Item 1) coherent host->GPU STOP word inside 4 KiB pinned outh page\n"
        "STAMP_PAD = 65536          # (stamp1229) 32 sites x 256 CTAs x 4 B = 32 KiB spare region inside 52 MiB recv\n",
        "draft:STAMP_PAD",
    )

    # Draft site 27: first/last group in (BEFORE nb_enter & draft_stop_ok)
    s = once(
        s,
        '        wv = hx.nb_enter(HWOFF)\n        if fx.const_expr(part == "draft"):\n',
        '        if fx.const_expr(part == "draft"):\n'
        "            if fx.thread_idx.x == fx.Int32(0):\n"
        '                hx.gstore(atab(fp, f"recv{rank}")() + i64(STOP_OFF + STAMP_PAD + 27 * 1024) + i64(hx.opaque_s(hx.rot_bid())) * 4,\n'
        "                          fx.Int32(hx.clock()))\n"
        "        wv = hx.nb_enter(HWOFF)\n"
        '        if fx.const_expr(part == "draft"):\n',
        "draft:DR_ENTRY_IN",
    )

    # Draft site 28: first real work (right before draft_meta / ffn_post_owner)
    s = once(
        s,
        "                    if b == FS.NOWN:\n                        CX.draft_meta(",
        '                    if fx.const_expr(part == "draft"):\n'
        "                        if t == 0:\n"
        '                            hx.gstore(atab(fp, f"recv{rank}")() + i64(STOP_OFF + STAMP_PAD + 28 * 1024) + i64(b) * 4,\n'
        "                                      fx.Int32(hx.clock()))\n"
        "                    if b == FS.NOWN:\n"
        "                        CX.draft_meta(",
        "draft:DR_FIRST_WORK",
    )

    # Draft site 29: d_entry done (right after bar_all before for Ly)
    s = once(
        s,
        "                hx.bar_all()\n            for Ly in range(",
        "                hx.bar_all()\n"
        '                if fx.const_expr(part == "draft"):\n'
        "                    if fx.thread_idx.x == fx.Int32(0):\n"
        '                        hx.gstore(atab(fp, f"recv{rank}")() + i64(STOP_OFF + STAMP_PAD + 29 * 1024) + i64(hx.opaque_s(hx.rot_bid())) * 4,\n'
        "                                  fx.Int32(hx.clock()))\n"
        "            for Ly in range(",
        "draft:DR_ENTRY_DONE",
    )
    sp.write_text(s)

    for p in sorted(DRAFT_OUT.glob("*.py")):
        compile(p.read_text(), str(p), "exec")
    make_diff(DRAFT_BASE, DRAFT_OUT, ROOT / "draft_stamp.diff")
    print("DRAFT_STAMP_INSTRUMENT_OK")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("instrumentation requires Python assertions")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", type=Path)
    parser.add_argument("draft", type=Path)
    parser.add_argument("out", type=Path, help="new directory outside both sources")
    args = parser.parse_args()
    TARGET_BASE, DRAFT_BASE = args.target.resolve(), args.draft.resolve()
    ROOT = args.out.resolve()
    for source in (TARGET_BASE, DRAFT_BASE):
        if source == ROOT or source in ROOT.parents or not (source / "step.py").is_file():
            parser.error("expected separate TP8 source and output directories")
    ROOT.mkdir()
    TARGET_OUT = ROOT / "target_stamp"
    DRAFT_OUT = ROOT / "draft_stamp"
    instrument_target()
    instrument_draft()
