# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Add clock reads at inner layer 10 boundaries on a fresh TP8 source copy."""

import argparse
import shutil
from pathlib import Path


def replace_once(source, before, after):
    if source.count(before) != 1:
        raise ValueError(f"expected one source match for {before!r}")
    return source.replace(before, after, 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    if args.target.resolve() in args.out.resolve().parents:
        parser.error("place the output outside the source directory")
    shutil.copytree(args.target, args.out)
    path = args.out / "attention.py"
    text = path.read_text()
    text = replace_once(
        text,
        r"""            if fx.const_expr(kv_fp4_of(c)):
                hx.wait_flags(c["kvflag"], (TR + 3) // 4, c["kvtag"], w, l, 8)
                hx.bar_lds()
        if fx.const_expr(("dpre" in c) and dw and (not kv_fp4_of(c)) and H == HPAD and TR % RPC == 0):
            # (dex dqa/dqe) one barrier at D's entry: wave 0 has the C-done word (plain layers) and the kv flags; then every
            # lane issues its key gathers (pool rows from LDS: stage_D_pre) and its q copies together
""",
        r"""            if fx.const_expr(kv_fp4_of(c)):
                hx.wait_flags(c["kvflag"], (TR + 3) // 4, c["kvtag"], w, l, 8)
                hx.bar_lds()
                if fx.const_expr("st_fn" in c):
                    c["st_fn"](t, b, 1)
        if fx.const_expr(("dpre" in c) and dw and (not kv_fp4_of(c)) and H == HPAD and TR % RPC == 0):
            # (dex dqa/dqe) one barrier at D's entry: wave 0 has the C-done word (plain layers) and the kv flags; then every
            # lane issues its key gathers (pool rows from LDS: stage_D_pre) and its q copies together
""",
    )
    text = replace_once(
        text,
        r"""                                h0 = h0 + fx.Int64(1)
                                hx.s_sleep(1)
                        hx.bar_lds()   # LDS-only sync for hpp_word; keeps K VGPR global loads in flight across Q async issue
            for it in range(QV * HD // 8 // THREADS):
                i = t + it * THREADS
                qv = i // (HD // 8)
""",
        r"""                                h0 = h0 + fx.Int64(1)
                                hx.s_sleep(1)
                        hx.bar_lds()   # LDS-only sync for hpp_word; keeps K VGPR global loads in flight across Q async issue
                        if fx.const_expr("st_fn" in c):
                            c["st_fn"](t, b, 2)
            for it in range(QV * HD // 8 // THREADS):
                i = t + it * THREADS
                qv = i // (HD // 8)
""",
    )
    text = replace_once(
        text,
        r"""                    _kg_store_reg(sm, o, w + I32(it * (THREADS // 32)), l,
                                  ((kg_isw >> I32(it)) & I32(1)) != I32(0),
                                  kg_d0[it], kg_d1[it], kg_sw[it])
            elif fx.const_expr(kv_fp4_of(c)):   # Unpack while the independent Q copies are in flight.
                for rr in range_constexpr(RPC):
                    _kg_decode(c, t, sm, o, rr)
        pp = c["apart"] + i64(b * QV * HD) * 2
        hx.wait_asynccnt0()
        hx.bar_lds()
        if fx.const_expr(RPC == 1 and kv_fp4_of(c)):
            if w < 6:
                ni = w % 3
""",
        r"""                    _kg_store_reg(sm, o, w + I32(it * (THREADS // 32)), l,
                                  ((kg_isw >> I32(it)) & I32(1)) != I32(0),
                                  kg_d0[it], kg_d1[it], kg_sw[it])
                if fx.const_expr("st_fn" in c):
                    c["st_fn"](t, b, 3)
            elif fx.const_expr(kv_fp4_of(c)):   # Unpack while the independent Q copies are in flight.
                for rr in range_constexpr(RPC):
                    _kg_decode(c, t, sm, o, rr)
        pp = c["apart"] + i64(b * QV * HD) * 2
        hx.wait_asynccnt0()
        hx.bar_lds()
        if fx.const_expr("st_fn" in c):
            c["st_fn"](t, b, 4)
        if fx.const_expr(RPC == 1 and kv_fp4_of(c)):
            if w < 6:
                ni = w % 3
""",
    )
    text = replace_once(
        text,
        r"""                    for i in range_constexpr(8):
                        hx.lstore(sm + o["s"] + ((mi * HPAD + (l // 16) * 8 + i) * 48 + ni * 16 + l % 16) * 4, acc[i] * c["scale"])
        hx.bar_lds()
        if fx.const_expr(RPC == 1 and QV == 16 and "a1flag" not in c):
            sq = w * 2 + (l // 16)
            sg = l % 16
""",
        r"""                    for i in range_constexpr(8):
                        hx.lstore(sm + o["s"] + ((mi * HPAD + (l // 16) * 8 + i) * 48 + ni * 16 + l % 16) * 4, acc[i] * c["scale"])
        hx.bar_lds()
        if fx.const_expr("st_fn" in c):
            c["st_fn"](t, b, 5)
        if fx.const_expr(RPC == 1 and QV == 16 and "a1flag" not in c):
            sq = w * 2 + (l // 16)
            sg = l % 16
""",
    )
    text = replace_once(
        text,
        r"""                hx.gstore(c["aml"] + i64(b * QV * 2 + sq * 2) * 4, m)
                hx.gstore(c["aml"] + i64(b * QV * 2 + sq * 2 + 1) * 4, s5)
            hx.bar_lds()
        else:
            sg = t % 5
            a5 = t < QV * 5
""",
        r"""                hx.gstore(c["aml"] + i64(b * QV * 2 + sq * 2) * 4, m)
                hx.gstore(c["aml"] + i64(b * QV * 2 + sq * 2 + 1) * 4, s5)
            hx.bar_lds()
            if fx.const_expr("st_fn" in c):
                c["st_fn"](t, b, 6)
        else:
            sg = t % 5
            a5 = t < QV * 5
""",
    )
    text = replace_once(
        text,
        r"""                hx.put(c["a1flag"] + i64(cl * CL + jj) * 8, I32(0), c["a1tag"])
        else:
            mg = _d_merge_pre(c, cl, jj, w, l, msk)   # (c1) the merge's operand bases, before the cluster sync
            cluster_sync()
            _d_merge(c, cl, jj, rcv, rsv, mg)


def _d_merge_sink(c, w, l):
""",
        r"""                hx.put(c["a1flag"] + i64(cl * CL + jj) * 8, I32(0), c["a1tag"])
        else:
            mg = _d_merge_pre(c, cl, jj, w, l, msk)   # (c1) the merge's operand bases, before the cluster sync
            if fx.const_expr("st_fn" in c):
                c["st_fn"](t, b, 7)
            cluster_sync()
            if fx.const_expr("st_fn" in c):
                c["st_fn"](t, b, 8)
            _d_merge(c, cl, jj, rcv, rsv, mg)
            if fx.const_expr("st_fn" in c):
                c["st_fn"](t, b, 9)


def _d_merge_sink(c, w, l):
""",
    )
    text = replace_once(
        text,
        r"""    t, b, w, l, sm, TR = c["t"], c["b"], c["w"], c["l"], c["sm"], c["TR"]
    NEF = c.get("NEF", NWOA // 64)
    if b < NOWN:
        nt = w // 4
        kq = w % 4
        n0 = b * OWC + nt * 16
""",
        r"""    t, b, w, l, sm, TR = c["t"], c["b"], c["w"], c["l"], c["sm"], c["TR"]
    NEF = c.get("NEF", NWOA // 64)
    if b < NOWN:
        if fx.const_expr("st_fn" in c):
            c["st_fn"](t, b, 14)
        nt = w // 4
        kq = w % 4
        n0 = b * OWC + nt * 16
""",
    )
    text = replace_once(
        text,
        r"""                    idx_j = idx0_ + jc_ * 4
                    hx.lstore(ys_lds + idx_j, (I32(us_[jc_] >> fx.Int64(56)) & I32(255)).to(fx.Int8))
            hx.bar_lds()

            lr = fx.min(l % 16, I32(TR - 1))
            def _ldb_f3(s):
""",
        r"""                    idx_j = idx0_ + jc_ * 4
                    hx.lstore(ys_lds + idx_j, (I32(us_[jc_] >> fx.Int64(56)) & I32(255)).to(fx.Int8))
            hx.bar_lds()
            if fx.const_expr("st_fn" in c):
                c["st_fn"](t, b, 15)

            lr = fx.min(l % 16, I32(TR - 1))
            def _ldb_f3(s):
""",
    )
    text = replace_once(
        text,
        r"""                for i in range_constexpr(TR):
                    hx.lstore(sm + ((w * 16 + l) * TR + i) * 4, acc[i])
            hx.bar_lds()
        else:   # (wider steps: the former reduce pass into the [r][32] payload)
            hx.lstore(sm + 8192 + ((w * 32 + l) * 8) * 4, acc)
            hx.bar()
""",
        r"""                for i in range_constexpr(TR):
                    hx.lstore(sm + ((w * 16 + l) * TR + i) * 4, acc[i])
            hx.bar_lds()
            if fx.const_expr("st_fn" in c):
                c["st_fn"](t, b, 16)
        else:   # (wider steps: the former reduce pass into the [r][32] payload)
            hx.lstore(sm + 8192 + ((w * 32 + l) * 8) * 4, acc)
            hx.bar()
""",
    )
    text = replace_once(
        text,
        r"""    _e4c = 8 * G
    eb = ((b - I32(192)) >> I32(4)) * I32(_e4c) + (b & I32(_e4c - 1))
    if (b >= I32(192)) & ((b & I32(15)) < I32(_e4c)):
        g = eb // 32
        tt = eb % 32
        nt = w // 4
""",
        r"""    _e4c = 8 * G
    eb = ((b - I32(192)) >> I32(4)) * I32(_e4c) + (b & I32(_e4c - 1))
    if (b >= I32(192)) & ((b & I32(15)) < I32(_e4c)):
        if fx.const_expr("st_fn" in c):
            c["st_fn"](t, b, 10)
        g = eb // 32
        tt = eb % 32
        nt = w // 4
""",
    )
    text = replace_once(
        text,
        r"""            for jc_ in range_constexpr(NRG_ // 4):
                hx.lstore(lb_w + (un_ // 8) * 128 + ic0_ + 2 * jc_, (I32(us_[jc_] >> fx.Int64(56)) & 255).to(fx.Int8))
        hx.bar_lds()
        lb_ = sm + 8192 + (w % 4) * 256
        lr = fx.min(l % 16, I32(TR - 1))
        hh_n = (l // 16) * 16
""",
        r"""            for jc_ in range_constexpr(NRG_ // 4):
                hx.lstore(lb_w + (un_ // 8) * 128 + ic0_ + 2 * jc_, (I32(us_[jc_] >> fx.Int64(56)) & 255).to(fx.Int8))
        hx.bar_lds()
        if fx.const_expr("st_fn" in c):
            c["st_fn"](t, b, 11)
        lb_ = sm + 8192 + (w % 4) * 256
        lr = fx.min(l % 16, I32(TR - 1))
        hh_n = (l // 16) * 16
""",
    )
    text = replace_once(
        text,
        r"""def _e4_tail(c, acc, t, b, w, l, sm, TR, g, tt, nt, kq, eb):
    hx.lstore(sm + ((w * 32 + l) * 8) * 4, acc)
    hx.bar_lds()
    if fx.const_expr(TR > 8):
        raise ValueError("e4q: TR <= 8")
    if w < TR:
""",
        r"""def _e4_tail(c, acc, t, b, w, l, sm, TR, g, tt, nt, kq, eb):
    hx.lstore(sm + ((w * 32 + l) * 8) * 4, acc)
    hx.bar_lds()
    if fx.const_expr("st_fn" in c):
        c["st_fn"](t, b, 12)
    if fx.const_expr(TR > 8):
        raise ValueError("e4q: TR <= 8")
    if w < TR:
""",
    )
    text = replace_once(
        text,
        r"""                c["stx"](c["y8"] + i64(w * NWOA + blk * 32 + l), byte | (b1 << 8) | (b2 << 16) | (b3 << 24))
            if l == 0:
                c["stx"](c["ys"] + i64(w * (NWOA // 32) + blk), code.to(fx.Int8))
    if fx.const_expr(TR > 6):
        hx.wait_storecnt0()
        hx.bar_lds()
""",
        r"""                c["stx"](c["y8"] + i64(w * NWOA + blk * 32 + l), byte | (b1 << 8) | (b2 << 16) | (b3 << 24))
            if l == 0:
                c["stx"](c["ys"] + i64(w * (NWOA // 32) + blk), code.to(fx.Int8))
    if fx.const_expr("st_fn" in c):
        c["st_fn"](t, b, 13)
    if fx.const_expr(TR > 6):
        hx.wait_storecnt0()
        hx.bar_lds()
""",
    )
    compile(text, str(path), "exec")
    path.write_text(text)
    path = args.out / "step.py"
    text = path.read_text()
    text = replace_once(
        text,
        r"""GATE_GO_PAD = 8320    # (Item 1) Rank 0 -> peers start-gate release (8 B LL word: {0, gate_tag}; cache line 1)
GATE_LOC_PAD = 8448   # (Item 1) each rank CTA 0 -> local CTAs 1..255 gate release (8 B LL word; cache line 2)
EX1_STAMP_PAD = 12288 # (Item 1 / §2.1) layer 0 EX1 completion stamps (256 CTAs x 4 B, indexed by block_idx.x)
OUTH_GATE_ARM_OFF = 2048   # (Item 1) coherent host->GPU gate arm word inside 4 KiB pinned outh page (zero CU/blit needed)
OUTH_HOST_STOP_OFF = 2056  # (Item 1) coherent host->GPU STOP word inside 4 KiB pinned outh page (zero CU/blit needed)
GATE_SITE = 15        # unused site id in layer slot LAYER_SLOTS - 1 (63) for unique per-step gate epoch tag
""",
        r"""GATE_GO_PAD = 8320    # (Item 1) Rank 0 -> peers start-gate release (8 B LL word: {0, gate_tag}; cache line 1)
GATE_LOC_PAD = 8448   # (Item 1) each rank CTA 0 -> local CTAs 1..255 gate release (8 B LL word; cache line 2)
EX1_STAMP_PAD = 12288 # (Item 1 / §2.1) layer 0 EX1 completion stamps (256 CTAs x 4 B, indexed by block_idx.x)
STAMP_PAD = 65536     # (l10stamp1229) 32 sites x 256 CTAs x 4 B = 32 KiB spare region inside recv
OUTH_GATE_ARM_OFF = 2048   # (Item 1) coherent host->GPU gate arm word inside 4 KiB pinned outh page (zero CU/blit needed)
OUTH_HOST_STOP_OFF = 2056  # (Item 1) coherent host->GPU STOP word inside 4 KiB pinned outh page (zero CU/blit needed)
GATE_SITE = 15        # unused site id in layer slot LAYER_SLOTS - 1 (63) for unique per-step gate epoch tag
""",
    )
    text = replace_once(
        text,
        r'''def _atab_once(fp, name):
    """(Item 1) Non-CSE pointer load from ATAB (cold/entry-only): prevents LLVM from hoisting/keeping recv bases live across body."""
    return hx.gload(fp + i64((len(FPTRS) + ATAB.index(name)) * 8), fx.Int64, scope="agent")


@ASTRewriter.transform
''',
        r'''def _atab_once(fp, name):
    """(Item 1) Non-CSE pointer load from ATAB (cold/entry-only): prevents LLVM from hoisting/keeping recv bases live across body."""
    return hx.gload(fp + i64((len(FPTRS) + ATAB.index(name)) * 8), fx.Int64, scope="agent")


@ASTRewriter.transform
def stamp_if(cond, fp, rank, b, site):
    """(l10stamp1229) Zero-barrier single-CTA raw steady-clock stamp into spare recv[rank] + STOP_OFF + STAMP_PAD."""
    if hx.unlikely(cond):
        hx.gstore(_atab_once(fp, f"recv{rank}") + i64(STOP_OFF + STAMP_PAD + site * 1024) + i64(b) * 4,
                  fx.Int32(hx.clock()))


def _make_st10(fp, rank, Ly):
    def _emit(t_, b_, site_):
        stamp_if((Ly == fx.Int32(10)) & (t_ == fx.Int32(0)), fp, rank, b_, site_)
    return _emit


@ASTRewriter.transform
''',
    )
    text = replace_once(
        text,
        r"""    if fx.const_expr(DRS):   # (kvh) target: the kv rows run on the kv CTAs' helper waves (layer_part part 3)
        stage_kv(cwith(c, **v3a))
    stage_C(cwith(c, **v3a, preC=preC))

    # ---- indexer layers: iq / iw / compressor GEMM, iquant / compressor rows, scorer + selection
    if fx.const_expr(not DRS):   # (c1 code size) the draft rows' lflags are 0: no index chain / KV_C handoff in the draft launch
""",
        r"""    if fx.const_expr(DRS):   # (kvh) target: the kv rows run on the kv CTAs' helper waves (layer_part part 3)
        stage_kv(cwith(c, **v3a))
    stage_C(cwith(c, **v3a, preC=preC))
    if fx.const_expr(not DRS):
        stamp_if((Ly == fx.Int32(10)) & (t == fx.Int32(0)), fp, rank, b, 0)

    # ---- indexer layers: iq / iw / compressor GEMM, iquant / compressor rows, scorer + selection
    if fx.const_expr(not DRS):   # (c1 code size) the draft rows' lflags are 0: no index chain / KV_C handoff in the draft launch
""",
    )
    text = replace_once(
        text,
        r"""        stage_D(cwith(c, **v3f, **v3a))
    else:   # the indexer layers (lflags bit 8): the all-CTA handoff before D -- INDEX_QUANT (no scorer) or SELECT0 (every
        # selection path above) -- follows every C CTA's stored-out q tiles, so D's q copies skip the cflag poll (dwait)
        cD = cwith(c, **v3f, **v3a, dpre=1)
        cD._th["seltag"] = lambda: hx.epoch32(tep, Ly, 3)
        dict.__setitem__(cD, "seltag", None)
        cD._th["selown"] = lambda: (hx.gload(fp + (i64(len(FPTRS) + len(ATAB)) + i64(Ly) * len(LKEYS) + i64(LKEYS.index("lflags"))) * 8,
""",
        r"""        stage_D(cwith(c, **v3f, **v3a))
    else:   # the indexer layers (lflags bit 8): the all-CTA handoff before D -- INDEX_QUANT (no scorer) or SELECT0 (every
        # selection path above) -- follows every C CTA's stored-out q tiles, so D's q copies skip the cflag poll (dwait)
        cD = cwith(c, **v3f, **v3a, dpre=1, st_fn=_make_st10(fp, rank, Ly))
        cD._th["seltag"] = lambda: hx.epoch32(tep, Ly, 3)
        dict.__setitem__(cD, "seltag", None)
        cD._th["selown"] = lambda: (hx.gload(fp + (i64(len(FPTRS) + len(ATAB)) + i64(Ly) * len(LKEYS) + i64(LKEYS.index("lflags"))) * 8,
""",
    )
    text = replace_once(
        text,
        r"""        pc0 = hx.getpc()
        if hx.unlikely((Ly == fx.Int32(L0)) & (b % L0_MID_ONE_IN == 0)):
            hx.code_prefetch_near(hx.opaque_v(fx.thread_idx.x), b, fptr(fp, "cyc") + i64(S.CODE_END_OFF + 8), L0_MID_KB, pc=pc0)
    AS.stage_E4(cwith(c, **v3f, **v3e))   # (wo_a with the head sum in the CTA: no fold hop)
    AS.stage_F3(cwith(c, **v3f, NEF=AS.NWOA // 32))
    own3 = AS.tp3_push(cwith(c, ylds=sm + FLO + Y2L), par * 2, hx.epoch32(tep, Ly, 0))   # (S3 epz)
    llvm.inline_asm(None, [], ".p2align 8", "", has_side_effects=True)   # (e4pa) alignment: the E4 size change absorbed
    # (tpov1) while the peers' partials are in flight: this layer's attention-side Sinkhorn count, then the FFN post's
    # TP-independent loads (R, pre, post, comb) issued; the post past the poll starts from them (was: all after the sum)
""",
        r"""        pc0 = hx.getpc()
        if hx.unlikely((Ly == fx.Int32(L0)) & (b % L0_MID_ONE_IN == 0)):
            hx.code_prefetch_near(hx.opaque_v(fx.thread_idx.x), b, fptr(fp, "cyc") + i64(S.CODE_END_OFF + 8), L0_MID_KB, pc=pc0)
    AS.stage_E4(cwith(c, **v3f, **v3e, **({} if DRS else dict(st_fn=_make_st10(fp, rank, Ly)))))   # (wo_a with the head sum in the CTA: no fold hop)
    AS.stage_F3(cwith(c, **v3f, NEF=AS.NWOA // 32, **({} if DRS else dict(st_fn=_make_st10(fp, rank, Ly)))))
    own3 = AS.tp3_push(cwith(c, ylds=sm + FLO + Y2L), par * 2, hx.epoch32(tep, Ly, 0))   # (S3 epz)
    if fx.const_expr(not DRS):
        stamp_if((Ly == fx.Int32(10)) & (b < FS.NOWN) & (t == fx.Int32(0)), fp, rank, b, 17)
    llvm.inline_asm(None, [], ".p2align 8", "", has_side_effects=True)   # (e4pa) alignment: the E4 size change absorbed
    # (tpov1) while the peers' partials are in flight: this layer's attention-side Sinkhorn count, then the FFN post's
    # TP-independent loads (R, pre, post, comb) issued; the post past the poll starts from them (was: all after the sum)
""",
    )
    text = replace_once(
        text,
        r"""            if (b < D.HID * 2 // 128) & (tq6 == 0):
                hx.prefetch(ltab(fp, Ly, "nw")() + i64(b) * 128)
        AS.tp3_sum(cwith(c, ylds=sm + FLO + Y2L), par * 2, hx.epoch32(tep, Ly, 0), own3, on_miss=_ex1_miss)   # (S3 epz)
        if fx.const_expr(not DRS):
            if hx.unlikely((Ly == fx.Int32(0)) & (tq6 == 0)):
                hx.gstore(_atab_once(fp, f"recv{rank}") + i64(STOP_OFF + EX1_STAMP_PAD) + i64(hx.opaque_s(fx.block_idx.x)) * 4,
""",
        r"""            if (b < D.HID * 2 // 128) & (tq6 == 0):
                hx.prefetch(ltab(fp, Ly, "nw")() + i64(b) * 128)
        AS.tp3_sum(cwith(c, ylds=sm + FLO + Y2L), par * 2, hx.epoch32(tep, Ly, 0), own3, on_miss=_ex1_miss)   # (S3 epz)
        if fx.const_expr(not DRS):
            stamp_if((Ly == fx.Int32(10)) & (tq6 == fx.Int32(0)), fp, rank, b, 18)
        if fx.const_expr(not DRS):
            if hx.unlikely((Ly == fx.Int32(0)) & (tq6 == 0)):
                hx.gstore(_atab_once(fp, f"recv{rank}") + i64(STOP_OFF + EX1_STAMP_PAD) + i64(hx.opaque_s(fx.block_idx.x)) * 4,
""",
    )
    compile(text, str(path), "exec")
    path.write_text(text)


if __name__ == "__main__":
    main()
