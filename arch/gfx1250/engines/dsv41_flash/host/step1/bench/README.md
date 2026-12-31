<!-- Copyright (C) 2026 Advanced Micro Devices, Inc. -->
<!-- SPDX-License-Identifier: MIT -->
# Test tools for the one-launch step

Build this directory separately. The serving build never invokes these tools.
Inputs are external. Use matching gfx1250 TP8 code objects, packed cases and a
checkpoint with the layout expected by src/c1_weights.c. Leave PLASM_KPROF
unset. GPU modes require dedicated devices and an explicit launch flag.

## CPU checks

Use a C11 compiler with OpenMP, Python 3.10+, and the ROCm HIP headers and
runtime for the live binaries. Set ROCM to override the toolkit prefix.

    make -j4 check
    make check-pair
    make check-session CASES="$CASE_ROOT"

The first target builds all three runners and a CPU stand-in. It exercises
mode guards, synthetic plan and file checks, cut opt-in and both stamp readers.
The second adds eight teardown scenarios on a local Unix socket pair, including
failed imports, missing peers and retained mappings. Neither starts a GPU.
The last target needs NumPy, readelf and external cases in 142000/ and 700000/
under CASE_ROOT. It builds without HIP and runs both traversal orders with
sparse buffers. It checks timing wraparound and detects changes to a selected
key and a candidate ID even with unchanged summary hashes. The stand-in
substitutes data and timings and cannot establish kernel correctness.

## Eight ranks

Use a plan with a target line per arm and an optional draft line directly
after each target. Fields are label, layer count, scratch bytes per lane,
layout and object prefix. Labels must be unique. A prefix expands to
PREFIX_r0.hsaco through PREFIX_r7.hsaco.

    ctl 40 0 tp8-fp4-psiq objects/target
    + ctl.draft 3 0 tp8-fp4-ps objects/draft

    build/c1_run_tp8 --check-only --plan plan --case "$CASE"
    build/c1_run_tp8 --dry --plan plan --case "$CASE"

The case needs a manifest with a case name and TP8 look tables. Preflight
checks the ELF headers and basic table geometry. A live run loads the full
case. Without a tray, --dry uses local mock devices. With a tray it runs the
mock exchange over TCP and requires both IPs.

For an allocated UALink pair, start one process per tray with identical
plans, cases and settings. Set TRAY to 0 for ranks 0–3 and 1 for ranks 4–7.
Supply both addresses on each tray. Use separate new output directories.
Leave visibility filters unset and use XNACK off.

    build/c1_run_tp8 --run --run-tp8-pair --tray "$TRAY" \
        --ip-a "$IP_A" --ip-b "$IP_B" --port "$PORT" \
        --model "$MODEL" --case "$CASE" --plan plan --out "$OUT" \
        --warm 2 --rounds 48 --repeat 2

Control-stream copies use pinned staging and bounded event polling.
Check completion and teardown on both trays. Case A enforces strict output
comparisons. Other cases can report changed outputs without a failing exit.
Compare hashes at equivalent starting states before accepting a result.

## Single-GPU loopback

Use rank-zero loopback objects. The stamp runner compares a control with an
instrumented target, preserving separate code-prefetch end addresses per arm.
Add --draft-ctl and --draft-stamp together for paired draft measurements.

    build/c1_stamp_1gpu --run-1gpu --model "$MODEL" --case "$CASE" \
        --target-ctl "$CONTROL" --target-stamp "$STAMPED" --out "$OUT"
    python3 stamp/analyze_stamps.py "$OUT/stamps_1gpu.bin"

Inspect the reported overhead flag even on success. The session runner
instead compares bins/{ctl,k7a,k9,k9a}.hsaco and a second load of ctl at
cases/{142000,700000}. Set MODEL and ROCR_VISIBLE_DEVICES to the checkpoint
directory and one local GPU index respectively. Unset HIP_VISIBLE_DEVICES
and C1_ROT. Use a fresh absolute directory for RESULTS. Each process owns
one traversal and requires readable KFD eviction counters.

    set -e
    mkdir "$RESULTS"
    for i in 0 1 2 3 4; do
        orders="fwd rev"
        if [ $((i % 2)) = 1 ]; then orders="rev fwd"; fi
        for order in $orders; do
            PICK_FILE="$RESULTS/$i-$order.picks" \
                build/session --run "$order" "$i" >"$RESULTS/$i-$order.log" 2>&1
        done
    done
    python3 analyze.py --results "$RESULTS"

## Optional diagnostics

No instrumentation or cut generation runs during the build. Use normal
Python execution with assertions enabled. The stamp scripts require matching
TP8 target and STOP draft Python generator sources and fresh output paths.

    python3 stamp/instrument_stamp.py "$TARGET_SRC" "$DRAFT_SRC" "$OUT"
    python3 stamp/instrument_l10.py "$TARGET_SRC" "$INNER_OUT"

Build the returned copies with the same generator settings as the control.
The first script creates target_stamp and draft_stamp. The second instruments
inner layer 10 sites on a separate target copy. Use analyze_l10_stamps.py
for that layout. For TP8 add --stamp-out DIR on both trays and pass the two
stamps_trayN.bin files together to the corresponding reader.

The cut scripts operate on one specific TP8 gate layout. They depend on the
original source line numbers, branches and instruction offsets. Work in a
scratch directory with orig/{target,draft}_rN.hsaco and matching asm/*.s
and asm/*.map files for all eight ranks. Use the same ROCm LLVM toolchain as
the originals. With TOOLS pointing to this directory's cuts subdirectory,
the per-object preparation for tag target_r0 is

    mkdir -p asm
    python3 "$TOOLS/co2s.py" orig/target_r0.hsaco asm/target_r0.s
    python3 "$TOOLS/mk_dbg_map.py" target_r0 "$TARGET_SRC" "$DEBUG" "$SCHEDULED"

DEBUG is a DWARF build before rescheduling. SCHEDULED is its stripped mirror
after the same scheduling pass as the original. Check operand differences
and stop on any round-trip failure or incompatible map. The scripts generate
and verify layer cuts, index and tail cuts, inner layer 10 cuts and draft
cuts respectively.

    for i in 1 2 3 4; do python3 "$TOOLS/pkg${i}_tp8.py" || exit 1; done

Use a matching cuts/pN/*.plan file from the scratch working directory. Both
trays must pass --allow-cuts explicitly. The first arm stays uncut. Truncated
arms skip checks for outputs that no longer exist. Never use their outputs
for correctness comparisons. Keep stamps and cuts separate. The optional
cuts/analyze_tp8.py reads an experiment directory containing per-tray CSVs
in out_pN_PLAN_CASE_TAG_t0 and out_pN_PLAN_CASE_TAG_t1 directories.
