#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# 512-stream host path with wide decode (Makefile server-dry-test-c512). Dry mode, no kernels: FIFO
# --max-running 128 with --batch-prefill, flags 63 (seed head), DSV41_WIDE_DECODE = the FIFO cap, big steps,
# the production host switches, the staged index checked against the direct expansion every step, exact
# streams. Then the same phase-2 server without DSV41_WIDE_DECODE (steps stay at 16 runs / 96 rows), a
# mutant, and the guards.
B="$1"; LUT="$2"; BIN=${BIN:-./dsv41_server_dry_p2}; CFGS=${CFGS:-"128 32 700 40 --synthetic-405|512 128 1500 48 --synthetic-405|320 128 200 200|340 170 100 200 --synthetic-405"}; M=/mnt/data/models/DeepSeek-V4.1-Flash; fail=0; mkdir -p p2
ENVS="${XENV:-} DSV41_INDEX_STAGE=1 DSV41_INDEX_CHECK=1 DSV41_TILE_CACHE=1 DSV41_LOCAL_PIDS=1 DSV41_PAR_WIRE=1 DSV41_DECODE_RR=1 DSV41_EARLY_KICK=32"
IFS="|" read -ra CFGA <<< "$CFGS"
for cfg in "${CFGA[@]}"; do   # streams, FIFO cap, prompt, gen, extra
    set -- $cfg; REQS=$1; RUN=$2; PLEN=$3; GEN=$4; shift 4; EXTRA="$*"
    PORT=$((${PORT_BASE:-18900} + RANDOM % 90)); LOG=p2/server_dry_c512_${REQS}_${RUN}${TAG}.log
    env $ENVS DSV41_WIDE_DECODE=$([ $RUN -gt 16 ] && echo $RUN || echo 0) $BIN --model $M --lut "$LUT" --blobs "$B" --ctx 4096 --max-reqs $REQS --max-running $RUN \
        --batch-prefill --pages 200000 --port $PORT --flags 63 --big-prefill 1024 --host-threads 1 --par-enqueue 1 --readback 1 \
        $EXTRA > $LOG 2>&1 &
    PID=$!
    for i in $(seq 1 240); do sleep 1; grep -q "listening" $LOG && break; kill -0 $PID 2>/dev/null || break; done
    PLEN=$PLEN GEN=$GEN timeout 1500 python3 dry_client.py $PORT $REQS || fail=1
    kill -INT $PID; wait $PID || fail=1
    echo "c$REQS FIFO $RUN $EXTRA:"; grep -E "FIFO allows|steps \(|largest step|largest verify|warning|step failed|index check|host us per step" $LOG
    grep -q "FIFO allows $RUN active sequences" $LOG || { echo "FIFO cap not set"; fail=1; }
    grep -q "at most 0 launches skipped" $LOG || { echo "launches skipped"; fail=1; }
    grep -q "step failed" $LOG && { echo "step failed"; fail=1; }
    # verify runs only (the largest step can be a prefill step): one step near the FIFO cap, >= 4 rows per run of it
    [ $RUN -gt 16 ] && { awk -v r=$RUN '/largest verify/{ok = ($4 + 0 >= 3 * r && $6 + 0 >= r * 3 / 4)} END{exit !ok}' $LOG || { echo "no verify step near the FIFO cap"; fail=1; }; }
    # the first decode after a refill has one row per run: few target rows, more than 96 draft rows
    case $REQS/$RUN in 128/32|512/128) awk '/largest verify/{ok = ($NF + 0 > 0)} END{exit !ok}' $LOG || { echo "no step with few target rows and many draft rows"; fail=1; };; esac
done
# without the switch the phase-2 server keeps verify steps at 16 runs / 96 rows
[ -z "$TAG" ] && { TAG=_off CFGS="64 16 900 40 --synthetic-405" bash "$0" "$B" "$LUT" > p2/off_run.log 2>&1 || { echo "wide-off run failed"; fail=1; }
    awk '/largest step/{ok = ($6 + 0 <= 16)} END{exit !ok}' p2/server_dry_c512_64_16_off.log && echo "phase-2 build without DSV41_WIDE_DECODE stays at 16 runs: PASS" || { echo "wide-off step above 16 runs"; fail=1; }; }
