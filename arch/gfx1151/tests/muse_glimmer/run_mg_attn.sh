#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# arch/gfx1151/tests/muse_glimmer/run_mg_attn.sh - GPU test of the Muse Glimmer decode attention on a Halo: builds
# gpu_test_mg_attn, then runs it under gpu_run (../qwen4ctx/gpu_run.sh: GPU lock, timeout, queue-start retry):
#   1. k_gqa_gate_q8 and k_gqa_dsk_s1 + k_gqa_splitkv_s2 against float64 (SWA and global; B = 1, 4 slots, 24),
#      all outputs written, the stage-1 partials against per-chunk float64 references;
#   2. plants (PLANT=0 skips): one changed K value must be caught everywhere it can be;
#   3. with TIME=N: us/call of both paths at B = 1.
# Blobs: KDIR (default the build_muse_glimmer.sh engine build) or GATE= S1= S2=; a missing blob fails the run.
# Extra args go to every run (e.g. --lc 6, --verbose). The runner counts failures itself, hence no `set -e`.
# Usage: [TIME=N] [PLANT=0] [KDIR=dir] [GATE=..] [S1=..] [S2=..] [OUT=dir] run_mg_attn.sh [args]
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PORT="$(cd "$HERE/../../../.." && pwd)"
T="${OUT:-$PORT/arch/gfx1151/build/mg_tests}"
KDIR="${KDIR:-$PORT/arch/gfx1151/build/engine_mg/muse_glimmer/build}"
GATE="${GATE:-$KDIR/k_gqa_gate_q8.bin}"
S1="${S1:-$KDIR/k_gqa_dsk_s1.bin}"
S2="${S2:-$KDIR/k_gqa_splitkv_s2.bin}"
for f in "$GATE" "$S1" "$S2"; do
  [ -f "$f" ] || { echo "missing kernel blob $f (build: arch/gfx1151/tools/build_muse_glimmer.sh)"; exit 2; }
done
OUT="$T" bash "$HERE/build_mg_tests.sh" > /dev/null || { echo BUILD FAILED; exit 1; }
. "$HERE/../qwen4ctx/gpu_run.sh"
K=(--gate "$GATE" --s1 "$S1" --s2 "$S2")
run() {
  gpu_run 1800 "$T/gpu_test_mg_attn" "$@"; local rc=$?
  [ $rc -le 1 ] && return $rc
  echo "RUN FAIL gpu_test_mg_attn $* rc=$rc ($(gpu_rc_text $rc))"
  gpu_hung $rc && { echo "GPU hang: stop"; exit 4; }
  return $rc
}
fail=0
run "${K[@]}" "$@" || fail=1
[ "${PLANT:-1}" = 0 ] || run "${K[@]}" --plant "$@" || fail=1
[ -n "${TIME:-}" ] && { run "${K[@]}" --time "$TIME" "$@" || fail=1; }
[ $fail -eq 0 ] && echo "ALL MG_ATTN GPU TESTS PASS" || echo "MG_ATTN GPU TESTS FAILED"
exit $fail
