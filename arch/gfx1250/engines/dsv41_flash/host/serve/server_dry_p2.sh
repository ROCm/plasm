#!/bin/bash
# phase 2 host path (Makefile server-dry-test-p2): c512-style DSpark with verify steps above 16 runs, exact
# streams, every launch built, the staged index checked against the direct expansion every step (DSV41_WIDE_DECODE=170).
# Second config: --big-prefill 256 (engine max_m 256: <= 51 runs) with --conf-sched 1 and short prompts (narrow verifies,
# most streams decoding at once: > 51 runs fit 256 rows), so verify groups must also fit 5B <= max_m; without the clamp a group outgrows it.
B="$1"; LUT="$2"; M=/mnt/data/models/DeepSeek-V4.1-Flash; fail=0; mkdir -p p2
for cfg in "256 1024 120 600" "160 256 120 40 --conf-sched 1"; do   # streams, big rows, gen, prompt, extra
    set -- $cfg; REQS=$1; BIG=$2; GEN=$3; PLEN=$4; shift 4; EXTRA="$*"
    PORT=$((18900 + RANDOM % 90)); LOG=p2/server_dry_p2_$BIG.log
    DSV41_WIDE_DECODE=170 DSV41_INDEX_STAGE=1 DSV41_INDEX_CHECK=1 ./dsv41_server_dry_p2 --model $M --lut "$LUT" --blobs "$B" --ctx 2048 --max-reqs $REQS \
        --pages 160000 --port $PORT --flags 55 --big-prefill $BIG $EXTRA > $LOG 2>&1 &
    PID=$!
    for i in $(seq 1 240); do sleep 1; grep -q "listening" $LOG && break; kill -0 $PID 2>/dev/null || break; done
    PLEN=$PLEN GEN=$GEN timeout 900 python3 dry_client.py $PORT $REQS || fail=1
    kill -INT $PID; wait $PID || fail=1
    echo "big-prefill $BIG:"; grep -E "steps \(|largest step|step failed|index check" $LOG
    grep -q "at most 0 launches skipped" $LOG || { echo "launches skipped"; fail=1; }
    # seed-only steps stay <= 16 runs, so a larger step is a verify step above today's limit
    awk '/largest step/{ok = ($6 + 0 > 16)} END{exit !ok}' $LOG || { echo "no verify step above 16 runs"; fail=1; }
    awk '/ steps \(/{ok = ($6 + 0 > 0)} END{exit !ok}' $LOG || { echo "no verify steps"; fail=1; }
done
[ $fail = 0 ] && echo SERVER_DRY_P2_OK || echo SERVER_DRY_P2_FAIL
exit $fail
