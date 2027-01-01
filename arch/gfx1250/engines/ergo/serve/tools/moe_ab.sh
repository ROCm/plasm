#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# MoE chain server A/B (tep4/README.md ("Serve MoE chain")): AgentX c64 and c32, ours (ERGO_MOE_ASM=1) vs Gluon (ERGO_MOE_ASM unset), one arm at a time
# through tools/agentx_run.sh (engine stopped by INT / TERM only). Stops at the first failing arm. Then tools/moe_ab_report.py.
#   OUTROOT=<dir of the run dirs> TAG=<run name> tools/moe_ab.sh     -> $OUTROOT/run_${TAG}_c{64,32}_{ours,gl}
set -u
SERVE=$(cd "$(dirname "$0")/.." && pwd)
P9=${P9:-/home/shaoclee/shaoclee-att-plsam/asm-gen/P9_ergo_serve}
OUTROOT=${OUTROOT:-$P9}
TAG=${TAG:-p14yc}
export MODEL_DIR=${MODEL_DIR:-/data2/Ergo} DRAFTER_DIR=${DRAFTER_DIR:-$P9/models/Ergo-dspark}
export PROXY=${PROXY:-$P9/openai_proxy_af9b093.py} HF_CACHE=${HF_CACHE:-$P9/hf_cache} DURATION=${DURATION:-600}
export HSA_COREDUMP_PATTERN=/dev/null
ST=$OUTROOT/run_${TAG}.status
cd "$SERVE"
for arm in 64:ours 64:gl 32:ours 32:gl; do
  c=${arm%%:*}; n=${arm##*:}
  if ! rocm-smi --showpids 2>/dev/null | grep -q "No KFD PIDs"; then echo "$(date -u +%T) KFD busy before c$c $n, stopping" >> $ST; exit 3; fi
  echo "$(date -u +%T) start c$c $n" >> $ST
  if [ $n = ours ]; then
    ERGO_MOE_ASM=1 CONC=$c OUT=$OUTROOT/run_${TAG}_c${c}_$n tools/agentx_run.sh > $OUTROOT/run_${TAG}_c${c}_$n.out 2>&1; r=$?
  else
    env -u ERGO_MOE_ASM CONC=$c OUT=$OUTROOT/run_${TAG}_c${c}_$n tools/agentx_run.sh > $OUTROOT/run_${TAG}_c${c}_$n.out 2>&1; r=$?
  fi
  echo "$(date -u +%T) done c$c $n rc=$r" >> $ST
  [ $r = 0 ] || exit $r
  sleep 20
done
echo ALLDONE >> $ST
