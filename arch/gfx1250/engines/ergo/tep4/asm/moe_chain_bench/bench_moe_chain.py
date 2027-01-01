"""MoE chain / layer bench of the frozen serve chain (../../README.md "Serve MoE chain"), single GPU (PLASM_GPU_BASE=0), krun3 specs.
Setup once: ./setup.sh (krun3, spin stand-ins, weights, serve-image shims and the reference images in $MOE_BENCH_DATA,
default /home/shaoclee/moe_bench_data). Full-S table: ./run_table.sh (--sweep --serveimg --table per S).
History of the arms (from the research benches this was copied from):
fold_work bench_layer_fold = agx_work bench_layer (copy) with arm F = the pipelined fold (SHP=1, shp.py):
  shared W pre-blocked (shp layout), x / mid padded to 32-row tiles, shared flags in the routed flags buffer.
agx_work bench_layer = fold_work/src/bench_fold.py (copy, GPU 1) + arms X / XP (gather up GX=1 in place of QG + U_sx):
  X : R(spinf, bar) Q(nobar) SU(nobar) U_gx(bar, bump) SD(nobar) AN(spin, nobar) D_sx(nobar) SC(bar)
  XP: R(spinf, bar) SU(nobar) PF(nobar) Q(nobar) U_gx(bar, bump) SD_push(nobar) AN(real, nobar) D_sx(nobar) SC(bar)
  X.N: R Q U_gx(bar) D_sx SC; X.C: Q(bar) U_gx(bar, bump) D_sx(nobar) SC. M >= 192 (--chainonly): Q U_gxp D_sxp SC, all
  barriers; D_sxp reads TileCnt (cntr_k, host-computed from TileTok: the router / bucket would have to provide it).
  GP: R(spinf, bar) SU(nobar) PF(nobar) Q(nobar) U_df(bar, bump) SD_push(nobar) AN(real, nobar) D_df(nobar) SC(bar)
      (G with AP's real AN + push shared down; its no-shared reference is G.N). Check: AN output of GP vs AP and vs numpy,
      inbox rows restored.
  xq / xs have M + 1 rows: row M = the gather up's pad row (X 0, XS 0x7F; n_x_rows = M). Arm F (fold) only with --withf.
fold_work bench_fold = track_lds bench_shl + the shared-expert fold (M < 192):
  F : R(spinf, bar) PF(nobar) QG(bar, bump) U_sx+shared-up(nobar, ready) D_sx+shared-down-push(nobar) AN(real, nobar) SC(bar)
  AP: A with the shared down's push build + the real AN (k_cb_ar1p_norm_tp4_ergo) + PF:
      R(spinf, bar) SU(nobar) PF(nobar) QG(bar, bump) U_sx(nobar, ready) SD_push(nobar) AN(real, nobar) D_sx(nobar) SC(bar)
  PF (k_fold_prefill) writes the 3 other ranks' partials into the AN's inbox (single GPU: all 4 inbox pointers on GPU 0,
  rank --rank, slot --slot). F.N / F.C / F.dn / F.up: the fold images with shm = 0 (no shared phase).
  Checks: F's routed buffers bitwise vs A; F's shared up (mid) / down (pushed partial) / AN output vs the dense kernels
  (plain SU / SD) and vs numpy (rel L2); AP's AN output vs F's.
Based on: track_lds bench_shl (bench_sh + --arm NAME=UPDIR,DNDIR,ORDER: other images / dispatch orders of ours, M < 192). track_sh: one Ergo TEP4 MoE layer (router section + routed MoE chain + shared expert) on GPU 0, launched the way serve
(P14 ergo_batch.asm + ergo_moe_asm.inc, default flags) interleaves them, unstamped back to back; ours (--moe-asm 1) vs
Gluon (--moe-asm 0). Weights / routing / scatter / Gluon tiers / unique-byte TB/s as track_e2e/bench_e2e.py.

M < 192 (cb_sm_ov_now = cb_rf_now = cb_ar_ps_now = cb_ar_pf_now = 1), one queue:
  A: R(spinf, bar) SU(nobar) QG(bar, bump) U_sx(nobar, ready) SD(nobar) AN(spin, nobar) D_sx(nobar) SC(bar)
  G: R(spinf, bar) SU(nobar) Q(nobar) U_df(bar, bump) SD(nobar) AN(spin, nobar) D_df(nobar) SC(bar)
M >= 192 (cb_shq2_now = 1, cb_rf_now = cb_sm_ov_now = 0), shared expert token-parallel on queue B (n = ceil(M/4) rows):
  A: RG(bar) sig0(nobar) [B: wait0 L0UP(bar) L0DN(bar) sig1] TK(bar) BK32(bar) QG(bar, bump) U_sxp(bar) D_sxp(bar) SC(bar)
     wait1 NA(bar)
  G: RG(bar) sig0(nobar) [B: same] Q(nobar) TK(bar) BK(bar) U_df(bar, bump) D_df(nobar) SC(bar) wait1 NA(bar)
Cases: <arm>.L full layer, <arm>.N the same without the shared expert (no SU/SD/AN, no queue B / NA), <arm>.C the pure MoE
chain (bench_e2e), <arm>.up / .dn / .qg / .q / .sc single kernels with the barrier; S.* router / shared-expert kernels alone.
Arm R (M >= 192, --roll): ours with the rolled _sxp pair (ROLL=2 up, ONEB=1 down, track_sh/bin/roll).
"""
import argparse, re, subprocess, sys, os, time
from pathlib import Path
import numpy as np

ERGO = Path("/home/shaoclee/shaoclee-att-plsam/asm-gen/P14_ergo_perf/arch/gfx1250/engines/ergo")
TEP4, SERVE = ERGO / "tep4", ERGO / "serve"
SB = SERVE / "build"
HERE = Path(__file__).resolve().parent
DATA = Path(os.environ.get("MOE_BENCH_DATA", "/home/shaoclee/moe_bench_data"))  # setup.sh fills it
SCR = DATA
KD = DATA / "kern"
IMG = DATA / "img"      # serve/ = shims of serve/build images, ref/ = reference-arm images (setup.sh)
WORK = DATA / "work"    # spec dirs + shared-expert / gate inputs
sys.path.insert(0, str(TEP4 / "hwtest")); sys.path.insert(0, str(TEP4 / "asm")); sys.path.insert(0, str(TEP4 / "build"))
import ergo_hwtest as H
from aid_pack import sx_geom
import ksp_routing

ap = argparse.ArgumentParser()
ap.add_argument("--case", required=True, help="S:n_active:alpha")
ap.add_argument("--iters", type=int, default=8)
ap.add_argument("--nl", type=int, default=4)
ap.add_argument("--rounds", type=int, default=3)
ap.add_argument("--seed", type=int, default=0)
ap.add_argument("--rt", type=int, default=1100, help="M < 192 router stand-in ticks (10 ns), as bench_dec")
ap.add_argument("--ant", type=int, default=400, help="M < 192 shared AR + norm stand-in ticks, as bench_dec")
ap.add_argument("--roll", action="store_true", help="M >= 192: also arm R (rolled _sxp pair)")
ap.add_argument("--checkonly", action="store_true", help="only the bitwise check of arm R vs shipped _sxp (one chain each)")
ap.add_argument("--dry", action="store_true")
ap.add_argument("--arm", action="append", default=[], help="NAME=UPDIR,DNDIR,ORDER (M < 192)")
ap.add_argument("--tag", default="")
ap.add_argument("--fold", default=str(IMG / "ref/fold_p1"), help="dir of the folded _sx images (arm F)")
ap.add_argument("--rank", type=int, default=1, help="rank of this GPU in the AG inboxes (single-GPU emulation)")
ap.add_argument("--slot", type=int, default=1, help="AG inbox slot (offset slot << 26)")
ap.add_argument("--anspin", type=int, default=0x10000, help="AN spin limit (polls)")
ap.add_argument("--nofold", action="store_true", help="no arms F / AP")
ap.add_argument("--withf", action="store_true", help="also time / check arm F (the fold)")
ap.add_argument("--chainonly", action="store_true", help="only .C / .up / .dn / .qg / .q / .sc per arm (any M)")
ap.add_argument("--gx", default=str(IMG / "serve/gx"), help="GX up image dir (_sx, M < 192)")
ap.add_argument("--gxp", default=str(IMG / "serve/gxp"), help="GX up image dir (_sxp, M >= 192)")
ap.add_argument("--wblk", action="store_true", help="arm F images built with WBLK=1: shared W pre-blocked (shx.py)")
ap.add_argument("--serveimg", action="store_true", help="the serve-built images (IMG/serve shims, setup.sh): gather ups, _sxpt down, iodc down")
ap.add_argument("--polltest", action="store_true", help="the iodc down alone on flags that never come: bounded poll, error word")
ap.add_argument("--table", action="store_true", help="sweep timing of option 1 as serve selects it (YC <= 64, X above) + GP, with .up / .dn")
ap.add_argument("--skip", default="", help="sweep timing: comma list of arms to leave out")
ap.add_argument("--sweep", action="store_true", help="S sweep: arms XP/X, GP/G, GI, YF, YF32 (L / N) + checks G X YF YF32")
ap.add_argument("--u32f", default=str(IMG / "ref/gx32f"), help="BM=32 gather up (_sxp) + BF flag words (arm YF32)")
ap.add_argument("--u16f", default=str(IMG / "serve/sxf"), help="BM=16 gather up writing the Gluon df flag words (arm YF)")
ap.add_argument("--u16fd", default=str(IMG / "ref/gx16fd"), help="as --u16f + entry delay (check arm YFD)")
ap.add_argument("--upflags", action="store_true", help="safety run: the flag-writing ups alone (no down), per-layer flag dumps")
ap.add_argument("--u16", default=str(IMG / "ref/gx16"), help="BM=16 gather up image dir (arms Y / YI)")
ap.add_argument("--gi", action="store_true", help="also arm GI: GP with the IOD df down (Gluon's own tiles)")
ap.add_argument("--xt", type=int, default=0, help="Gluon down tier for arms XG / XI on our inter (16 | 32; 0: 16 if M < 128)")
a = ap.parse_args()
if a.serveimg:  # the serve-built images (make all in serve/; IMG/serve holds them under the bench's names, setup.sh)
    _S = str(IMG / "serve")
    a.gx, a.gxp, a.u16f = f"{_S}/gx", f"{_S}/gxp", f"{_S}/sxf"
HD, ID = H.H, H.I_DIM
HS = HD // 32
f = a.case.split(":")
M, NACT, ALPHA = int(f[0]), int(f[1]), float(f[2])
NL = a.nl
QB = M >= 192                       # ERGO_SHTP_MIN_M = 192 (Makefile SHTP_MIN_M), cb_shq2_set / .sm_ov_set
rng = np.random.default_rng(a.seed + 1000 * M)
W_E = ID * HD // 2 + ID * HD // 32


def iface(name, d):
    fi = Path(d) / f"{name}.inc"
    pre = name.upper() + "_"
    return {m.group(1)[len(pre):]: int(m.group(2)) for m in re.finditer(r"^%define\s+(\w+)\s+(\d+)", fi.read_text(), re.M)
            if m.group(1).startswith(pre)}


# ---- serve's dense image tables (ergo_dense_sel.inc)
DSEL = (SERVE / "ergo_dense_sel.inc").read_text()
DGN = {int(i): n for i, n in re.findall(r"kn_dg_(\d+): db '(\w+)\.bin'", DSEL)}
DGG = {int(i): tuple(int(v) for v in g.split(",")[:4]) for g, i in re.findall(r"dd ([\d, ]+);\s+(\d+):", DSEL)}


def dg_pick(site, n):
    blk = re.search(rf"cb_dg_sel_{site}:.*?\n((?:\s+dd .*\n)+)", DSEL).group(1)
    for lim, kid in re.findall(r"dd (0x[0-9a-f]+), (CK_DG_\d+|-1)", blk):
        if n <= int(lim, 16):
            return None if kid == "-1" else int(kid.split("_")[-1])


te32, tt32 = ksp_routing.routing(M, NACT, rng, ALPHA, 32)
pairs = set()
for i, e in enumerate(te32):
    for t in tt32[i * 32:(i + 1) * 32]:
        if t >= 0:
            pairs.add((t, e))
LIVE = len(pairs)
ACT = len({e for _, e in pairs})


def tiles(BM, relab):
    te, tt = [], []
    for e in sorted({relab(e) for _, e in pairs}, key=lambda e: (e & 1, e)):
        rows = sorted(t for t, ee in pairs if relab(ee) == e)
        for i in range(0, len(rows), BM):
            ch = rows[i:i + BM]; te.append(e); tt += ch + [-1] * (BM - len(ch))
    return te, tt


def max_tiles(BM):
    lg = BM.bit_length() - 1
    P = 8 * M
    return min((P + 64 * (BM - 1)) >> lg, 64 * ((M + BM - 1) >> lg), P)


