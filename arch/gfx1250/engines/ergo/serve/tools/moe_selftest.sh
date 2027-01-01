#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# 4-GPU selftest of both MoE chains (tep4/README.md ("Serve MoE chain")): the 600-token seed-600 prompt, 8 tokens, ERGO_MOE_ASM=1 then unset; each
# run once, compared with the tokens on file (2027-01-01, the A/B build). Logs, dumps and peak GPU0 VRAM in OUT.
#   OUT=<dir> tools/moe_selftest.sh [ours|gl|both]
set -u
SERVE=$(cd "$(dirname "$0")/.." && pwd)
B=${BUILD:-$SERVE/build}
OUT=${OUT:?output directory}
MODEL_DIR=${MODEL_DIR:-/data2/Ergo}
mkdir -p "$OUT"
export HSA_COREDUMP_PATTERN=/dev/null; ulimit -c 0
[ -s "$OUT/p600.txt" ] || python3 -c "
import random; random.seed(600); print(' '.join(str(random.randint(1000,150000)) for _ in range(600)))" > "$OUT/p600.txt"
declare -A EXP=([ours]="9 9 248 1 7155 554 971 614" [gl]="9 9 248 1 7155 15019 61442 1390")
run() {  # run ours|gl
  ( m=0; while true; do u=$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 )); [ $u -gt $m ] && m=$u && echo $m > $OUT/$1.vram; sleep 2; done ) & sp=$!
  if [ $1 = ours ]; then
    ERGO_MOE_ASM=1 "$B/ergo_serve_kfd" "$MODEL_DIR" 65 4 --kern-dir "$B" --dump "$OUT/$1.f32" --selftest 8 $(cat "$OUT/p600.txt") > "$OUT/$1.log" 2>&1
  else
    env -u ERGO_MOE_ASM "$B/ergo_serve_kfd" "$MODEL_DIR" 65 4 --kern-dir "$B" --dump "$OUT/$1.f32" --selftest 8 $(cat "$OUT/p600.txt") > "$OUT/$1.log" 2>&1
  fi
  local r=$?; kill $sp
  local tok=$(grep -oE "^TOK [0-9]+ [0-9]+" "$OUT/$1.log" | awk '{print $3}' | tr '\n' ' ' | sed 's/ $//')
  local med=$(grep -oE "^TOK [1-9][0-9]* [0-9]+ us=[0-9]+" "$OUT/$1.log" | sed 's/.*us=//' | sort -n | awk '{a[NR]=$1} END {print a[int((NR+1)/2)]}')
  grep -m1 "MoE chain" "$OUT/$1.log"
  echo "$1: rc=$r tokens [$tok] expected [${EXP[$1]}] $([ "$tok" = "${EXP[$1]}" ] && echo MATCH || echo MISMATCH), median decode ${med} us, peak GPU0 VRAM $(cat $OUT/$1.vram) MiB"
}
case ${1:-both} in ours) run ours ;; gl) run gl ;; both) run ours; sleep 20; run gl ;; esac