[ -n "$TAG" ] && exit $fail   # the mutant pass runs only the streams
# mutant: mid-prefill groups capped at 16 runs need more big prefill steps for the same work
TAG=_mut16 BIN=./p2/dry_p2_mut16 CFGS="512 128 1500 48 --synthetic-405" bash "$0" "$B" "$LUT" > p2/mut16_run.log 2>&1 || { echo "mutant run failed"; fail=1; }
a=$(sed -n 's/.*big prefill steps \([0-9]*\),.*/\1/p' p2/server_dry_c512_512_128.log); b=$(sed -n 's/.*big prefill steps \([0-9]*\),.*/\1/p' p2/server_dry_c512_512_128_mut16.log)
echo "big prefill steps at c512 FIFO 128: $a, mutant 16 runs: $b"
[ -n "$a" ] && [ -n "$b" ] && [ "$b" -gt "$a" ] && echo "mutant mid-prefill groups of 16: caught PASS" || { echo "mutant not caught"; fail=1; }
# mutants: decode capped at 96 rows as before; the fused shared expert above its 96 rows
TAG=_cap96 BIN=./p2/dry_p2_cap96 CFGS="512 128 1500 48 --synthetic-405" bash "$0" "$B" "$LUT" > p2/cap96_run.log 2>&1
grep -q "no verify step near the FIFO cap" p2/cap96_run.log && echo "mutant decode cap of 96 rows: caught PASS" || { echo "mutant cap96 not caught"; fail=1; }
TAG=_fuse BIN=./p2/dry_p2_fuse CFGS="128 32 700 40 --synthetic-405" bash "$0" "$B" "$LUT" > p2/fuse_run.log 2>&1
grep -q "step failed: M above the kernel limit" p2/fuse_run.log && echo "mutant fused shared expert above 96 draft rows: caught PASS" || { echo "mutant fuse not caught"; fail=1; }
# guards: refused before listening
./dsv41_server_dry --model $M --lut "$LUT" --blobs "$B" --max-reqs 512 --max-running 17 --batch-prefill --port 18999 > p2/guard16.log 2>&1
DSV41_WIDE_DECODE=17 ./dsv41_server_dry --model $M --lut "$LUT" --blobs "$B" --max-reqs 512 --big-prefill 1024 --flags 63 --port 18999 > p2/guard_env.log 2>&1
grep -q "DSV41_WIDE_DECODE must be 0 or 16..16 in this build" p2/guard_env.log && echo "default build refuses DSV41_WIDE_DECODE=17: PASS" || { echo "env guard FAIL"; fail=1; }
grep -q "needs --max-running 1..16 for one verify group" p2/guard16.log && echo "default build refuses FIFO 17 with batch prefill: PASS" || { echo "default guard FAIL"; fail=1; }
DSV41_WIDE_DECODE=170 ./dsv41_server_dry_p2 --model $M --lut "$LUT" --blobs "$B" --max-reqs 512 --max-running 171 --batch-prefill --big-prefill 1024 --flags 63 --port 18999 > p2/guard170.log 2>&1
DSV41_WIDE_DECODE=170 ./dsv41_server_dry_p2 --model $M --lut "$LUT" --blobs "$B" --max-reqs 512 --big-prefill 256 --flags 63 --port 18999 > p2/guard_big.log 2>&1
grep -q "DSV41_WIDE_DECODE=170 needs --big-prefill >= 1020" p2/guard_big.log && echo "wide decode refuses big steps below 6 rows per run: PASS" || { echo "big-prefill guard FAIL"; fail=1; }
grep -q "needs --max-running 1..170 for one verify group" p2/guard170.log && echo "phase-2 build refuses FIFO 171 with batch prefill: PASS" || { echo "phase-2 guard FAIL"; fail=1; }
[ $fail = 0 ] && echo SERVER_DRY_C512_OK || echo SERVER_DRY_C512_FAIL
exit $fail
