#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Compare the five TP4 projection/ring commits to their two-dispatch batch.

Run with --launch '.../g1.sh 2' --build serve/build --krun .../krun --work /tmp/...
The timer alternates both paths on common weights, excluding FC, norm and host
time. The combined 40 MiB weight set can stay in cache across repetitions.
"""

import argparse
import re
import shlex
import subprocess
from pathlib import Path

import numpy as np


def run(a):
    w = Path(a.work).resolve()
    w.mkdir(exist_ok=True, parents=True)
    spec = ["gpus 1", "on 0"]
    rng = np.random.default_rng(101)
    rows = [int(x) for x in a.rows.split(",")]
    assert rows and all(1 <= x <= 64 for x in rows)

    # BF16 round-down gives exact input values for the check.
    def data(name, x):
        x.tofile(w / name)
        spec.append(f"buf {name} {x.nbytes} file {w / name}")

    def bf(shape, scale=1):
        return ((rng.standard_normal(shape, dtype=np.float32) * scale).view(np.uint32) >> 16).astype(np.uint16)

    data("A", bf((64, 8192)))
    data("B", bf((5, 512, 8192), 0.01))
    data("N", bf((5, 128)))
    # Two alternating slots, crossing a window boundary in opposite order.
    meta = np.arange(64, dtype=np.uint64)
    pos = 3 * 32768 - 9 + meta // 2
    data("meta", (meta % 2 << 32) | pos)
    stride = 32768 * 512
    for path in ("old", "new"):
        for name, n in (("p", 5 << 21), ("t", 4096), ("c", 5 << 17), ("k", 10 * stride), ("v", 10 * stride)):
            spec.append(f"buf {name}{path} {n} " + ("zero" if name == "t" else "fill 171"))

    def add(path, m, stage):
        new = path == "new"
        mt = (m + 15) // 16
        sk = 16 if mt < 4 else 8

        def dispatch(proj, layers):
            n = len(layers)
            size = 64 if proj else 80
            grid = mt * 8 * sk if proj else m * 4
            name = (
                ("k_dsp_commit5_proj" if new else "k_cb_gemm_bf16_m16_n64_ab_sk")
                if proj
                else ("k_dsp_commit5_ring" if new else "k_dsp_qkv_rope_ring")
            )
            spec.extend(
                [
                    f"kernel {a.build}/{name}.bin",
                    "block 32",
                    f"grid {n * grid}",
                    f"lds {34560 if proj else 0}",
                    f"kargs {n * size}",
                ]
            )
            for j, i in enumerate(layers):
                c = f"ptr c{path} {i << 17}"
                args = (
                    {
                        0: c,
                        8: "ptr A",
                        16: f"ptr B {i << 23}",
                        24: m,
                        28: 512,
                        32: 8192,
                        36: sk,
                        48: f"ptr p{path} {i << 21}",
                        56: f"ptr t{path} {i << 7}",
                    }
                    if proj
                    else {
                        8: f"ptr k{path} {i * 2 * stride}",
                        16: f"ptr v{path} {i * 2 * stride}",
                        24: c,
                        32: f"ptr N {i * 256}",
                        40: f"ptr N {i * 256}",
                        48: "ptr meta",
                        56: m,
                        64: 2,
                        68: stride,
                    }
                )
                for off, x in args.items():
                    spec.append(f"arg {j * size + off} " + (f"u32 {x}" if isinstance(x, int) else x))
            spec.append("stage" if stage else "run")

        for layers in [range(5)] if new else [[i] for i in range(5)]:
            dispatch(True, layers)
            dispatch(False, layers)

    tags = []
    for m in rows:
        if a.time:
            for r in range(a.rep):
                for path in ("new", "old") if r % 2 else ("old", "new"):
                    spec.append("stage clear")
                    add(path, m, True)
                    spec.append("timestaged 6 60")
                    tags.append((m, path))
        for path in ("old", "new"):
            add(path, m, False)
            for name in ("c", "t"):
                spec.append(f"dump {name}{path} {w / name}.{path}.{m}")
            for name in ("k", "v"):
                for j in range(10):
                    for hi, off, length in [(0, 0, 24 * 512), (1, stride - 10 * 512, 10 * 512)]:
                        spec.append(f"dump {name}{path} {w / name}.{j}.{hi}.{path}.{m} {stride * j + off} {length}")
    f = w / "commit.spec"
    f.write_text("\n".join(spec) + "\n")
    if a.emit:
        return
    p = subprocess.run(shlex.split(a.launch) + [a.krun, str(f)], capture_output=True, text=True, check=False)
    (w / "krun.log").write_text(p.stdout + p.stderr)
    if p.returncode:
        print((p.stdout + p.stderr)[-1200:])
        raise SystemExit(p.returncode)
    t = re.findall(r"timestaged line \d+: ([\d.]+) us", p.stdout)
    assert len(t) == len(tags)
    for m in rows:
        old = list(w.glob(f"*.old.{m}"))
        assert len(old) == 42
        for file in old:
            assert file.read_bytes() == (w / file.name.replace(".old.", ".new.")).read_bytes(), file
        assert not any((w / f"t.new.{m}").read_bytes())
        c = np.fromfile(w / f"c.new.{m}", dtype=np.float32).reshape(5, 64, 512)[:, :m]
        assert np.isfinite(c).all() and np.min(c.std(axis=(1, 2))) > 0.2
        print(f"{m} rows, five projections, counters, both wrapped KV rings identical", end="")
        if a.time:
            x, y = [np.array([float(z) for tag, z in zip(tags, t) if tag == (m, path)]) for path in ("old", "new")]
            print(f", median us {np.median(x):.2f} -> {np.median(y):.2f}, paired delta {np.median(x - y):.2f}", end="")
        print(flush=True)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    for k in ("work", "build", "krun"):
        p.add_argument("--" + k, required=True)
    p.add_argument("--launch", default="")
    p.add_argument("--rows", default="1,4,7,15,16,17,28,32,33,48,49,56,64")
    p.add_argument("--time", action="store_true")
    p.add_argument("--rep", type=int, default=5)
    p.add_argument("--emit", action="store_true")
    run(p.parse_args())
