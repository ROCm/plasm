#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# arch/gfx1151/tests/muse_glimmer/run_mg_q4k.sh - GPU test of the Muse Glimmer Q4_K x Q8_1 GEMMs on a Halo: builds
# gpu_test_mg_q4k, then runs it under gpu_run (../qwen4ctx/gpu_run.sh: GPU lock, timeout, queue-start retry):
#   1. k_q4k_wmma_b16, k_q4k_wmma_pf and k_q4k_dot bit-identical to the CPU float32 emulation at every default
#      shape and B, float64 check, all outputs written; with TIME=N also us/call and W GB/s;
#   2. plants (PLANT=0 skips): one doubled superblock scale must be caught everywhere.
# Blobs: KDIR (default the build_muse_glimmer.sh engine build) or B16= PF= DOT=; a missing blob fails the run.
# Extra args go to every run (e.g. --shapes, --bs). The runner counts failures itself, hence no `set -e`.
# Usage: [TIME=N] [PLANT=0] [KDIR=dir] [B16=..] [PF=..] [DOT=..] [OUT=dir] run_mg_q4k.sh [args]
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PORT="$(cd "$HERE/../../../.." && pwd)"
T="${OUT:-$PORT/arch/gfx1151/build/mg_tests}"
KDIR="${KDIR:-$PORT/arch/gfx1151/build/engine_mg/muse_glimmer/build}"
B16="${B16:-$KDIR/k_q4k_wmma_b16.bin}"
PF="${PF:-$KDIR/k_q4k_wmma_pf.bin}"
DOT="${DOT:-$KDIR/k_q4k_dot.bin}"
for f in "$B16" "$PF" "$DOT"; do
  [ -f "$f" ] || { echo "missing kernel blob $f (build: arch/gfx1151/tools/build_muse_glimmer.sh)"; exit 2; }
done
OUT="$T" bash "$HERE/build_mg_tests.sh" > /dev/null || { echo BUILD FAILED; exit 1; }
. "$HERE/../qwen4ctx/gpu_run.sh"
K=(--b16 "$B16" --pf "$PF" --dot "$DOT")
run() {
  gpu_run 900 "$T/gpu_test_mg_q4k" "$@"; local rc=$?
  [ $rc -le 1 ] && return $rc
  echo "RUN FAIL gpu_test_mg_q4k $* rc=$rc ($(gpu_rc_text $rc))"
  gpu_hung $rc && { echo "GPU hang: stop"; exit 4; }
  return $rc
}
fail=0
run "${K[@]}" ${TIME:+--time "$TIME"} "$@" || fail=1
[ "${PLANT:-1}" = 0 ] || run "${K[@]}" --plant "$@" || fail=1
[ $fail -eq 0 ] && echo "ALL MG_Q4K GPU TESTS PASS" || echo "MG_Q4K GPU TESTS FAILED"
exit $fail
