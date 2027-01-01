#!/bin/bash
# Full-S table of the frozen MoE chain (tep4/README.md "Serve MoE chain") vs the Gluon chain, shared expert alongside, from the serve-built images:
# YC (S <= 64) / X (gather up + _sx / _sxpt down) vs GP / G, + .up / .dn. GPU 0 (PLASM_GPU_BASE=0), each case once.
# CASES="7:9:0.8 ..." to pick cases; logs in $MOE_BENCH_DATA/logs/tb_<case>.log.
CB=$(cd "$(dirname "$0")" && pwd)
D=${MOE_BENCH_DATA:-/home/shaoclee/moe_bench_data}
for c in ${CASES:-7:9:0.8 32:31:0.9 64:40:0.8 96:48:0.8 128:56:0.8 160:60:0.8 192:64:0.8 224:64:0.8 448:64:0.8 1024:64:0.8}; do
  o=$(rocm-smi --showpidgpus 2>/dev/null | grep -vE "=====|ROCm|KFD PIDs")
  if echo "$o" | grep -qwE "0|GPU\[0\]|GPU 0"; then echo "GPU0 may be busy before $c (stopping, check by hand)"; echo "$o"; exit 3; fi
  python3 $CB/bench_moe_chain.py --case $c --sweep --serveimg --table --tag _tb > $D/logs/tb_${c//:/_}.log 2>&1; r=$?
  echo "$c rc $r"; grep -E "^SWEEP S=|SWEEPCHK (YC|X) |FLAGCHECK YC:" $D/logs/tb_${c//:/_}.log
  [ $r = 0 ] || exit $r
done