BMG = 16 if M < 128 else 32 if M < 680 else 64
GT = {16: "m16_n128_k512", 32: "m32_n256_k256", 64: "m64_n256_k256"}[BMG]
GUP, GDN = f"ergo_moe_up_{GT}_df", f"ergo_moe_dn_{GT}_df"
GUP_WG = ID // 128 if BMG == 16 else ID // 256
GDN_WG = HD // 128 if BMG == 16 else HD // 256
MT32, MTG, MT16 = max_tiles(32), max_tiles(BMG), max_tiles(16)
XT = a.xt or (16 if M < 128 else 32)                 # Gluon down tier on our inter (m64 cannot read BM32 tiles)
GTX = {16: "m16_n128_k512", 32: "m32_n256_k256"}[XT]
MTX, NBX = (2 * MT32, 64) if XT == 16 else (MT32, 32)
EPX = 0x5A5A0001                            # prefilled epoch: the df poll passes at its first load (barrier after U instead)
relab_fn = lambda k: (lambda e, d=32 * (k % 2): (e + d) % 64)
NCP = 2 if NL >= 4 else 1
cp = lambda k: "" if (k // 2) % NCP == 0 else "_b"

sp = H.Spec(str(WORK), f"sh_{a.case.replace(':', '_').replace('.', 'p')}{'_chk' if a.checkonly else ''}{a.tag}")
lines = sp.lines
if QB:
    lines.append("q2")
L32, LG, L16 = [], [], []


def slots(te, tt, BM):
    s = -np.ones((M, 8), np.int32)
    for i in range(len(te)):
        for r, t in enumerate(tt[i * BM:(i + 1) * BM]):
            if t >= 0:
                j = int(np.nonzero(s[t] < 0)[0][0]); s[t, j] = i * BM + r
    return s


for k in range(NL):
    te, tt = tiles(32, relab_fn(k)); nt = len(te)
    junk = rng.integers(0, M, (MT32 - nt) * 32)
    sp.buf(f"te32_{k}", np.array(te + [-1] * (MT32 - nt), np.int32))
    sp.buf(f"tt32_{k}", np.concatenate([np.array(tt, np.int32), junk.astype(np.int32)]))
    sp.buf(f"sl_{k}", slots(te, tt, 32)); sp.buf(f"meta32_{k}", np.array([nt, 0, 0, 0], np.int32))
    L32.append(nt)
    te, tt = tiles(BMG, relab_fn(k)); nt = len(te)
    sp.buf(f"teg_{k}", np.array(te + [-1] * (MTG - nt), np.int32))
    sp.buf(f"ttg_{k}", np.array(tt + [-1] * ((MTG - nt) * BMG), np.int32))
    sp.buf(f"slg_{k}", slots(te, tt, BMG)); sp.buf(f"metag_{k}", np.array([nt, 0, 0, 0], np.int32))
    LG.append(nt)
    te, tt = tiles(16, relab_fn(k)); nt = len(te)
    sp.buf(f"te16_{k}", np.array(te + [-1] * (MT16 - nt), np.int32))
    sp.buf(f"tt16_{k}", np.array(tt + [-1] * ((MT16 - nt) * 16), np.int32))
    sp.buf(f"sl16_{k}", slots(te, tt, 16)); sp.buf(f"meta16_{k}", np.array([nt, 0, 0, 0], np.int32))
    L16.append(nt)
assert len(set(L32)) == 1 and len(set(LG)) == 1 and len(set(L16)) == 1
for k in range(NL):
    _te = np.fromfile(sp.dir / f"te32_{k}.in", np.int32)
    if XT == 16:
        sp.buf(f"tex_{k}", np.repeat(_te, 2).astype(np.int32)); sp.buf(f"metax_{k}", np.array([2 * L32[0], 0, 0, 0], np.int32))
    else:
        sp.buf(f"tex_{k}", _te.astype(np.int32)); sp.buf(f"metax_{k}", np.array([L32[0], 0, 0, 0], np.int32))
sp.buf("flagsx", np.full(MTX * 128 + 1024, EPX, np.uint32))
cnt = np.bincount([e for _, e in pairs], minlength=64)
print(f"case {a.case}: S {M}, {ACT} active experts, {LIVE} live rows (rows/expert max {cnt.max()}), tiles32 {L32[0]} (max {MT32}), "
      f"Gluon {GT} tiles{BMG} {LG[0]} (max {MTG}), tiles16 {L16[0]} (max {MT16}); {'queue-B shared expert' if QB else 'single-queue decode interleave'}",
      flush=True)

WC = DATA / "wcache"
WSR = sx_geom(64, ID, HD)[1]
WCS = DATA / "wfiles"
WFILE = {"wu": WCS / "wu_cs.in", "wd": WCS / "wd_cs.in", "wu_g": WC / "wu_g.bin", "wu_gs": WC / "wu_gs.bin", "wd_g": WC / "wd_g.bin",
         "wd_gs": WC / "wd_gs.bin"}
for nm, fp in WFILE.items():
    for c in ([""] if NCP == 1 else ["", "_b"]):
        lines.append(f"buf {nm}{c} {fp.stat().st_size} file {fp}")


def kargs_lines(k, args, name):
    out, seen = [], set()
    for n_, v in args.items():
        key = f"KA_{n_.upper()}"
        if key not in k:
            raise KeyError(f"{name}: no arg {key}")
        seen.add(key)
        off = k[key]
        if isinstance(v, str):
            out.append(f"arg {off} ptr {v}")
        elif isinstance(v, tuple) and v[0] in ("i32", "u32", "i64", "u64"):
            out.append(f"arg {off} {v[0]} {v[1]}")
        elif isinstance(v, tuple):
            out.append(f"arg {off} ptr {v[0]} {v[1]}")
        else:
            out.append(f"arg {off} i32 {int(v)}")
    for key in k:
        if key.startswith("KA_") and key not in seen and key not in ("KA_EPOCH",):
            raise KeyError(f"{name}: no value for {key}")
    return out


def kraw_run(name, grid, args):
    k = iface(name, TEP4 / "asm")
    lines.extend([f"kernel {SB / (name + '.bin')}", f"block {k['BLOCK_X']}", "grid " + " ".join(map(str, grid)),
                  f"lds {k['LDS']}", f"kargs {k['KARG_SIZE']}"] + kargs_lines(k, args, name) + ["run"])


IODJ = [False]


def iod_phase(w, nbytes):
    npg = -(-nbytes >> 21)
    if not IODJ[0]:
        IODJ[0] = True
        sp.buf("iod_junk", nbytes=512 << 20, fill=0x11); sp.buf("iod_vx", nbytes=64); sp.buf("iod_sink", nbytes=64)
    for i in (0, 1):
        sp.buf(f"iod_lat{i}_{w}", nbytes=16 * npg * 16 * 4)
    sp.buf(f"wphase_{w}", nbytes=8); sp.buf(f"agree_{w}", nbytes=256)
    for line in (0, 1):
        kraw_run("ergo_asm_iod_drain", [4096], {"junk": "iod_junk", "n": ("u64", (512 << 20) // 16), "sink": "iod_sink",
                                               "stride": ("u64", 4096 * 64)})
        kraw_run("ergo_asm_iod_probe", [16], {"base": w, "npages": ("u32", npg), "line": ("u32", line),
                                             "lat": f"iod_lat{line}_{w}", "vx": "iod_vx"})
    kraw_run("ergo_asm_iod_classify", [1], {"lat0": f"iod_lat0_{w}", "lat1": f"iod_lat1_{w}", "vx": "iod_vx",
                                           "npages": ("u32", npg), "mask": f"wphase_{w}", "agree": f"agree_{w}"})


for w in (("wu", "wd") if NCP == 1 else ("wu", "wd", "wu_b", "wd_b")):
    nb = WFILE[w[:2]].stat().st_size
    iod_phase(w, nb)
    kraw_run("ergo_asm_iod_swap", [4096], {"base": w, "nbytes": ("u64", nb), "mask": f"wphase_{w}", "stride": ("u64", 4096 * 64)})

# ---- IOD Gluon df down (img/ref/iod_dn): X(gxp) up -> Gluon down on our BM32 inter
IOD = IMG / "ref/iod_dn"          # IOD Gluon m16 / m32 df downs (reference arms YI / XI / GI)
WGB = 64 * (16 << 20)
BMW = IMG                          # serve/ shims, ref/iodf (YF32 m32 down)
for t_, c in [(t_, c) for t_ in (16, 32) for c in ([""] if NCP == 1 else ["", "_b"])]:
    WGI = DATA / "iod_dn" / f"wd_gi_m{t_}.bin"
    lines.append(f"buf wd_gi{t_}{c} {WGI.stat().st_size} file {WGI}")
    iod_phase(f"wd_gi{t_}{c}", WGB)
    kraw_run("ergo_asm_iod_swap", [4096], {"base": f"wd_gi{t_}{c}", "nbytes": ("u64", WGB), "mask": f"wphase_wd_gi{t_}{c}",
                                           "stride": ("u64", 4096 * 64)})

# activations, scratch (as bench_e2e)
x = (rng.standard_normal((M, HD)).astype(np.float32) * 2.0).view(np.uint32) >> 16
MTS = -(-M // 32)  # shared row tiles
x = np.concatenate([x, np.zeros((MTS * 32 - M, HD), x.dtype)])
sp.buf("x", x.astype(np.uint16))
ROWS32 = MT32 * 32
sp.buf("xg", nbytes=ROWS32 * HD); sp.buf("xgs", nbytes=ROWS32 * HS, fill=0x7F); sp.buf("cnt", nbytes=MT32 * 4)
sp.buf("cntz", nbytes=MT32 * 4)  # --serveimg: zero TileCnt for the _sxpt down (it must count from TileTok)
sp.buf("rdy", nbytes=ROWS32 * 4); sp.buf("lA", nbytes=M * 32, fill=0xFF); sp.buf("lB", nbytes=M * 32, fill=0xFF)
sp.buf("flags", nbytes=MT32 * 512 + 4096)
sp.buf("inter", nbytes=ROWS32 * ID, fill=0x7F); sp.buf("inters", nbytes=ROWS32 * ID // 32, fill=0xFF)
sp.buf("y", nbytes=ROWS32 * HD * 2, fill=0xFF)
sp.buf("xq", nbytes=(M + 1) * HD, fill=0); sp.buf("xs", nbytes=(M + 1) * HS, fill=0x7F)  # + the GX pad row M
RG = MTG * BMG
sp.buf("interg", nbytes=RG * ID, fill=0x7F); sp.buf("intergs", nbytes=RG * ID // 32, fill=0xFF)
sp.buf("yg", nbytes=RG * HD * 2, fill=0xFF)
sp.buf("flagsg", nbytes=MTG * 4096 + 4096)
RG16 = MT16 * 16
sp.buf("inter16", nbytes=RG16 * ID, fill=0x7F); sp.buf("inters16", nbytes=RG16 * ID // 32, fill=0xFF)
sp.buf("y16", nbytes=RG16 * HD * 2, fill=0xFF); sp.buf("flags16", np.full(MT16 * 128 + 1024, 0x5A5A0001, np.uint32))
FLW32 = MT32 * 128 + 1024
sp.buf("flags32f", nbytes=FLW32 * 4)
FLW = MT16 * 128 + 1024                       # flag-word buffer (u32): Gluon df F[4 * (tile * 32 + cb) + wave], 512 B a tile
sp.buf("flags16f", nbytes=FLW * 4)           # zero: every epoch the ups pass is >= 2
sp.buf("tkw", np.full((M, 8), 0.125, np.float32))
sp.buf("enorm", np.ones((64, HD), np.float32))
sp.buf("outA", nbytes=M * HD * 2); sp.buf("outG", nbytes=M * HD * 2)

# ---- shared expert / router section
r2 = np.random.default_rng(3)
NSH = (M + 3) // 4 if QB else M    # queue B: GPU 0's rows r0 = 0, n = ceil(M / 4) (cb_shq2_start)
if QB:  # token-parallel: whole shared weights, up [8192, 8192] (DG_L0UP), down [8192, 8192] (DG_L0DN)
    SUI, SDI = dg_pick("l0up", NSH), dg_pick("l0dn", NSH)
    shf, shb = WORK / "shw_full.in", HD * HD * 2
else:   # TP4 shard: up [2048, 8192] (DG_SHUP), down [8192, 2048] (DG_SHDN; serve: its push build, see report)
    SUI, SDI = dg_pick("shup", M), dg_pick("shdn", M)
    shf, shb = WORK / "shw_tp4.in", 2048 * HD * 2
if not shf.exists():
    (((r2.standard_normal(shb // 2).astype(np.float32) * 0.02).view(np.uint32) >> 16).astype(np.uint16)).tofile(shf)
for k in range(NL):
    lines.append(f"buf shwu{k} {shb} file {shf}")
    lines.append(f"buf shwd{k} {shb} file {shf}")
if not QB:  # shp layout: block-slot id at (id >> 3) * 256 KiB + (id & 7) * 256, step jj row q at + jj*2048 + q*16384
    _w = np.fromfile(shf, np.uint16)
    fpu, fpd = WORK / "shw_tp4_shp_up.in", WORK / "shw_tp4_shp_dn.in"
    if not fpu.exists():
        # up W [2048 n, 8192 k]: n = 32 nb + 2q + c; k = 4096 h + 1024 w + 512 set + 64 jj + kk -> [nb, h, q, jj, w, set, c, kk]
        _w.reshape(64, 16, 2, 2, 4, 2, 8, 64).transpose(0, 3, 1, 6, 4, 5, 2, 7).tofile(fpu)
        # dn W [8192 n, 2048 k]: n = 64 nbh + 32 nbl + 2q + c; k = 512 w + 64 jj + kk -> [nbh, q, jj, nbl, w, c, kk]
        _w.reshape(128, 2, 16, 2, 4, 8, 64).transpose(0, 2, 5, 1, 4, 3, 6).tofile(fpd)
    for k in range(NL):
        lines.append(f"buf shwuP{k} {shb} file {fpu}")
        lines.append(f"buf shwdP{k} {shb} file {fpd}")
if a.wblk and not QB:  # shx v2 [unit][wave][step][rows][row]: up [32 nb x 8 kq][4][2][64][128 el], down [256][4][8][32][64 el]
    _w = np.fromfile(shf, np.uint16)
    fu, fd = WORK / "shw_tp4_blk2_up.in", WORK / "shw_tp4_blk2_dn.in"
    if not fu.exists():
        _w.reshape(32, 64, 8, 4, 2, 128).transpose(0, 2, 3, 4, 1, 5).tofile(fu)
        _w.reshape(256, 32, 4, 8, 64).transpose(0, 2, 3, 1, 4).tofile(fd)
    for k in range(NL):
        lines.append(f"buf shwuB{k} {shb} file {fu}")
        lines.append(f"buf shwdB{k} {shb} file {fd}")
NSR = -(-max(NSH, 1) // 128) * 128
sp.buf("shmid", nbytes=NSR * HD * 2); sp.buf("shy", nbytes=NSR * HD * 4)
for s in ("u", "d", "r"):
    sp.buf(f"skp{s}", nbytes=64 << 20); sp.buf(f"skc{s}", nbytes=1 << 16)
SUN, SDN = DGN[SUI], DGN[SDI]
print(f"shared expert: {'queue B' if QB else 'queue A'}, {NSH} rows: up {SUN} {DGG[SUI]}, down {SDN} {DGG[SDI]}", flush=True)
if QB:
    RGI = dg_pick("router", M)
    RGN = DGN[RGI if RGI is not None else 19]
    print(f"router GEMM: {RGN}" + ("" if RGI is not None else " (serve: cb_disp_gemm_bf16_opt above 512 rows; stand-in)"),
          flush=True)
    gf = WORK / "gate.in"
    if not gf.exists():
        (((r2.standard_normal(256 * HD).astype(np.float32) * 0.02).view(np.uint32) >> 16).astype(np.uint16)).tofile(gf)
    for k in range(NL):
        lines.append(f"buf gate{k} {256 * HD * 2} file {gf}")
    sp.buf("rlog", nbytes=max(M, 128) * 256 * 4); sp.buf("rbias", np.zeros(256, np.float32))
    sp.buf("tkid", nbytes=M * 32); sp.buf("tkwr", nbytes=M * 32)
    for bm, mt in ((32, MT32), (BMG, MTG)):
        sp.buf(f"bk_te{bm}", nbytes=mt * 4 + (64 << 10)); sp.buf(f"bk_tt{bm}", nbytes=mt * bm * 4 + (64 << 10))
        sp.buf(f"bk_sl{bm}", nbytes=M * 32 + (64 << 10)); sp.buf(f"bk_meta{bm}", nbytes=4096)
    sp.buf("snorm", np.ones(HD, np.float32))

SCK = SB / "k_cb_ergo_moe_norm_scatter_y16_ergo.bin"

# ---- fold (arm F) / push (arm AP) buffers: AG inboxes of the 4 "GPUs" (all on GPU 0), 0x8000 = not arrived
FOLD = Path(a.fold)
PFK = IMG / "ref/k_fold_prefill.bin"
ANK = SB / "k_cb_ar1p_norm_tp4_ergo.bin"
RANK, SLOT = a.rank, a.slot << 26
IBSZ = 128 << 20
assert 0 <= RANK < 4 and SLOT + (3 << 24) + M * 16384 <= IBSZ and M <= 1024
PUSH_OFF = SLOT + (RANK << 24)  # where this GPU's partial starts in every inbox
assert PUSH_OFF + (M - 1) * 16384 + 16384 <= IBSZ  # the fold down's / SD push's last byte (rows < M, 8192 bf16)
FOLD_ON = not a.nofold and not QB
if FOLD_ON:
    for p in range(4):
        sp.buf(f"ib{p}", nbytes=IBSZ, u16=0x8000)
    sp.buf("shmidF", nbytes=MTS * 32 * 2048 * 2)  # [MTS * 32 rows, 2048] bf16 (rows >= M: pad)
    sp.buf("shdum", nbytes=64 << 10)  # shp: WS / XS dummy loads
    sp.buf("shflF", nbytes=16384)  # flags [mt][32][4], error word +8192, up ctr [mt][32] +12288 (zero)
    sp.buf("gpartF", nbytes=MTS * (2 << 20))  # up K-part partials [mt][32][8][32][64] f32
    r3 = np.random.default_rng(7)
    pf = (r3.standard_normal((3, M, HD)).astype(np.float32) * 8.0).view(np.uint32) >> 16
    pf = pf.astype(np.uint16); pf[pf == 0x8000] = 0
    sp.buf("pfsrc", pf)
    for nm in ("anres", "anres_F", "anres_AP"):
        sp.buf(nm, nbytes=M * HD * 4)
    sp.buf("anout", nbytes=M * HD * 2); sp.buf("postw", np.ones(HD, np.float32)); sp.buf("lamp", nbytes=4096)
    for nm in ("shmid_ref", "shy_ref"):
        sp.buf(nm, nbytes=NSR * HD * 4)


def emit(kern, block, grid, lds, kargs, args, nobar, epoch_off=None, bump=False):
    lines.extend([f"kernel {kern}", f"block {block}", f"grid {grid}", f"lds {lds}", f"kargs {kargs}"] + args)
    lines.extend([f"nobar {1 if nobar else 0}", f"epoch {epoch_off}" if epoch_off is not None else "epoch off",
                  f"epochbump {1 if bump else 0}", "stage", "nobar 0", "epoch off", "epochbump 0"])


def dense(idx, Y, X, W, s, n, nobar):
    bm, nbn, sk, lds = DGG[idx]
    grid = -(-n // bm) * nbn * sk
    emit(SB / f"{DGN[idx]}.bin", 128, grid, lds, 96,
         [f"arg 0 ptr {Y}", f"arg 8 ptr {X}", f"arg 16 ptr {W}"] + [f"arg {o} ptr {Y}" for o in (24, 32, 40, 48)] +
         [f"arg 56 ptr skp{s}", f"arg 64 ptr skc{s}", f"arg 72 u32 {n}", f"arg 76 u32 {n}", "arg 80 null", "arg 88 null"], nobar)


# ours' images: M < 192 the barrier-free _sx pair (serve/build), M >= 192 the plain _sxp pair (shipped or rolled)
SXP = QB
UPK, DNK = ("ergo_asm_moe_up_sxp", "ergo_asm_moe_dn_sxp") if SXP else ("ergo_asm_moe_up_sx", "ergo_asm_moe_dn_sx")
UPI = {"A": (SB, TEP4 / "asm"), "R": (IMG / "ref/roll", TEP4 / "asm")}
DNI = dict(UPI)
UPI["F"] = (FOLD, FOLD); DNI["F"] = (FOLD, FOLD)
UPI["AP"] = UPI["A"]; DNI["AP"] = DNI["A"]
UPI["X"] = (Path(a.gxp), Path(a.gxp)) if SXP else (Path(a.gx), Path(a.gx)); DNI["X"] = DNI["A"]
if a.serveimg and SXP:  # serve --moe-gx: the plain down counting live rows from TileTok (tilecnt poisoned below)
    DNI["X"] = (BMW / "serve/sxpt", BMW / "serve/sxpt")
UPI["XP"] = UPI["X"]; DNI["XP"] = DNI["A"]
if SXP:  # the plain down's TileCnt without QG: live rows per tile from TileTok (host side)
    for k in range(NL):
        _tt = np.fromfile(sp.dir / f"tt32_{k}.in", np.int32)[:L32[0] * 32].reshape(-1, 32)
        sp.buf(f"cntr_{k}", np.concatenate([(_tt >= 0).sum(1).astype(np.int32), np.zeros(MT32 - L32[0], np.int32)]))
ORD = {}
EXA, EXIMG = [], set()
for it in a.arm:
    nm_, v_ = it.split("="); u_, d_, o_ = v_.split(",")
    assert nm_ not in ("A", "G", "S", "R") and "." not in nm_ and o_ in ("base", "a", "b", "c", "d")
    UPI[nm_] = UPI["A"] if u_ == "ship" else (Path(u_), Path(u_))
    DNI[nm_] = DNI["A"] if d_ == "ship" else (Path(d_), Path(d_))
    ORD[nm_] = o_; EXA.append(nm_)
    if u_ != "ship" or d_ != "ship":
        EXIMG.add(nm_)
OV = {}
ov = lambda n: OV.get(n, n)


def shargs(k, kind, shm):
    return dict(shw=f"shw{'u' if kind == 'up' else 'd'}P{k}", shx="x" if kind == "up" else "shmidF", shmid="shmidF",
                shfl=("u64", 0), shm=("u32", shm), shrank=("u32", RANK), shslot=("u32", SLOT), shpad=("u32", 0),
                shdum="shdum", **{f"ib{p}": f"ib{p}" for p in range(4)})


def shargs_v2(k, kind, shm):
    return dict(shw=f"shw{'u' if kind == 'up' else 'd'}{'B' if a.wblk else ''}{k}", shx="x" if kind == "up" else "shmidF", shmid="shmidF", shfl="shflF",
                shm=("u32", shm), shrank=("u32", RANK), shslot=("u32", SLOT), shpad=("u32", 0),
                **{f"ib{p}": ("gpartF" if kind == "up" and p == 0 else f"ib{p}") for p in range(4)})


def ours_up(k, arm, nobar, ready, shm=0, bump=False):
    ki = iface(UPK, UPI[arm][1])
    c = {"tilee": f"te32_{k}", "tiletok": f"tt32_{k}", "meta": f"meta32_{k}", "max_tiles": MT32, "n_x_rows": M, "g": ("i64", 256)}
    gx = arm in ("X", "XP")
    args = dict(c, y=ov("inter"), ys=ov("inters"), x="xq" if gx else "xg", xs="xs" if gx else "xgs", w="wu" + cp(k),
                ws=("wu" + cp(k), WSR), wphase="wphase_wu" + cp(k))
    if not SXP:
        args.update(flags="flags")
        if not gx:
            args.update(ready=("rdy" if ready else ("u64", 0)))
        else:
            assert not ready
    else:
        assert not nobar and not ready
    if arm == "F":
        args.update(shargs(k, "up", shm))
    emit(UPI[arm][0] / f"{UPK}.bin", ki["BLOCK_X"], 256, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, UPK), nobar,
         epoch_off=ki.get("KA_EPOCH"), bump=bump)


def ours_dn(k, arm, nobar, shm=0):
    ki = iface(DNK, DNI[arm][1])
    c = {"tilee": f"te32_{k}", "tiletok": f"tt32_{k}", "meta": f"meta32_{k}", "max_tiles": MT32, "n_x_rows": M, "g": ("i64", 256)}
    args = dict(c, y=ov("y"), ys=("u64", 0), x=ov("inter"), xs=ov("inters"), w="wd" + cp(k), ws=("wd" + cp(k), WSR),
                wphase="wphase_wd" + cp(k), tilecnt=("cntz" if a.serveimg else f"cntr_{k}") if SXP and arm in ("X", "XP") else "cnt")
    if not SXP:
        args.update(flags="flags")
    else:
        assert not nobar
    if arm == "F":
        args.update(shargs(k, "dn", shm))
    emit(DNI[arm][0] / f"{DNK}.bin", ki["BLOCK_X"], 256, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, DNK), nobar,
         epoch_off=ki.get("KA_EPOCH"))


def qg(k):  # k_cb_moe_quant_gather_ergo, barrier (cb_disp_moe_asm_up r9d = 0 on both paths), ksp tier: ready flags
    pin, pout = ("lA", "lB") if k % 2 == 0 else ("lB", "lA")
    emit(SB / "k_cb_moe_quant_gather_ergo.bin", 256, M + (MT32 + 7) // 8, 8192, 128,
         ["arg 0 ptr x", f"arg 8 ptr sl_{k}", f"arg 16 ptr tt32_{k}", f"arg 24 ptr meta32_{k}", "arg 32 ptr xg", "arg 40 ptr xgs",
          "arg 48 ptr cnt", f"arg 56 ptr {pin}", "arg 64 ptr rdy", f"arg 72 u32 {M}", f"arg 76 u32 {M}", "arg 80 u32 5",
          f"arg 84 u32 {MT32}", "arg 88 u32 0", f"arg 92 u32 {ROWS32}", f"arg 96 ptr {pout}", "arg 104 u32 0", "arg 108 u32 0",
          "arg 112 null", "arg 120 null"], False, epoch_off=88, bump=True)


def gl_up(k, bump=True):
    ki = iface(GUP, TEP4 / "kernels")
    args = dict(y="interg", ys="intergs", x="xq", xs="xs", w="wu_g" + cp(k), ws="wu_gs" + cp(k), tilee=f"teg_{k}", tiletok=f"ttg_{k}",
                meta=f"metag_{k}", max_tiles=MTG, n_x_rows=M, global_scratch="flagsg", profile_scratch=("u64", 0))
    emit(SB / f"{GUP}.bin", 128, MTG * GUP_WG, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, GUP), False,
         epoch_off=ki["KA_PROFILE_SCRATCH"], bump=bump)


def gl_dn(k, nobar):
    ki = iface(GDN, TEP4 / "kernels")
    args = dict(y="yg", x="interg", xs="intergs", w="wd_g" + cp(k), ws="wd_gs" + cp(k), tilee=f"teg_{k}", tiletok=f"ttg_{k}",
                meta=f"metag_{k}", max_tiles=MTG, n_x_rows=M, global_scratch="flagsg", profile_scratch=("u64", 0))
    emit(SB / f"{GDN}.bin", 128, MTG * GDN_WG, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, GDN), nobar,
         epoch_off=ki["KA_PROFILE_SCRATCH"])


def up_gxp(k, nobar=False):  # the _sxp gather up (row-major inter scales, no flags), barrier
    ki = iface("ergo_asm_moe_up_sxp", Path(a.gxp))
    args = {"tilee": f"te32_{k}", "tiletok": f"tt32_{k}", "meta": f"meta32_{k}", "max_tiles": MT32, "n_x_rows": M, "g": ("i64", 256),
            "y": ov("inter"), "ys": ov("inters"), "x": "xq", "xs": "xs", "w": "wu" + cp(k), "ws": ("wu" + cp(k), WSR),
            "wphase": "wphase_wu" + cp(k)}
    emit(Path(a.gxp) / "ergo_asm_moe_up_sxp.bin", ki["BLOCK_X"], 256, ki["LDS"], ki["KARG_SIZE"],
         kargs_lines(ki, args, "ergo_asm_moe_up_sxp"), nobar, epoch_off=ki.get("KA_EPOCH"))


def gl_dn_x(k, iod, nobar):  # Gluon df down (stock or IOD) on our BM32 inter, flags prefilled with EPX
    nm = f"ergo_moe_dn_{GTX}_{'iod' if iod else 'df'}"
    ki = iface(nm, IOD / "src" if iod else TEP4 / "kernels")
    args = dict(y=ov("y"), x=ov("inter"), xs=ov("inters"), w=(f"wd_gi{XT}" if iod else "wd_g") + cp(k), ws="wd_gs" + cp(k),
                tilee=f"tex_{k}", tiletok=f"tt32_{k}", meta=f"metax_{k}", max_tiles=MTX, n_x_rows=M,
                global_scratch="flagsx", profile_scratch=("u64", EPX))
    if iod:
        args["wphase"] = f"wphase_wd_gi{XT}" + cp(k)
    emit((IOD / "bin" if iod else SB) / f"{nm}.bin", 128, MTX * NBX, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, nm), nobar)


def gl_dn_i(k, nobar):  # GP's own df down (Gluon tiles, flags from gl_up) with the IOD image (BMG == XT tiers only)
    nm = f"ergo_moe_dn_{GTX}_iod"
    ki = iface(nm, IOD / "src")
    args = dict(y="yg", x="interg", xs="intergs", w=f"wd_gi{XT}" + cp(k), ws="wd_gs" + cp(k), tilee=f"teg_{k}", tiletok=f"ttg_{k}",
                meta=f"metag_{k}", max_tiles=MTG, n_x_rows=M, global_scratch="flagsg", profile_scratch=("u64", 0),
                wphase=f"wphase_wd_gi{XT}" + cp(k))
    emit(IOD / "bin" / f"{nm}.bin", 128, MTG * NBX, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, nm), nobar,
         epoch_off=ki["KA_PROFILE_SCRATCH"])


def up16(k, nobar=False):  # BM=16 gather up on Gluon's m16 tiles (teg / ttg / metag), row-major scales, barrier
    ki = iface("ergo_asm_moe_up_sxp", Path(a.u16))
    args = {"tilee": f"te16_{k}", "tiletok": f"tt16_{k}", "meta": f"meta16_{k}", "max_tiles": MT16, "n_x_rows": M, "g": ("i64", 256),
            "y": ov("inter16"), "ys": ov("inters16"), "x": "xq", "xs": "xs", "w": "wu" + cp(k), "ws": ("wu" + cp(k), WSR),
            "wphase": "wphase_wu" + cp(k)}
    emit(Path(a.u16) / "ergo_asm_moe_up_sxp.bin", ki["BLOCK_X"], 256, ki["LDS"], ki["KARG_SIZE"],
         kargs_lines(ki, args, "ergo_asm_moe_up_sxp"), nobar, epoch_off=ki.get("KA_EPOCH"))


def dn16(k, iod, nobar):  # Gluon m16 df down (stock / IOD) on the BM16 up's inter, Gluon tiles, prefilled flags
    nm = f"ergo_moe_dn_m16_n128_k512_{'iod' if iod else 'df'}"
    ki = iface(nm, IOD / "src" if iod else TEP4 / "kernels")
    args = dict(y=ov("y16"), x=ov("inter16"), xs=ov("inters16"), w=("wd_gi16" if iod else "wd_g") + cp(k), ws="wd_gs" + cp(k),
                tilee=f"te16_{k}", tiletok=f"tt16_{k}", meta=f"meta16_{k}", max_tiles=MT16, n_x_rows=M,
                global_scratch="flags16", profile_scratch=("u64", 0x5A5A0001))
    if iod:
        args["wphase"] = "wphase_wd_gi16" + cp(k)
    emit((IOD / "bin" if iod else SB) / f"{nm}.bin", 128, MT16 * 64, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, nm), nobar)


def up16f(k, img=None, flags="flags16f"):  # BM=16 gather up + Gluon df flag words (epoch +112, bumped), barrier
    d = Path(img or a.u16f)
    ki = iface("ergo_asm_moe_up_sxp", d)
    assert ki["KA_FLAGS"] == 104 and ki["KA_EPOCH"] == 112
    args = {"tilee": f"te16_{k}", "tiletok": f"tt16_{k}", "meta": f"meta16_{k}", "max_tiles": MT16, "n_x_rows": M, "g": ("i64", 256),
            "y": ov("inter16"), "ys": ov("inters16"), "x": "xq", "xs": "xs", "w": "wu" + cp(k), "ws": ("wu" + cp(k), WSR),
            "wphase": "wphase_wu" + cp(k), "flags": flags, "epoch": ("u32", 0)}
    emit(d / "ergo_asm_moe_up_sxp.bin", ki["BLOCK_X"], 256, ki["LDS"], ki["KARG_SIZE"],
         kargs_lines(ki, args, "ergo_asm_moe_up_sxp"), False, epoch_off=112, bump=True)


def dn16f(k, nobar, flags="flags16f"):  # IOD m16 df down polling our up's flag words (epoch = PROFILE_SCRATCH, as GP's)
    nm = "ergo_moe_dn_m16_n128_k512_iod"
    ki = iface(nm, IOD / "src")
    args = dict(y=ov("y16"), x=ov("inter16"), xs=ov("inters16"), w="wd_gi16" + cp(k), ws="wd_gs" + cp(k),
                tilee=f"te16_{k}", tiletok=f"tt16_{k}", meta=f"meta16_{k}", max_tiles=MT16, n_x_rows=M,
                global_scratch=flags, profile_scratch=("u64", 0), wphase="wphase_wd_gi16" + cp(k))
    emit(IOD / "bin" / f"{nm}.bin", 128, MT16 * 64, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, nm), nobar,
         epoch_off=ki["KA_PROFILE_SCRATCH"])


def dn16c(k, nobar, flags="flags16f"):  # option 1: production m16 df down edited to read OUR cs_pack down (tools/patch_iod_cs.py)
    nm = "ergo_moe_dn_m16_n128_k512_iodc"
    idir = BMW / ("serve/iodc" if a.serveimg else "ref/iodc")
    ki = iface(nm, idir)
    assert ki["KARG_SIZE"] == 96 and ki["KA_WPHASE"] == 88
    args = dict(y=ov("y16"), x=ov("inter16"), xs=ov("inters16"), w="wd" + cp(k), ws=("wd" + cp(k), WSR),
                tilee=f"te16_{k}", tiletok=f"tt16_{k}", meta=f"meta16_{k}", max_tiles=MT16, n_x_rows=M,
                global_scratch=flags, profile_scratch=("u64", 0), wphase="wphase_wd" + cp(k))
    emit(idir / f"{nm}.bin", 128, MT16 * 64, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, nm), nobar,
         epoch_off=ki["KA_PROFILE_SCRATCH"])


def up32f(k, flags="flags32f"):  # BM=32 gather up (_sxp) + flag words (512 B a tile), epoch +112 bumped, barrier
    d = Path(a.u32f)
    ki = iface("ergo_asm_moe_up_sxp", d)
    assert ki["KA_FLAGS"] == 104 and ki["KA_EPOCH"] == 112
    args = {"tilee": f"te32_{k}", "tiletok": f"tt32_{k}", "meta": f"meta32_{k}", "max_tiles": MT32, "n_x_rows": M, "g": ("i64", 256),
            "y": ov("inter"), "ys": ov("inters"), "x": "xq", "xs": "xs", "w": "wu" + cp(k), "ws": ("wu" + cp(k), WSR),
            "wphase": "wphase_wu" + cp(k), "flags": flags, "epoch": ("u32", 0)}
    emit(d / "ergo_asm_moe_up_sxp.bin", ki["BLOCK_X"], 256, ki["LDS"], ki["KARG_SIZE"],
         kargs_lines(ki, args, "ergo_asm_moe_up_sxp"), False, epoch_off=112, bump=True)


def dn32f(k, nobar, flags="flags32f"):  # IOD m32 df down, poll patched to our 512-B-a-tile flags (tools/patch_poll512.py)
    nm = "ergo_moe_dn_m32_n256_k256_iodf"
    ki = iface(nm, BMW / "ref/iodf")
    args = dict(y=ov("y"), x=ov("inter"), xs=ov("inters"), w="wd_gi32" + cp(k), ws="wd_gs" + cp(k),
                tilee=f"te32_{k}", tiletok=f"tt32_{k}", meta=f"meta32_{k}", max_tiles=MT32, n_x_rows=M,
                global_scratch=flags, profile_scratch=("u64", 0), wphase="wphase_wd_gi32" + cp(k))
    emit(BMW / "ref/iodf" / f"{nm}.bin", 128, MT32 * 32, ki["LDS"], ki["KARG_SIZE"], kargs_lines(ki, args, nm), nobar,
         epoch_off=ki["KA_PROFILE_SCRATCH"])


def qb_layer(k, arm, sh, bm, body, q=True):  # cb_shq2_now = 1 (serve .moe_layer, M >= 192): R, queue-B SU/SD, [Q], TK, BK, MoE, NA
    r_gemm(k)
    if sh:
        lines.append("stage signobar 0")
        lines.extend(["queue 1", "stage wait 0"])
        su(k, False); sd(k, False)
        lines.extend(["stage sig 1", "queue 0"])
    if q:
        quant(True)
    r_topk(); r_bucket(bm)
    body()
    if sh:
        lines.append("stage wait 1")
        norm_add(arm)


FLOV = {}  # check runs: per-layer flag buffers


def scat16(k):
    emit(SCK, 256, M, 256, 64, [f"arg 0 ptr {ov('outA')}", f"arg 8 ptr {ov('y16')}", f"arg 16 ptr sl16_{k}", "arg 24 ptr tkw",
                                "arg 32 ptr enorm", f"arg 40 ptr te16_{k}", f"arg 48 u32 {M}", "arg 52 u32 0x2B8CBCCC",
                                "arg 56 u32 4", "arg 60 u32 0"], False)


def quant(nobar):
    emit(SB / "k_cb_quant_mxfp8_bf16_ergo.bin", 256, M, 0, 32, ["arg 0 ptr xq", "arg 8 ptr xs", "arg 16 ptr x", f"arg 24 u32 {M}"], nobar)


def scat(k, arm):
    yb, sl, te, sh = (ov("y"), f"sl_{k}", f"te32_{k}", 5) if arm != "G" else ("yg", f"slg_{k}", f"teg_{k}", BMG.bit_length() - 1)
    oa = ov("outA") if arm != "G" else "outG"
    emit(SCK, 256, M, 256, 64, [f"arg 0 ptr {oa}", f"arg 8 ptr {yb}", f"arg 16 ptr {sl}", "arg 24 ptr tkw", "arg 32 ptr enorm",
                                f"arg 40 ptr {te}", f"arg 48 u32 {M}", "arg 52 u32 0x2B8CBCCC", f"arg 56 u32 {sh}", "arg 60 u32 0"],
         False)


# router section pieces
def r_spin():  # M < 192: fused-router stand-in (bench_dec: spinf_v512, 257 waves x 32, LDS 20992, done count to meta[3])
    emit(KD / "spinf_v512.bin", 32, 257, 20992, 16, [f"arg 0 u32 {a.rt}", f"arg 8 ptr meta32_0 12"], False)


def r_gemm(k):  # M >= 192: B1 router logits (CB_DENSE DG_ROUTER, barrier)
    dense(RGI if RGI is not None else 19, "rlog", "x", f"gate{k}", "r", M, False)


def r_topk():  # B2 k_ergo_router, barrier
    emit(SB / "k_ergo_router.bin", 32, M, 0, 48, ["arg 0 ptr tkid", "arg 8 ptr tkwr", "arg 16 ptr rlog", "arg 24 u32 0",
                                                  "arg 28 u32 64", "arg 32 u32 0x403504F3", f"arg 36 u32 {M}", "arg 40 ptr rbias"], False)


def r_bucket(bm):  # B4t k_cb_moe_bucket_m32 / m64_ergo, barrier
    mt = MT32 if bm == 32 else MTG
    emit(SB / f"k_cb_moe_bucket_m{bm}_ergo.bin", 256, 64, 2048, 64,
         ["arg 0 ptr tkid", f"arg 8 ptr bk_te{bm}", f"arg 16 ptr bk_tt{bm}", f"arg 24 ptr bk_sl{bm}", f"arg 32 ptr bk_meta{bm}",
          f"arg 40 u32 {M}", f"arg 44 u32 {mt}", "arg 48 u32 0", "arg 52 u32 0", "arg 56 u64 0"], False)


def su(k, nobar):
    dense(SUI, "shmid", "x", f"shwu{k}", "u", NSH, nobar)


def sd(k, nobar):
    dense(SDI, "shy", "shmid", f"shwd{k}", "d", NSH, nobar)


def an():  # M < 192: shared AR + norm stand-in (bench_dec: spin_v64 M x 1024, LDS 512), no barrier
    emit(KD / "spin_v64.bin", 1024, M, 512, 16, [f"arg 0 u32 {a.ant}"], True)


def prefill():  # the other 3 ranks' partials -> this GPU's inbox (ib{RANK}), rows 0..M-1
    dst = [r for r in range(4) if r != RANK]
    emit(PFK, 1024, 3 * M, 0, 40, ["arg 0 ptr pfsrc"] + [f"arg {8 + 8 * i} ptr ib{RANK} {SLOT + (r << 24)}" for i, r in enumerate(dst)]
         + [f"arg 32 u32 {M}"], True)


def an_real(res="anres"):  # CK_AR1P_NORM (cb_disp_ar1p): inbox[0..3], res_io, rank, M, slot, lamp_err, spin, post_w.., out, addend
    emit(ANK, 1024, M, 512, 176, [f"arg {8 * p} ptr ib{p}" for p in range(4)] +
         [f"arg 72 ptr {res}", f"arg 80 u32 {RANK}", f"arg 84 u32 {M}", f"arg 88 u32 {SLOT}", "arg 92 u32 0", "arg 96 ptr lamp",
          "arg 104 u32 0", f"arg 108 u32 {a.anspin}", "arg 112 ptr postw", "arg 120 ptr postw", "arg 128 ptr postw",
          "arg 136 ptr postw", "arg 144 ptr anout", "arg 152 null"], True)


def sd_push(k, nobar):  # the shared down's push build (serve cb_ar_ps_now): Y = 0, +0x18.. = partial start in inbox p
    bm, nbn, sk, lds = DGG[SDI]
    grid = -(-NSH // bm) * nbn * sk
    emit(SB / f"{DGN[SDI]}_push.bin", 128, grid, lds, 96,
         ["arg 0 u64 0", "arg 8 ptr shmid", f"arg 16 ptr shwd{k}"] + [f"arg {24 + 8 * p} ptr ib{p} {PUSH_OFF}" for p in range(4)] +
         ["arg 56 ptr skpd", "arg 64 ptr skcd", f"arg 72 u32 {NSH}", f"arg 76 u32 {NSH}", "arg 80 null", "arg 88 null"], nobar)


ANRES = ["anres"]


def chain_fold(k, res="anres"):  # the MoE chain of arm F with the shared phases on (no router / SU)
    prefill(); qg(k); ours_up(k, "F", True, True, M); ours_dn(k, "F", True, M); an_real(res); scat(k, "F")


def norm_add(arm):  # M >= 192: CK_NORM_ADD_BF16 (.shtp_add), rows 0..n-1 of the scatter output += RMSNorm(shared rows)
    oa = ov("outA") if arm != "G" else "outG"
    emit(SB / "k_cb_ergo_norm_add_bf16_rows.bin", 256, NSH, 32, 32,
         [f"arg 0 ptr {oa}", "arg 8 ptr shy", "arg 16 ptr snorm", "arg 24 u32 0x3F800000", f"arg 28 u32 {HD}"], False)


def chain(k, arm):
    if arm == "X":  # quant, gather up (barrier, new epoch), down, scatter
        quant(False); ours_up(k, "X", False, False, bump=not SXP); ours_dn(k, "X", not SXP); scat(k, "X")
    elif arm == "G":
        gl_up(k); gl_dn(k, True); scat(k, "G")
    elif SXP:
        qg(k); ours_up(k, arm, False, False); ours_dn(k, arm, False); scat(k, arm)
    else:
        qg(k); ours_up(k, arm, True, True); ours_dn(k, arm, True); scat(k, arm)


def layer(case, k):
    arm, kind = case.split(".")
    if arm == "S":
        {"r": r_spin, "rg": lambda: r_gemm(k), "tk": r_topk, "bk32": lambda: r_bucket(32), "bkg": lambda: r_bucket(BMG),
         "su": lambda: su(k, False), "sd": lambda: sd(k, False), "an": lambda: emit(KD / "spin_v64.bin", 1024, M, 512, 16,
                                                                                      [f"arg 0 u32 {a.ant}"], False),
         "na": lambda: norm_add("A")}[kind]()
        return
    if arm == "GP" and kind == "L":
        r_spin(); su(k, True); prefill(); quant(True); gl_up(k); sd_push(k, True); an_real(ANRES[0]); gl_dn(k, True)
        scat(k, "G")
        return
    if arm == "AP" and kind == "L":
        r_spin(); su(k, True); prefill(); qg(k); ours_up(k, "AP", True, True); sd_push(k, True); an_real(ANRES[0])
        ours_dn(k, "AP", True); scat(k, "AP")
        return
    if arm in ("Y", "YI"):
        iod = arm == "YI"
        if kind == "L":  # SD(bar) orders the Gluon down after U16 (prefilled flags: the df poll passes at once)
            r_spin(); su(k, True); prefill(); quant(True); up16(k); sd_push(k, False); an_real(ANRES[0])
            dn16(k, iod, True); scat16(k)
        elif kind == "N":
            r_spin(); quant(True); up16(k); dn16(k, iod, False); scat16(k)
        elif kind == "C":
            quant(False); up16(k); dn16(k, iod, False); scat16(k)
        elif kind == "dn":
            dn16(k, iod, False)
        elif kind == "up":
            up16(k)
        else:
            raise SystemExit(case)
        return
    if QB and kind in ("L", "N") and arm in ("X", "G", "GI", "YF", "YF32", "YC"):
        sh = kind == "L"
        if arm == "X":
            qb_layer(k, arm, sh, 32, lambda: chain(k, "X"), q=False)
        elif arm == "G":
            qb_layer(k, arm, sh, BMG, lambda: (gl_up(k), gl_dn(k, True), scat(k, "G")))
        elif arm == "GI":
            assert BMG == XT
            qb_layer(k, arm, sh, BMG, lambda: (gl_up(k), gl_dn_i(k, True), scat(k, "G")))
        elif arm == "YF":  # bucket stand-in m32 (serve has no m16 bucket kernel above M 128)
            qb_layer(k, arm, sh, 32, lambda: (up16f(k), dn16f(k, True), scat16(k)))
        elif arm == "YC":
            qb_layer(k, arm, sh, 32, lambda: (up16f(k), dn16c(k, True), scat16(k)))
        else:
            qb_layer(k, arm, sh, 32, lambda: (up32f(k), dn32f(k, True), scat(k, "X")))
        return
    if arm == "YF32":
        fl = FLOV.get(k, "flags32f")
        if kind == "L":
            r_spin(); su(k, True); prefill(); quant(True); up32f(k, fl); sd_push(k, True); an_real(ANRES[0])
            dn32f(k, True, fl); scat(k, "X")
        elif kind == "N":
            r_spin(); quant(True); up32f(k, fl); dn32f(k, True, fl); scat(k, "X")
        elif kind == "C":
            quant(False); up32f(k, fl); dn32f(k, True, fl); scat(k, "X")
        elif kind in ("U", "up"):
            up32f(k, fl)
        else:
            raise SystemExit(case)
        return
    if arm in ("YF", "YFD", "YC"):  # flag up: GP/GI order, SD / AN beside the up (no barrier on SD), D polls our flag words
        img = a.u16fd if arm == "YFD" else a.u16f
        fl = FLOV.get(k, "flags16f")
        dn16f_ = dn16c if arm == "YC" else dn16f
        if kind == "L":
            r_spin(); su(k, True); prefill(); quant(True); up16f(k, img, fl); sd_push(k, True); an_real(ANRES[0])
            dn16f_(k, True, fl); scat16(k)
        elif kind == "N":
            r_spin(); quant(True); up16f(k, img, fl); dn16f_(k, True, fl); scat16(k)
        elif kind == "C":
            quant(False); up16f(k, img, fl); dn16f_(k, True, fl); scat16(k)
        elif kind == "U":  # safety run: the up alone
            up16f(k, img, fl)
        elif kind == "up":
            up16f(k, img, fl)
        elif kind == "dn":  # the down alone: the flags of this epoch from the .up batch before it
            dn16f_(k, False, fl)
        else:
            raise SystemExit(case)
        return
    if arm == "GI":
        assert BMG == XT
        if kind == "L":
            r_spin(); su(k, True); prefill(); quant(True); gl_up(k); sd_push(k, True); an_real(ANRES[0]); gl_dn_i(k, True)
            scat(k, "G")
        elif kind == "N":
            r_spin(); quant(True); gl_up(k); gl_dn_i(k, True); scat(k, "G")
        elif kind == "dn":
            gl_dn_i(k, False)
        else:
            raise SystemExit(case)
        return
    if arm in ("XG", "XI"):
        iod = arm == "XI"
        if kind == "L":  # SD(bar): the Gluon down does not wait for U, SD (after U) orders it
            r_spin(); su(k, True); prefill(); quant(True); up_gxp(k); sd_push(k, False); an_real(ANRES[0])
            gl_dn_x(k, iod, True); scat(k, "X")
        elif kind == "N":
            r_spin(); quant(True); up_gxp(k); gl_dn_x(k, iod, False); scat(k, "X")
        elif kind == "C":
            quant(False); up_gxp(k); gl_dn_x(k, iod, False); scat(k, "X")
        elif kind == "dn":
            gl_dn_x(k, iod, False)
        elif kind == "up":
            up_gxp(k)
        else:
            raise SystemExit(case)
        return
    if arm in ("X", "XP") and kind in ("L", "N"):
        assert not QB
        sh = kind == "L"
        r_spin()
        if arm == "X":
            quant(True)
            if sh:
                su(k, True)
            ours_up(k, "X", False, False, bump=True)
            if sh:
                sd(k, True); an()
        else:
            su(k, True); prefill(); quant(True); ours_up(k, "XP", False, False, bump=True); sd_push(k, True); an_real()
        ours_dn(k, "X", True); scat(k, "X")
        return
    if kind == "C":
        if arm == "G":
            quant(False)
        chain(k, arm)
    elif kind == "L" and arm == "F":
        r_spin(); chain_fold(k)
    elif kind == "L" and arm == "AP":
        r_spin(); su(k, True); prefill(); qg(k); ours_up(k, "AP", True, True); sd_push(k, True); an_real(); ours_dn(k, "AP", True)
        scat(k, "AP")
    elif kind in ("L", "N"):
        sh = kind == "L"
        if not QB:   # ergo_batch.asm .moe_layer with cb_rf_now = cb_sm_ov_now = cb_ar_ps_now = 1
            r_spin()
            if sh:
                su(k, True)
            o = ORD.get(arm, "base")
            if arm == "G":
                quant(True)
                gl_up(k)
                if sh:
                    sd(k, True); an()
                gl_dn(k, True)
            else:  # producers always ahead of their (spinning) consumers: QG -> U -> D, SU -> SD -> AN
                if sh and o == "d":
                    sd(k, False)  # barrier: after R and SU
                qg(k)
                if sh and o in ("a", "c"):
                    sd(k, True)
                if sh and o == "a":
                    an()
                ours_up(k, arm, True, True)
                if sh and o == "base":
                    sd(k, True); an()
                if sh and o in ("c", "d"):
                    an()
                ours_dn(k, arm, True)
                if sh and o == "b":
                    sd(k, True); an()
            scat(k, arm)
        else:        # cb_shq2_now = 1
            r_gemm(k)
            if sh:
                lines.append("stage signobar 0")
                lines.extend(["queue 1", "stage wait 0"])
                su(k, False); sd(k, False)
                lines.extend(["stage sig 1", "queue 0"])
            if arm == "G":
                quant(True)
            r_topk(); r_bucket(32 if arm != "G" else BMG)
            chain(k, arm)
            if sh:
                lines.append("stage wait 1")
                norm_add(arm)
    elif kind == "us":  # fold up alone, shared phase on
        ours_up(k, "F", False, False, M)
    elif kind == "ds":  # fold down alone, shared phase on (flags of this epoch from the F.us before it)
        ours_dn(k, "F", False, M)
    elif kind == "up":
        gl_up(k) if arm == "G" else ours_up(k, arm, False, False)
    elif kind == "dn":
        gl_dn(k, False) if arm == "G" else ours_dn(k, arm, False)
    elif kind == "qg":
        qg(k)
    elif kind == "q":
        quant(False)
    elif kind == "sc":
        scat(k, arm)
    else:
        raise SystemExit(f"bad case {case}")


# blocks: each down-alone right behind its arm's chain (no epoch bump between: flags == epoch for the polling downs)
BLK = {"A": ["A.L", "A.N", "A.C", "A.dn", "A.up", "A.qg", "A.sc"], "G": ["G.L", "G.N", "G.C", "G.dn", "G.up", "G.q", "G.sc"],
       "S": (["S.rg", "S.tk", "S.bk32"] + (["S.bkg"] if BMG != 32 else []) + ["S.su", "S.sd", "S.na"]) if QB
       else ["S.r", "S.su", "S.sd", "S.an"]}
if QB and a.roll:
    BLK["R"] = ["R.L", "R.N", "R.C", "R.dn", "R.up"]
assert not (EXA and QB)
for x_ in EXA:
    BLK[x_] = [f"{x_}.L", f"{x_}.N", f"{x_}.C", f"{x_}.dn", f"{x_}.up"] if x_ in EXIMG else [f"{x_}.L"]
assert not (a.roll and not QB)
BLK["X"] = ["X.L", "X.N", "X.C", "X.dn", "X.up", "X.q"]
BLK["XP"] = ["XP.L"]
BLK["GI"] = ["GI.L", "GI.N", "GI.dn"] if (a.gi and not QB) else []
BLK["Y"] = ["Y.L", "Y.N", "Y.C", "Y.dn", "Y.up"]
BLK["YI"] = ["YI.L", "YI.N", "YI.C", "YI.dn"]
BLK["YF"] = ["YF.L", "YF.N", "YF.C", "YF.up"]
BLK["XG"] = ["XG.L", "XG.N", "XG.C", "XG.dn", "XG.up"] if not QB else ["XG.C", "XG.dn", "XG.up"]
BLK["XI"] = ["XI.L", "XI.N", "XI.C", "XI.dn"] if not QB else ["XI.C", "XI.dn"]
if FOLD_ON:
    if a.withf:
        BLK["F"] = ["F.L", "F.N", "F.C", "F.dn", "F.up", "F.us", "F.ds"]
    BLK["AP"] = ["AP.L"]
    BLK["GP"] = ["GP.L"]
if a.chainonly:
    BLK = {"A": ["A.C", "A.dn", "A.up", "A.qg", "A.sc"], "X": ["X.C", "X.dn", "X.up", "X.q"],
           "G": ["G.C", "G.dn", "G.up", "G.q", "G.sc"], "XG": ["XG.C", "XG.dn", "XG.up"], "XI": ["XI.C", "XI.dn"]}
if a.sweep:
    GIOK = BMG == XT
    if QB:
        BLK = {"X": ["X.L", "X.N"], "G": ["G.L", "G.N"], "GI": ["GI.L", "GI.N"] if GIOK else [], "YF": ["YF.L", "YF.N"],
               "YF32": ["YF32.L", "YF32.N"], "YC": ["YC.L", "YC.N"]}
    else:
        BLK = {"X": ["XP.L", "X.N"], "G": ["GP.L", "G.N"], "GI": ["GI.L", "GI.N"] if GIOK else [], "YF": ["YF.L", "YF.N"],
               "YF32": ["YF32.L", "YF32.N"], "YC": ["YC.L", "YC.N"]}
if a.polltest:  # one layer: no up, flags 0, epoch 7: every workgroup times out (2^18 polls), stores 0xdead0000 | tile, goes on
    BLK = {b: [] for b in BLK}
    sp.buf("fl_pt", nbytes=FLW * 4)
    nm_ = "ergo_moe_dn_m16_n128_k512_iodc"; ki_ = iface(nm_, BMW / "serve/iodc")
    lines.append("stage clear")
    emit(BMW / "serve/iodc" / f"{nm_}.bin", 128, MT16 * 64, ki_["LDS"], ki_["KARG_SIZE"], kargs_lines(ki_, dict(
        y=ov("y16"), x=ov("inter16"), xs=ov("inters16"), w="wd", ws=("wd", WSR), tilee="te16_0", tiletok="tt16_0", meta="meta16_0",
        max_tiles=MT16, n_x_rows=M, global_scratch="fl_pt", profile_scratch=("u64", 7), wphase="wphase_wd"), nm_), False)
    lines.append("timestaged 1 1")
    lines.append("# case polltest")
    lines.append(f"dump fl_pt {sp.dir / 'pt_fl.out'}")
if a.table:
    YS = M <= 64
    BLK = {"G": (["G.L", "G.N"] if QB else ["GP.L", "G.N"]) + ["G.up", "G.dn"],
           "X": [] if YS else ((["X.L", "X.N"] if QB else ["XP.L", "X.N"]) + ["X.up", "X.dn"]),
           "YC": ["YC.L", "YC.N", "YC.up", "YC.dn"] if YS else [], "GI": [], "YF": [], "YF32": []}
order = []
if a.upflags:
    a.checkonly = True
if a.sweep and not a.checkonly:
    SW = [b for b in ("X", "G", "GI", "YF", "YF32", "YC") if BLK[b] and b not in a.skip.split(",")]
    for r in range(a.rounds):
        for b in SW + SW[::-1]:
            order += BLK[b]
elif not a.checkonly:
    for r in range(a.rounds):
        FX = [b for b in ("F", "AP", "X", "XP", "GP", "XG", "XI", "GI", "Y", "YI", "YF") if b in BLK and BLK[b]]
        for b in (["A"] + FX + ["G", "G"] + FX[::-1] + ["A"]):
            order += BLK[b]
for case in order:
    lines.append("stage clear")
    for k in range(NL):
        layer(case, k)
    lines.append("sleep 50")
    lines.append(f"timestaged 2 {a.iters}")
    lines.append(f"# case {case}")
CHK = [] if a.polltest else (["YF", "YFD", "YF32"] if a.upflags else ["G", "A", "X", "XI", "YI", "YF", "YF32", "YC"]) if a.sweep else ["YF", "YFD"] if a.upflags else ["A", "X", "G", "XG", "XI", "Y", "YI", "YF", "YFD"]
if FOLD_ON and "A" not in CHK and not a.upflags and not a.sweep:
    CHK = ["A"] + CHK
for arm in CHK:  # fresh outputs, one timestaged batch (1 warm + 1 iteration) of the NL-layer chain, dump
    if arm in ("YF", "YFD", "YF32", "YC"):  # per-layer flag buffers: each ends at its own layer's epoch
        for k in range(NL):
            FLOV[k] = f"fl_{arm}_{k}"; sp.buf(FLOV[k], nbytes=(FLW32 if arm == "YF32" else FLW) * 4)
    if arm in ("Y", "YI", "YF", "YFD", "YC"):
        OV.update(inter16=f"inter_{arm}", inters16=f"inters_{arm}", y16=f"y_{arm}", outA=f"outA_{arm}")
        sp.buf(OV["inter16"], nbytes=RG16 * ID, fill=0x7F); sp.buf(OV["inters16"], nbytes=RG16 * ID // 32, fill=0xFF)
        sp.buf(OV["y16"], nbytes=RG16 * HD * 2, fill=0xFF); sp.buf(OV["outA"], nbytes=M * HD * 2)
    elif arm != "G":  # (YF32: our BM32 buffers)
        OV.update(inter=f"inter_{arm}", inters=f"inters_{arm}", y=f"y_{arm}", outA=f"outA_{arm}")
        sp.buf(OV["inter"], nbytes=ROWS32 * ID, fill=0x7F); sp.buf(OV["inters"], nbytes=ROWS32 * ID // 32, fill=0xFF)
        sp.buf(OV["y"], nbytes=ROWS32 * HD * 2, fill=0xFF); sp.buf(OV["outA"], nbytes=M * HD * 2)
    lines.append("stage clear")
    for k in range(NL):
        layer(f"{arm}.{'U' if a.upflags else 'C'}", k)
    lines.append("timestaged 1 1")
    lines.append(f"# case check {arm}")
    if arm in ("YF", "YFD", "YF32", "YC"):
        for k in range(NL):
            lines.append(f"dump {FLOV[k]} {sp.dir / f'chk_{arm}_fl{k}.out'}")
        FLOV.clear()
    if arm in ("Y", "YI", "YF", "YFD", "YC"):
        for nm, o in (("inter16", "inter"), ("inters16", "inters"), ("y16", "y"), ("outA", "outA")):
            lines.append(f"dump {OV[nm]} {sp.dir / f'chk_{arm}_{o}.out'}")
    elif arm != "G":
        for nm in ("inter", "inters", "y", "outA"):
            lines.append(f"dump {OV[nm]} {sp.dir / f'chk_{arm}_{nm}.out'}")
    else:
        lines.append(f"dump outG {sp.dir / 'chk_G_outG.out'}")
        lines.append(f"dump interg {sp.dir / 'chk_G_inter.out'}"); lines.append(f"dump intergs {sp.dir / 'chk_G_inters.out'}")
    OV.clear()
if not SXP and "A" not in CHK and not a.upflags and not a.sweep:   # M < 192: the shipped chain's output too (outA of the last A.C is overwritten by A.L etc.)
    CHK.insert(0, "A")
    OV.update(outA="outA_A")
    sp.buf("outA_A", nbytes=M * HD * 2)
    lines.append("stage clear")
    for k in range(NL):
        layer("A.C", k)
    lines.append("timestaged 1 1")
    lines.append("# case check A")
    lines.append(f"dump outA_A {sp.dir / 'chk_A_outA.out'}")
    OV.clear()
ANCHK = ["AP", "GP"] if FOLD_ON and not a.chainonly and not a.upflags and not a.sweep else []
for arm in ANCHK:  # one timestaged batch of the full layer with its own AN output, then the inboxes
    sp.buf(f"anres_{arm}c", nbytes=M * HD * 4)
    ANRES[0] = f"anres_{arm}c"
    lines.append("stage clear")
    for k in range(NL):
        layer(f"{arm}.L", k)
    lines.append("timestaged 1 1")
    lines.append(f"# case ancheck {arm}")
    ANRES[0] = "anres"
    lines.append(f"dump anres_{arm}c {sp.dir / f'chk_{arm}_anc.out'}")
    lines.append(f"dump ib{(RANK + 1) % 4} {sp.dir / f'chk_{arm}_partc.out'} {PUSH_OFF} {M * 16384}")
    lines.append(f"dump ib{RANK} {sp.dir / f'chk_{arm}_ownc.out'} {SLOT} {4 << 24}")
OTH = (RANK + 1) % 4  # an inbox nobody consumes: holds the pushed partial after the run (the AN's own is restored)
if FOLD_ON and a.withf:
    OV.update(inter="inter_F", inters="inters_F", y="y_F", outA="outA_F")
    sp.buf(OV["inter"], nbytes=ROWS32 * ID, fill=0x7F); sp.buf(OV["inters"], nbytes=ROWS32 * ID // 32, fill=0xFF)
    sp.buf(OV["y"], nbytes=ROWS32 * HD * 2, fill=0xFF); sp.buf(OV["outA"], nbytes=M * HD * 2)
    lines.append("stage clear")
    for k in range(NL):
        chain_fold(k, "anres_F")
    lines.append("timestaged 1 1")
    lines.append("# case check F")
    for nm in ("inter", "inters", "y", "outA"):
        lines.append(f"dump {OV[nm]} {sp.dir / f'chk_F_{nm}.out'}")
    OV.clear()
    lines.append(f"dump shmidF {sp.dir / 'chk_F_mid.out'}")
    lines.append(f"dump ib{OTH} {sp.dir / 'chk_F_part.out'} {PUSH_OFF} {M * 16384}")
    lines.append(f"dump ib{RANK} {sp.dir / 'chk_F_own.out'} {SLOT} {4 << 24}")
    lines.append(f"dump anres_F {sp.dir / 'chk_F_an.out'}")
    lines.append("stage clear")  # AP: dense SU, SD push build, AN
    for k in range(NL):
        su(k, False); prefill(); sd_push(k, False); an_real("anres_AP")
    lines.append("timestaged 1 1")
    lines.append("# case check AP")
    lines.append(f"dump anres_AP {sp.dir / 'chk_AP_an.out'}")
    lines.append(f"dump shmid {sp.dir / 'chk_AP_mid.out'} 0 {M * 2048 * 2}")
    lines.append(f"dump ib{OTH} {sp.dir / 'chk_AP_part.out'} {PUSH_OFF} {M * 16384}")
    lines.append("stage clear")  # plain dense SD (serve's non-push build) -> shy
    for k in range(NL):
        su(k, False); sd(k, False)
    lines.append("timestaged 1 1")
    lines.append("# case check dense")
    lines.append(f"dump shy {sp.dir / 'chk_D_y.out'} 0 {M * 16384}")
    lines.append(f"dump lamp {sp.dir / 'chk_lamp.out'}")
    CHK_EXTRA = 3
else:
    CHK_EXTRA = 0
lines.append(f"dump flags {sp.dir / 'flags.out'}")
for c in ([""] if NCP == 1 else ["", "_b"]):
    for t_ in (16, 32):
        lines.append(f"dump wphase_wd_gi{t_}{c} {sp.dir / f'wph_gi{t_}{c}.out'}"); lines.append(f"dump agree_wd_gi{t_}{c} {sp.dir / f'agr_gi{t_}{c}.out'}")
if QB:
    lines.append(f"dump bk_meta32 {sp.dir / 'bk_meta32.out'}")
spec = sp.dir / "spec.txt"
spec.write_text("\n".join(lines) + "\n")
if a.dry:
    print(spec); raise SystemExit
_p = subprocess.run("rocm-smi --showpids", shell=True, capture_output=True, text=True).stdout
print("rocm-smi --showpids:", " ".join(l.strip() for l in _p.splitlines() if l.strip() and l[0].isdigit()) or "none", flush=True)
t0 = time.time()
r = subprocess.run(f"ulimit -c 0; exec {DATA / 'krun3'} {spec}", shell=True, capture_output=True, text=True,
                   env=dict(os.environ, HSA_COREDUMP_PATTERN="/dev/null", PLASM_GPU_BASE="0"))
(sp.dir / "krun.log").write_text(r.stdout + r.stderr)
print(f"krun rc {r.returncode} {time.time() - t0:.0f} s", flush=True)
if r.returncode:
    print(r.stdout[-3000:] + r.stderr[-3000:])
    raise SystemExit(f"krun failed ({r.returncode}) on {spec} (do not re-run a timed-out spec)")
tsl = [float(m.group(1)) for m in re.finditer(r"timestaged line \d+: ([\d.]+) us", r.stdout)]
assert a.polltest or len(tsl) == len(order) + len(CHK) + CHK_EXTRA + len(ANCHK), (len(tsl), len(order), len(CHK), CHK_EXTRA)
tsl = tsl[:len(order)]


def flagcheck(arm):  # every polled word (tiles < Meta[0], 128 words each) holds its layer's epoch; nothing else written
    nt, E, ok = (L32[0] if arm == "YF32" else L16[0]), [], True
    for k in range(NL):
        f_ = np.fromfile(sp.dir / f"chk_{arm}_fl{k}.out", np.uint32)
        pol, rest = f_[:nt * 128], f_[nt * 128:]
        e_ = int(pol[0]); E.append(e_)
        good = bool((pol == e_).all() and (rest == 0).all() and e_ >= 2)
        ok &= good
        print(f"FLAGCHECK {arm} layer {k}: polled words {pol.size} (tiles {nt}) all == epoch {e_}: {bool((pol == e_).all())} "
              f"(distinct {np.unique(pol).size}), words past the polled range nonzero {int((rest != 0).sum())}")
    inc = all(E[i] < E[i + 1] for i in range(NL - 1))
    print(f"FLAGCHECK {arm}: epochs {E} strictly increasing {inc}; {'PASS' if ok and inc else 'FAIL'}")
    return ok and inc


if a.polltest:
    f_ = np.fromfile(sp.dir / "pt_fl.out", np.uint32)
    ew = int(f_[MT16 * 128]); pol = f_[:MT16 * 128]
    ok = (ew >> 16) == 0xdead and (ew & 0xffff) < L16[0] and (pol == 0).all() and (f_[MT16 * 128 + 1:] == 0).all()
    print(f"POLLTEST error word {ew:#x} (tile {ew & 0xffff} of {L16[0]} live), flag words untouched {(pol == 0).all()}, "
          f"nothing else written {(f_[MT16 * 128 + 1:] == 0).all()}: {'PASS' if ok else 'FAIL'}; krun returned (the waves went on)")
    raise SystemExit(0 if ok else 1)
if a.upflags:
    r_ = [flagcheck(x_) for x_ in CHK]
    print("rows/expert max", int(cnt.max()))
    raise SystemExit(0 if all(r_) else 1)
res = {}
for c, t in zip(order, tsl):
    res.setdefault(c, []).append(t / NL)
X = LIVE * (HD + HS); I = LIVE * (ID + ID // 32); Y = LIVE * HD * 2
UB = {"up": ACT * W_E + X + I, "dn": ACT * W_E + I + Y}
print(f"unique bytes: up {UB['up']} ({UB['up'] / 1e6:.1f} MB), dn {UB['dn']} ({UB['dn'] / 1e6:.1f} MB)")
print(f"us a layer (mean of {2 * a.rounds} batches x {a.iters} iterations x {NL} layers; min in brackets)")
for c in dict.fromkeys(order):
    t = np.array(res[c])
    extra = ""
    w = c.split(".")[-1]
    if w in UB and c[0] != "S":
        extra = f"   {UB[w] / t.mean() / 1e6:6.2f} TB/s (min-time {UB[w] / t.min() / 1e6:6.2f})"
    print(f"  {c:6s} {t.mean():8.2f}  [{t.min():8.2f}]{extra}   all: " + " ".join(f"{v:.2f}" for v in t))
if order:
    mean = lambda c: float(np.mean(res[c]))
    for arm in [b for b in ["A", "R", "X"] + EXA + ["G", "XG", "XI", "Y"] if f"{b}.L" in res and f"{b}.N" in res and f"{b}.up" in res]:
        print(f"SUMMARY {arm}: layer {mean(arm + '.L'):.2f}  layer-no-shared {mean(arm + '.N'):.2f}  chain {(mean(arm + '.C') if arm + '.C' in res else float('nan')):.2f}  "
              f"shared cost (L - N) {mean(arm + '.L') - mean(arm + '.N'):+.2f}  up {UB['up'] / mean(arm + '.up') / 1e6:.2f} TB/s  "
              f"dn {UB['dn'] / mean(arm + '.dn') / 1e6:.2f} TB/s")
if order:
    for arm in [b for b in ("A", "X", "G", "XG", "XI", "Y", "YI") if f"{b}.C" in res]:
        ua = arm if f"{arm}.up" in res else ("Y" if arm == "YI" else "XG")
        print(f"CHAIN {arm}: chain {mean(arm + '.C'):.2f}  up {mean(ua + '.up'):.2f} us {UB['up'] / mean(ua + '.up') / 1e6:.2f} TB/s  "
              f"dn {mean(arm + '.dn'):.2f} us {UB['dn'] / mean(arm + '.dn') / 1e6:.2f} TB/s")
    for arm in [b for b in ("A", "AP", "X", "XP", "G", "GP", "XG", "XI", "GI", "Y", "YI", "YF") if f"{b}.L" in res]:
        nn = {"AP": "A", "XP": "X", "GP": "G"}.get(arm, arm)
        print(f"LAYER {arm}: L {mean(arm + '.L'):.2f}  N ({nn}.N) {mean(nn + '.N'):.2f}  shared cost {mean(arm + '.L') - mean(nn + '.N'):+.2f}")
    if "GP.L" in res:
        for o_ in [o_ for o_ in ("AP", "XP") if o_ + ".L" in res]:
            print(f"GP vs {o_}: L {mean('GP.L') - mean(o_ + '.L'):+.2f}")
if ANCHK:
    _bf = lambda u: (np.asarray(u).astype(np.uint32) << 16).view(np.float32)
    _rl2 = lambda p, q: float(np.linalg.norm(p - q) / max(np.linalg.norm(q), 1e-30))
    _pf = _bf(np.fromfile(sp.dir / "pfsrc.in", np.uint16).reshape(3, M, HD))
    _an = {}
    for arm in ANCHK:
        pp = np.fromfile(sp.dir / f"chk_{arm}_partc.out", np.uint16).reshape(M, HD)
        parts = [_bf(pp) if r == RANK else _pf[[q for q in range(4) if q != RANK].index(r)] for r in range(4)]
        br = ((parts[0] + parts[1]) + parts[2]) + parts[3]
        ref = br / np.sqrt((br * br).mean(1, keepdims=True) + 1e-12)
        an_ = np.fromfile(sp.dir / f"chk_{arm}_anc.out", np.float32).reshape(M, HD); _an[arm] = (an_, pp)
        own = np.fromfile(sp.dir / f"chk_{arm}_ownc.out", np.uint16).reshape(4, 1 << 23)[:, :M * HD].reshape(4, M, HD)
        rows_ok = (own == 0x8000).all(2).all(0)
        print(f"ANCHECK {arm}: AN vs numpy(own pushed partial + 3 prefilled) rel L2 {_rl2(an_, ref):.3g}, finite {np.isfinite(an_).all()}, "
              f"inbox rows restored (all 4 slots 0x8000) {rows_ok.mean() * 100:.1f}% of {M}, elements {(own == 0x8000).mean() * 100:.2f}%")
    if len(_an) == 2:
        (aA, pA), (aG, pG) = _an["AP"], _an["GP"]
        print(f"ANCHECK GP vs AP: AN rel L2 {_rl2(aG, aA):.3g}, bitwise equal {(aG.view(np.uint32) == aA.view(np.uint32)).mean() * 100:.2f}%; "
              f"pushed partial bitwise equal {(pG == pA).mean() * 100:.2f}%")
for c in ([""] if NCP == 1 else ["", "_b"]):
  for t_ in (16, 32):
    _m = int(np.fromfile(sp.dir / f"wph_gi{t_}{c}.out", np.uint64)[0]); _ag = np.fromfile(sp.dir / f"agr_gi{t_}{c}.out", np.uint32)[:32]
    print(f"IOD wd_gi{t_}{c}: chunk phase mask {_m:#018x}, vote agreement per-mille min {_ag.min()} mean {_ag.mean():.0f}")
fl = np.fromfile(sp.dir / "flags.out", np.uint32)
err = fl[MT32 * 128:MT32 * 128 + 2]
print(f"ours error words (dn, up): {err[0]:#x} {err[1]:#x}")
if QB:
    print(f"bucket m32 meta (real router routing, not used by the GEMMs): {np.fromfile(sp.dir / 'bk_meta32.out', np.uint32)[:4]}")


def ld(p):
    o = np.fromfile(p, np.uint16).astype(np.uint32) << 16
    return o.view(np.float32).reshape(M, HD)


oG = ld(sp.dir / "chk_G_outG.out")
for arm in [c for c in CHK if c != "G"]:
    oA = ld(sp.dir / f"chk_{arm}_outA.out")
    d = np.abs(oA - oG).max(); s = np.abs(oG).max()
    print(f"out{arm} vs outG (chain, layer {NL - 1}): max |diff| {d:.4g}, max |G| {s:.4g}, rel {d / max(s, 1e-30):.3g}, "
          f"finite {np.isfinite(oA).all()} {np.isfinite(oG).all()}, rows nonzero {int((oA != 0).any(1).sum())} {int((oG != 0).any(1).sum())}")
if a.sweep:
    for X_ in ("YF", "YF32", "YC"):
        flagcheck(X_)
    for X_, R_ in (("YF", "YI"), ("YF32", "XI"), ("YC", "YF"), ("YC", "YI"), ("X", "A")):  # same up + same IOD down with prefilled flags and a barrier
        print(f"SWEEPCHK {X_} vs {R_} (barrier, prefilled flags), bitwise: " + ", ".join(
            f"{nm} {'==' if (sp.dir / f'chk_{R_}_{nm}.out').read_bytes() == (sp.dir / f'chk_{X_}_{nm}.out').read_bytes() else 'DIFF'}"
            for nm in ("inter", "inters", "y", "outA")))
    if order:
        NN = {"XP": "X", "GP": "G"}
        rows = []
        for arm in [c.split(".")[0] for c in dict.fromkeys(order) if c.endswith(".L")]:
            L_, N_ = mean(arm + ".L"), mean(NN.get(arm, arm) + ".N")
            rows.append((L_, arm, N_))
            print(f"SWEEP S={M} {arm:5s} L {L_:8.2f}  N {N_:8.2f}  shared {L_ - N_:+7.2f}")
        rows.sort()
        print(f"SWEEP S={M} winner {rows[0][1]} (L {rows[0][0]:.2f}); " + ", ".join(f"{r[1]} {r[0] - rows[0][0]:+.2f}" for r in rows[1:]) +
              f"; rows/expert max {int(cnt.max())}, tiles16 {L16[0]} tiles32 {L32[0]} Gluon m{BMG} {LG[0]}, {'queue B' if QB else 'single queue'}")
    raise SystemExit(0)
if order:
    for x_ in [b for b in EXA if f"{b}.N" not in res]:  # order-only arms: no-shared layer = A.N
        print(f"SUMMARY {x_} (order {ORD[x_]}, shipped images): layer {mean(x_ + '.L'):.2f}  shared cost (L - A.N) "
              f"{mean(x_ + '.L') - mean('A.N'):+.2f}  vs A.L {mean(x_ + '.L') - mean('A.L'):+.2f}  vs G.L {mean(x_ + '.L') - mean('G.L'):+.2f}")
    for x_ in [b for b in EXA if f"{b}.N" in res]:
        print(f"NET {x_} (order {ORD[x_]}): vs A.L {mean(x_ + '.L') - mean('A.L'):+.2f}  vs G.L {mean(x_ + '.L') - mean('G.L'):+.2f}")
_xr = []
for nm in ("inter", "inters", "y", "outA"):
    r0 = (sp.dir / f"chk_XG_{nm}.out").read_bytes(); r1 = (sp.dir / f"chk_XI_{nm}.out").read_bytes()
    _xr.append(f"{nm} {'==' if r0 == r1 else f'DIFF ({int((np.frombuffer(r0, np.uint8) != np.frombuffer(r1, np.uint8)).sum())} bytes)'}")
print("IODCHECK XI (IOD Gluon down) vs XG (stock Gluon down), same X(gxp) inter, bitwise: " + ", ".join(_xr))
_yg = np.fromfile(sp.dir / "chk_XG_y.out", np.uint16)
print(f"IODCHECK XG y: {int((_yg != 0xFFFF).sum())} of {_yg.size} halves written (rows {L32[0] * 32} live-tile rows x {HD})")
if order and "XI.L" in res:
    print(f"IODNET XI vs XG: L {mean('XI.L') - mean('XG.L'):+.2f} N {mean('XI.N') - mean('XG.N'):+.2f} dn {mean('XI.dn') - mean('XG.dn'):+.2f}; "
          f"XI.L vs XP.L {mean('XI.L') - mean('XP.L'):+.2f} vs GP.L {mean('XI.L') - mean('GP.L'):+.2f}")
_tt = np.fromfile(sp.dir / f"ttg_{NL - 1}.in", np.int32)[:LG[0] * 16]
_live = _tt >= 0
for X_ in ("Y", "YI", "YF", "YFD"):
    for nm, w_ in (("inter", ID), ("inters", ID // 32)):
        g_ = np.fromfile(sp.dir / f"chk_G_{nm}.out", np.uint8)[:LG[0] * 16 * w_].reshape(-1, w_)
        y_ = np.fromfile(sp.dir / f"chk_{X_}_{nm}.out", np.uint8)[:LG[0] * 16 * w_].reshape(-1, w_)
        # the chk chains run layers k = 0..NL-1 with alternating relabels; the dumps hold layer NL-1 (same tiles as k=0 when NL even)
        eq_live = (g_[_live] == y_[_live]).all(1).mean() * 100
        eq_all = (g_ == y_).mean() * 100
        print(f"BM16CHECK {X_} {nm} vs Gluon df up (same tiles, same x): live rows bitwise equal {eq_live:.2f}% of {int(_live.sum())}, "
              f"all bytes of live tiles {eq_all:.3f}%")
for nm in ("inter", "inters", "y", "outA"):
    r0 = (sp.dir / f"chk_Y_{nm}.out").read_bytes(); r1 = (sp.dir / f"chk_YI_{nm}.out").read_bytes()
    print(f"BM16CHECK YI vs Y {nm}: {'==' if r0 == r1 else 'DIFF'}")
for X_ in ("YF", "YFD"):
    print(f"FLAGNET {X_} vs YI (prefilled flags, SD bar), bitwise: " + ", ".join(
        f"{nm} {'==' if (sp.dir / f'chk_YI_{nm}.out').read_bytes() == (sp.dir / f'chk_{X_}_{nm}.out').read_bytes() else 'DIFF'}"
        for nm in ("inter", "inters", "y", "outA")))
    flagcheck(X_)
if order and "YF.L" in res:
    print(f"FLAGNET YF.L {mean('YF.L'):.2f} N {mean('YF.N'):.2f} shared cost {mean('YF.L') - mean('YF.N'):+.2f}; YF.L vs XP {mean('YF.L') - mean('XP.L'):+.2f} "
          f"GP {mean('YF.L') - mean('GP.L'):+.2f} GI {mean('YF.L') - mean('GI.L'):+.2f} YI {mean('YF.L') - mean('YI.L'):+.2f} Y {mean('YF.L') - mean('Y.L'):+.2f}; "
          f"YF.up vs Y.up {mean('YF.up') - mean('Y.up'):+.2f}")
if order and "Y.L" in res:
    print(f"BM16NET: YI.L vs XP.L {mean('YI.L') - mean('XP.L'):+.2f}  vs GP.L {mean('YI.L') - mean('GP.L'):+.2f}  vs GI.L "
          f"{(mean('YI.L') - mean('GI.L')) if 'GI.L' in res else float('nan'):+.2f}; Y.up vs XG.up (BM32 gxp) {mean('Y.up') - mean('XG.up'):+.2f}")
for X_ in [c for c in CHK if c not in ("A", "G", "Y", "YI", "YF", "YFD")]:
    res_ = []
    for nm in ("inter", "inters", "y", "outA"):
        r0 = (sp.dir / f"chk_A_{nm}.out").read_bytes(); r1 = (sp.dir / f"chk_{X_}_{nm}.out").read_bytes()
        nd = int((np.frombuffer(r0, np.uint8) != np.frombuffer(r1, np.uint8)).sum())
        res_.append(f"{nm} {'==' if r0 == r1 else f'DIFF ({nd} bytes)'}")
    print(f"check {X_} vs shipped A (layer {NL - 1} buffers, bitwise): " + ", ".join(res_))

if FOLD_ON and a.withf:
    bf = lambda u: (np.asarray(u).astype(np.uint32) << 16).view(np.float32)
    def rne(f):
        u = np.ascontiguousarray(f, np.float32).view(np.uint32)
        return ((u + 0x7FFF + ((u >> 16) & 1)) >> 16).astype(np.uint16)
    rl2 = lambda p, q: float(np.linalg.norm(p - q) / max(np.linalg.norm(q), 1e-30))
    Wb = np.fromfile(shf, np.uint16)
    Wu, Wd = bf(Wb).reshape(2048, HD), bf(Wb).reshape(HD, 2048)
    X = bf(x[:M].astype(np.uint16))
    mid_ref = np.maximum(X @ Wu.T, 0) ** 2
    y_ref = bf(rne(mid_ref)) @ Wd.T
    mF = np.fromfile(sp.dir / "chk_F_mid.out", np.uint16).reshape(MTS * 32, 2048)[:M]
    mD = np.fromfile(sp.dir / "chk_AP_mid.out", np.uint16).reshape(M, 2048)
    pF = np.fromfile(sp.dir / "chk_F_part.out", np.uint16).reshape(M, HD)
    pA = np.fromfile(sp.dir / "chk_AP_part.out", np.uint16).reshape(M, HD)
    yD = np.fromfile(sp.dir / "chk_D_y.out", np.uint16).reshape(M, HD)
    print(f"shared up  mid: F vs numpy rel L2 {rl2(bf(mF), mid_ref):.3g}, dense SU vs numpy {rl2(bf(mD), mid_ref):.3g}, "
          f"F vs dense {rl2(bf(mF), bf(mD)):.3g}; F bitwise == dense: {(mF == mD).mean() * 100:.1f}% of values")
    print(f"shared down: F pushed partial vs numpy {rl2(bf(pF), y_ref):.3g}, SD push vs numpy {rl2(bf(pA), y_ref):.3g}, "
          f"plain SD vs numpy {rl2(bf(yD), y_ref):.3g}, F vs SD push {rl2(bf(pF), bf(pA)):.3g}; -0 (0x8000) in F partial: "
          f"{int((pF == 0x8000).sum())}, in SD push {int((pA == 0x8000).sum())}")
    own = np.fromfile(sp.dir / "chk_F_own.out", np.uint16).reshape(4, 1 << 23)[:, :M * HD]
    print(f"AN inbox (rank {RANK}, slot {a.slot}) after the run: rows restored to 0x8000: {(own == 0x8000).mean() * 100:.1f}%")
    pfv = bf(pf)
    parts = [bf(pF) if r == RANK else pfv[[q for q in range(4) if q != RANK].index(r)] for r in range(4)]
    br = ((parts[0] + parts[1]) + parts[2]) + parts[3]
    an_ref = br / np.sqrt((br * br).mean(1, keepdims=True) + 1e-12)
    aF = np.fromfile(sp.dir / "chk_F_an.out", np.float32).reshape(M, HD)
    aA = np.fromfile(sp.dir / "chk_AP_an.out", np.float32).reshape(M, HD)
    print(f"AN (sh_f32): F vs numpy(F partial) {rl2(aF, an_ref):.3g}, F vs AP {rl2(aF, aA):.3g}, finite {np.isfinite(aF).all()}")
    flF = np.fromfile(sp.dir / "flags.out", np.uint32)
    lamp = np.fromfile(sp.dir / "chk_lamp.out", np.uint32)
    _so = MT32 * 128 + 16
    print(f"lamp_err {lamp[0]:#x}, shared-up flags set {int((flF[_so:_so + MTS * 64] != 0).sum())} / {MTS * 64}")
    if order:
        for x_ in ("F", "AP"):
            print(f"NET {x_}: layer {mean(x_ + '.L'):.2f}  shared cost (L - {x_ if x_ == 'F' else 'A'}.N) "
                  f"{mean(x_ + '.L') - mean((x_ if x_ == 'F' else 'A') + '.N'):+.2f}  vs A.L {mean(x_ + '.L') - mean('A.L'):+.2f}  "
                  f"vs AP.L {mean(x_ + '.L') - mean('AP.L'):+.2f}  vs G.L {mean(x_ + '.L') - mean('G.L'):+.2f}")
    if (sp.dir / "chk_F_inter.out").exists():
        res_ = []
        for nm in ("inter", "inters", "y", "outA"):
            r0 = (sp.dir / f"chk_A_{nm}.out").read_bytes(); r1 = (sp.dir / f"chk_F_{nm}.out").read_bytes()
            res_.append(f"{nm} {'==' if r0 == r1 else 'DIFF'}")
        print("check F (shared on) vs shipped A (routed buffers, bitwise): " + ", ".join(res_))
