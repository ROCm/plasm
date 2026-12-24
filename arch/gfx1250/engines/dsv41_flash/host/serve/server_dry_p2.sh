#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# phase 2 host path (Makefile server-dry-test-p2): c512-style DSpark with verify steps above 16 runs, exact
# streams, every launch built, the staged index checked against the direct expansion every step. Configs: 170 runs with
# 1024 row steps; 42 runs, the most that --big-prefill 256 allows (6 rows per run), with --conf-sched 1 (narrow verifies);
# 170 runs with --conf-sched 1.
B="$1"; LUT="$2"; M=/mnt/data/models/DeepSeek-V4.1-Flash; fail=0; mkdir -p p2
for cfg in "256 1024 120 600 170" "160 256 120 40 42 --conf-sched 1" "256 1024 120 300 170 --conf-sched 1 --conf-model 7000,60"; do   # streams, big rows, gen, prompt, runs, extra
    set -- $cfg; REQS=$1; BIG=$2; GEN=$3; PLEN=$4; WIDE=$5; shift 5; EXTRA="$*"
    PORT=$((${PORT_BASE:-18900} + RANDOM % 90)); LOG=p2/server_dry_p2_${BIG}_$WIDE$([ -n "$EXTRA" ] && echo _conf).log
    DSV41_WIDE_DECODE=$WIDE DSV41_INDEX_STAGE=1 DSV41_INDEX_CHECK=1 ./dsv41_server_dry_p2 --model $M --lut "$LUT" --blobs "$B" --ctx 2048 --max-reqs $REQS \
        --pages 160000 --port $PORT --flags 55 --big-prefill $BIG $EXTRA > $LOG 2>&1 &
    PID=$!
    for i in $(seq 1 240); do sleep 1; grep -q "listening" $LOG && break; kill -0 $PID 2>/dev/null || break; done
    PLEN=$PLEN GEN=$GEN timeout 900 python3 dry_client.py $PORT $REQS || fail=1
    kill -INT $PID; wait $PID || fail=1
    echo "big-prefill $BIG, $WIDE runs $EXTRA:"; grep -E "steps \(|largest step|largest verify|confidence|warning|step failed|index check" $LOG
    grep -q "at most 0 launches skipped" $LOG || { echo "launches skipped"; fail=1; }
    awk '/largest verify/{ok = ($6 + 0 > 16)} END{exit !ok}' $LOG || { echo "no verify step above 16 runs"; fail=1; }
    awk '/ steps \(/{ok = ($6 + 0 > 0)} END{exit !ok}' $LOG || { echo "no verify steps"; fail=1; }
done
[ $fail = 0 ] && echo SERVER_DRY_P2_OK || echo SERVER_DRY_P2_FAIL
exit $fail
