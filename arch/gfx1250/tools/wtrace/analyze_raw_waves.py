#!/usr/bin/env python3
"""analyze_raw_waves.py - Offline analyzer for per-wave timestamp raw wave dumps (.raw.bin + .waves.csv).

Verifies raw arena integrity against .waves.csv and computes per-slot (wave_index >> slot_shift)
wave timing breakdowns (e.g. slot_shift=7 -> 128-wave slots for CK37 GU / CK38 DN) for all
launches matching an optional kernel substring filter.
"""
import argparse
import collections
import csv
import struct
import sys
from pathlib import Path

LAUNCH_FMT = "<QQIIIIIIIIIIQ"  # 64-byte WtLaunch
LAUNCH_SZ = struct.calcsize(LAUNCH_FMT)
assert LAUNCH_SZ == 64


def load_raw(raw_path: Path):
    data = raw_path.read_bytes()
    if len(data) < 32 or data[:8] != b"PLASMRAW":
        raise SystemExit(f"bad PLASMRAW header in {raw_path}")
    ver_ngpus, n_launches, stride = struct.unpack_from("<QQQ", data, 8)
    version = ver_ngpus & 0xFFFFFFFF
    n_gpus = ver_ngpus >> 32
    if version != 1 or stride != LAUNCH_SZ:
        raise SystemExit(f"unsupported raw version={version} stride={stride}")
    off = 32
    used_slots = list(struct.unpack_from(f"<{n_gpus}Q", data, off))
    off += 8 * n_gpus
    launches = []
    for _ in range(n_launches):
        launches.append(struct.unpack_from(LAUNCH_FMT, data, off))
        off += LAUNCH_SZ
    arenas = []
    for g in range(n_gpus):
        nb = used_slots[g] * 16
        if off + nb > len(data):
            raise SystemExit(f"truncated raw arena for gpu {g}")
        arenas.append(memoryview(data)[off : off + nb])
        off += nb
    if off != len(data):
        raise SystemExit(f"raw file length mismatch: expected {off} B from header, got {len(data)} B")
    return n_gpus, used_slots, launches, arenas


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("raw_bin", type=Path)
    ap.add_argument("--waves-csv", type=Path, default=None)
    ap.add_argument("--kernel", default="", help="kernel name substring filter (default: all)")
    ap.add_argument("--slot-shift", type=int, default=7, help="slot = wave_index >> shift (default 7 = 128 waves)")
    ap.add_argument("--tick-ns", type=float, default=10.0, help="ns per GPU tick (default 10.0 = 100 MHz)")
    ap.add_argument("--max-print", type=int, default=12)
    args = ap.parse_args()

    n_gpus, used_slots, launches, arenas = load_raw(args.raw_bin)
    csv_path = args.waves_csv
    if csv_path is None:
        cand = Path(str(args.raw_bin).removesuffix(".raw.bin") + ".waves.csv")
        if cand.exists():
            csv_path = cand

    knames = {}
    csv_rows = []
    if csv_path and csv_path.exists():
        with csv_path.open() as f:
            csv_rows = list(csv.DictReader(f))
        for r in csv_rows:
            knames[int(r["idx"])] = r["kernel"]

    print(
        f"RAW_OK n_gpus={n_gpus} n_launches={len(launches)} "
        f"used_slots={used_slots} total_wave_bytes={sum(used_slots) * 16}"
    )

    if csv_rows and len(csv_rows) != len(launches):
        raise SystemExit(f"MISMATCH: raw n_launches={len(launches)} != csv rows={len(csv_rows)}")

    # Verify every raw launch matches .waves.csv and collect per-slot stats
    pair_st = struct.Struct("<QQ")
    verified_ok = 0
    slot_reports = []
    for idx, L in enumerate(launches):
        code_va, enq_tsc, gpu, step, tag, flags, gx, bx, wpg, n_waves, stamp_off, status, seq = L
        kname = knames.get(idx, f"0x{code_va:x}")
        if status != 0 or stamp_off == 0xFFFFFFFF:
            continue
        mv = arenas[gpu]
        base_b = stamp_off * 16
        min_s, max_e, n_wr = None, 0, 0
        slot_durs = collections.defaultdict(list)
        slot_max_e = collections.defaultdict(int)
        for w in range(n_waves):
            s, e = pair_st.unpack_from(mv, base_b + w * 16)
            if s != 0 and e != 0 and e >= s:
                n_wr += 1
                if min_s is None or s < min_s:
                    min_s = s
                if e > max_e:
                    max_e = e
                if not args.kernel or args.kernel in kname:
                    sl = w >> args.slot_shift
                    slot_durs[sl].append(e - s)
                    if e > slot_max_e[sl]:
                        slot_max_e[sl] = e
        if csv_rows:
            r = csv_rows[idx]
            assert int(r["n_written"]) == n_wr, f"idx={idx} n_written mismatch"
            if int(r["valid"]) == 1:
                assert int(r["min_start"]) == min_s and int(r["max_end"]) == max_e
                verified_ok += 1
        if n_wr == n_waves and (not args.kernel or args.kernel in kname) and len(slot_reports) < args.max_print:
            layer = tag & 0xFF
            parts = []
            for sl in sorted(slot_durs)[:8]:
                ds = slot_durs[sl]
                mean_us = (sum(ds) / len(ds)) * args.tick_ns / 1000.0
                rel_end_us = (slot_max_e[sl] - min_s) * args.tick_ns / 1000.0
                parts.append(f"s{sl}:mean={mean_us:.2f}us,end={rel_end_us:.2f}us")
            slot_reports.append(
                f"  idx={idx} g={gpu} step={step} L={layer} {kname} nw={n_waves} "
                f"dur={(max_e - min_s) * args.tick_ns / 1000.0:.2f}us | " + " ".join(parts)
            )

    print(f"RAW_VERIFY PASS: verified_valid_launches={verified_ok}")
    if slot_reports:
        print(f"Sample per-slot (shift={args.slot_shift}) breakdowns:")
        for line in slot_reports:
            print(line)


if __name__ == "__main__":
    main()
