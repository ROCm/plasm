#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Mixed steps of prefill and decode (DSV41_RIDE) with the wide head (Makefile server-dry-test-ride). Dry mode, no
# kernels run: continuous admission, the production host switches, the index check of server_dry_r2k.sh, exact
# streams. The same load without DSV41_RIDE must have no big mixed step.
# CFGS: "streams, --max-running (0 = no limit, steps of 170), prompt, gen, big rows, extra" separated by |
B="$1"; LUT="$2"; BIN=${BIN:-./dsv41_server_dry_p2}; M=/mnt/data/models/DeepSeek-V4.1-Flash; fail=0; mkdir -p p2
CFGS=${CFGS:-"64 16 700 40 1024|64 32 900 60 1024 --synthetic-al 3.51|64 64 1500 40 1024 --big-prefill-mixed 512|200 170 300 60 1024 --synthetic-al 3.51|96 32 2100 30 512 --conf-sched 1|260 0 20 900 1024"}
IFS="|" read -ra CFGA <<< "$CFGS"
for cfg in "${CFGA[@]}"; do for ride in ${RIDES:-1 0}; do
    set -- $cfg; REQS=$1; RUN=$2; PLEN=$3; GEN=$4; BIG=$5; shift 5; EXTRA="$*"
    PORT=$((${PORT_BASE:-18900} + RANDOM % 90)); LOG=p2/server_dry_ride_${REQS}_${RUN}_${BIG}_$ride$TAG.log
    env DSV41_INDEX_STAGE=1 DSV41_INDEX_CHECK=1 DSV41_TILE_CACHE=1 DSV41_LOCAL_PIDS=1 DSV41_PAR_WIRE=1 DSV41_DECODE_RR=1 DSV41_EARLY_KICK=32 \
        DSV41_HEAD_WIDE=$((1 + ride)) DSV41_RIDE=$ride DSV41_WIDE_DECODE=$([ $RUN = 0 ] && echo 170 || { [ $RUN -gt 16 ] && echo $RUN || echo 0; }) DSV41_PREFILL_SHORT=${SHORT:-0} \
        $BIN --model $M --lut "$LUT" --blobs "$B" --ctx 4096 --max-reqs $REQS --max-running $RUN --pages 200000 --port $PORT --flags 63 \
        --big-prefill $BIG --host-threads 1 --par-enqueue 1 --readback 1 $EXTRA > $LOG 2>&1 &
    PID=$!
    for i in $(seq 1 240); do sleep 1; grep -q "listening" $LOG && break; kill -0 $PID 2>/dev/null || break; done
    PLEN=$PLEN GEN=$GEN timeout 900 python3 dry_client.py $PORT $REQS || fail=1
    kill -INT $PID; wait $PID || fail=1
    echo "$REQS streams, $RUN running, ride $ride $EXTRA:"; grep -E " steps \(|largest step|largest verify|big prefill steps|big mixed|step failed|index check" $LOG
    grep -q "at most 0 launches skipped" $LOG || { echo "launches skipped"; fail=1; }
    grep -q "step failed" $LOG && { echo "step failed"; fail=1; }
    n=$(sed -n 's/.*big mixed steps \([0-9]*\),.*/\1/p' $LOG)
    if [ $ride = 1 ]; then [ "${n:-0}" -gt 0 ] || { echo "no big mixed step"; fail=1; }; else [ -z "$n" ] || { echo "big mixed step without the switch"; fail=1; }; fi
done; done
[ $fail = 0 ] && echo SERVER_DRY_RIDE_OK || echo SERVER_DRY_RIDE_FAIL
exit $fail
