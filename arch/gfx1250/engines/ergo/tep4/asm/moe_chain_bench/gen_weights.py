"""Bench weights (rng 123) in $MOE_BENCH_DATA (setup.sh):
  wcache/{wu,wd}_{g,gs}.bin  Gluon shuffled W / WS (H.shuffle_w / shuffle_ws of the raw rng-123 weights)
  wfiles/{wu,wd}_cs.in             column-split layout (aid_pack.cs_pack of tep4/build/wcache_plain)"""
import os, sys
from pathlib import Path
import numpy as np
TEP4 = Path(__file__).resolve().parents[2]
DATA = Path(os.environ.get("MOE_BENCH_DATA", "/home/shaoclee/moe_bench_data"))
sys.path.insert(0, str(TEP4 / "hwtest")); sys.path.insert(0, str(TEP4 / "asm"))
import ergo_hwtest as H
from aid_pack import UNIT, cs_pack, sx_geom
HD, ID = H.H, H.I_DIM
WC = DATA / "wcache"; WC.mkdir(parents=True, exist_ok=True)
WCS = DATA / "wfiles"; WCS.mkdir(parents=True, exist_ok=True)
wr = np.random.default_rng(123)
R = {}
R["wu"] = wr.integers(0, 256, (64, ID, HD // 2), dtype=np.uint8); R["wus"] = wr.integers(118, 124, (64, ID, HD // 32), dtype=np.uint8)
R["wd"] = wr.integers(0, 256, (64, HD, ID // 2), dtype=np.uint8); R["wds"] = wr.integers(118, 124, (64, HD, ID // 32), dtype=np.uint8)
for nm, (n, k) in (("wu", (ID, HD)), ("wd", (HD, ID))):
    for sfx, fn, src in (("g", H.shuffle_w, nm), ("gs", H.shuffle_ws, nm + "s")):
        f = WC / f"{nm}_{sfx}.bin"
        fn(np.asarray(R[src])).tofile(f); print(f, f.stat().st_size, flush=True)
    p = WCS / f"{nm}_cs.in"
    plain = np.load(TEP4 / "build/wcache_plain" / f"{nm}_plain.npy", mmap_mode="r").reshape(64, n // 32, k // 128, UNIT)
    buf = cs_pack(np.asarray(plain)); assert buf.size == sx_geom(64, n, k)[3]
    buf.tofile(p); print(p, p.stat().st_size, flush=True)
    del buf, plain
