#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Dry server with the switch set of c64_env.sh: exact streams, every launch built, the staged index checked against the
# direct expansion every step. Then the same with parallel enqueue, and starts that must be refused.
B="$1"; LUT="$2"; M=${DSV41_MODEL:-/mnt/data/models/DeepSeek-V4.1-Flash}; fail=0; mkdir -p p2
export DSV41_WIDE_DECODE=64 DSV41_INDEX_CHECK=1
. ./c64_env.sh
serve() {  # log, blob dirs, server arguments
    local log=$1 dirs=$2; shift 2
    PORT=$((19100 + RANDOM % 400))
    ./dsv41_server_dry_p2 --model $M --lut "$LUT" --blobs "$dirs" --ctx 4096 --max-reqs 64 --pages 120000 --port $PORT --flags 63 \
        --big-prefill 1024 --readback 1 --synthetic-al 3.51 "$@" > $log 2>&1 &
    PID=$!
    for _ in $(seq 1 480); do sleep 0.5; grep -q "listening" $log && return 0; kill -0 $PID 2>/dev/null || return 1; done
    return 1
}
for cfg in "serial" "pipeline --host-threads 1" "parallel --par-enqueue 1 --host-threads 1"; do
    set -- $cfg; name=$1; shift; LOG=p2/server_dry_c64_$name.log
    if [ $name = serial ]; then export DSV41_PIPE_LAYERS=0 DSV41_KICK_PREFIX=0; else export DSV41_PIPE_LAYERS=1 DSV41_KICK_PREFIX=1; fi
    serve $LOG "$B" "$@" || { echo "$name: server did not start"; tail -n 5 $LOG; fail=1; continue; }
    PLEN=700 GEN=80 timeout 900 python3 dry_client.py $PORT 64 || fail=1
    kill -INT $PID; wait $PID || fail=1
    echo "$name:"; grep -E "steps \(|largest step|largest verify|step failed|index check" $LOG
    grep -q "at most 0 launches skipped" $LOG || { echo "launches skipped"; fail=1; }
    grep -qiE "step failed|index check.*(differ|fail)" $LOG && fail=1
    if [ $name != serial ]; then grep -qE "pipeline steps [1-9]" $LOG || { echo "no pipeline step"; fail=1; }; fi
    awk '/largest verify/{ok = ($6 + 0 > 32)} END{exit !ok}' $LOG || { echo "no verify step above 32 runs"; fail=1; }
done
unset DSV41_PIPE_LAYERS DSV41_KICK_PREFIX
# a missing or changed kernel stops the start
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
IFS=: read -ra D <<< "$B"
for f in k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt k_dsv41_router_r4_sort4_16x48 k_dsv41_select2_w3_top3_q12_s_filter; do
    for kind in missing changed; do
        rm -rf "$tmp/b"; mkdir "$tmp/b"
        for d in "${D[@]}"; do for b in "$d"/*.bin; do n=${b##*/}; [ -e "$tmp/b/$n" ] || cp "$b" "$tmp/b/"; done; done
        if [ $kind = missing ]; then rm "$tmp/b/$f.bin"; else printf '\1' | dd of="$tmp/b/$f.bin" bs=1 seek=0 conv=notrunc 2>/dev/null; fi
        if serve "$tmp/log" "$tmp/b"; then echo "$f $kind: started"; fail=1; kill -INT $PID
        elif grep -q "engine init" "$tmp/log"; then echo "$f $kind: refused ($(grep "engine init" "$tmp/log" | tail -n 1))"
        else echo "$f $kind: stopped for another reason"; tail -n 3 "$tmp/log"; fail=1; fi
        wait $PID
    done
done
[ $fail = 0 ] && echo SERVER_DRY_C64_OK || echo SERVER_DRY_C64_FAIL
exit $fail
