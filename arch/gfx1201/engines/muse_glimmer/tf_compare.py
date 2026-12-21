#!/usr/bin/env python3
"""Teacher-forced top-1 comparison.
tf_compare.py run <engine> <prompt.ids> <ref.tok> <out.json> [N]   (CLI engine, --no-dflash --tf N; needs PLASM_MODEL_DIR)
tf_compare.py cmp <a.json> <b.json> [gap_thresh]                     (agreement a vs b, near-tie check on mismatches)"""
import sys, struct, subprocess, os, json, tempfile
def f32(h): return struct.unpack("<f", struct.pack("<I", int(h, 16) & 0xFFFFFFFF))[0]
if sys.argv[1] == "run":
    eng, pids, ref, out = sys.argv[2:6]; N = int(sys.argv[6]) if len(sys.argv) > 6 else 512
    p = open(pids, "rb").read()
    r = [int(l.strip()[2:], 16) for l in open(ref) if l.startswith("T:")][:N]
    N = len(r) // 16 * 16; r = r[:N]
    fd, tmp = tempfile.mkstemp(suffix=".ids"); os.write(fd, p + struct.pack(f"<{N}I", *r)); os.close(fd)
    env = dict(os.environ, PLASM_MODEL_DIR=os.environ["PLASM_MODEL_DIR"])
    o = subprocess.run([eng, "--no-dflash", "--ids-file", tmp, "--tf", str(N), "1"], capture_output=True, text=True, env=env, timeout=900).stdout
    os.unlink(tmp)
    rows = [l.strip()[2:].split(":") for l in o.splitlines() if l.startswith("F:")]
    rows = [(int(a, 16), f32(b), f32(c)) for a, b, c in rows]
    # row j predicts r[j] (row 0 = prefill argmax), last row predicts beyond ref
    json.dump({"ref": r, "pred": [x[0] for x in rows], "top1": [x[1] for x in rows], "top2": [x[2] for x in rows]}, open(out, "w"))
    agree = sum(1 for j in range(N) if rows[j][0] == r[j])
    print(f"{out}: {len(rows)} rows, top1 == ref {agree}/{N}")
else:
    A = json.load(open(sys.argv[2])); B = json.load(open(sys.argv[3])); th = float(sys.argv[4]) if len(sys.argv) > 4 else 0.2
    n = min(len(A["pred"]), len(B["pred"]), len(A["ref"]) + 1) - 1
    mism = [j for j in range(n) if A["pred"][j] != B["pred"][j]]
    def gap(D, j): return D["top1"][j] - D["top2"][j] if j > 0 else float("nan")
    big = [j for j in mism if not (gap(A, j) < th or gap(B, j) < th)]
    print(f"agree {n - len(mism)}/{n} = {100.0 * (n - len(mism)) / n:.2f}%  mismatches {len(mism)}, non-near-tie (gap >= {th} in both) {len(big)}")
    for j in mism:
        print(f"  pos {j}: a={A['pred'][j]} gap_a={gap(A, j):.4f}  b={B['pred'][j]} gap_b={gap(B, j):.4f}")
