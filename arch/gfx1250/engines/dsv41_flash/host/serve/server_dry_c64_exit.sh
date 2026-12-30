#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Dry server check for DSV41_MOE_GU_EXIT_ALL=1 and DSV41_ROUTER_V6_STORE={1,2}.
# CPU tests only, no GPU run yet.
set -u
B="$1"; LUT="$2"; M=${DSV41_MODEL:?set it to the model folder}; fail=0; mkdir -p p2
export DSV41_WIDE_DECODE=64 DSV41_INDEX_CHECK=1 DSV41_PIPE_LAYERS=0 DSV41_KICK_PREFIX=0
. ./c64_env.sh
export DSV41_MOE_GU_EXIT=1 DSV41_MOE_GU_EXIT_ALL=1

serve() {  # log, blob dirs, server arguments
    local log=$1 dirs=$2; shift 2
    PORT=$((19500 + RANDOM % 400))
    ./dsv41_server_dry_p2 --model "$M" --lut "$LUT" --blobs "$dirs" --ctx 4096 --max-reqs 64 --pages 120000 --port "$PORT" --flags 63 \
        --big-prefill 1024 --readback 1 --synthetic-al 3.51 "$@" > "$log" 2>&1 &
    PID=$!
    for _ in $(seq 1 480); do sleep 0.5; grep -q "listening" "$log" && return 0; kill -0 "$PID" 2>/dev/null || return 1; done
    return 1
}

for mode in 1 2; do
    export DSV41_ROUTER_V6_STORE=$mode
    LOG=p2/server_dry_c64_exit_m$mode.log
    serve "$LOG" "$B" || { echo "mode $mode: server did not start"; tail -n 5 "$LOG"; fail=1; continue; }
    PLEN=700 GEN=40 timeout 900 python3 dry_client.py "$PORT" 64 || fail=1
    kill -INT "$PID"; wait "$PID" || fail=1
    echo "mode $mode:"; grep -E "steps \(|largest step|largest verify|step failed|index check|EXIT_ALL|ROUTER_V6_STORE" "$LOG"
    grep -q "at most 0 launches skipped" "$LOG" || { echo "mode $mode: launches skipped"; fail=1; }
    grep -qiE "step failed|index check.*(differ|fail)" "$LOG" && fail=1
done

# Missing or modified new blobs must refuse startup
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
IFS=: read -ra D <<< "$B"
check_refuse() {
    local mode=$1 f=$2 kind=$3
    export DSV41_ROUTER_V6_STORE=$mode
    rm -rf "$tmp/b"; mkdir "$tmp/b"
    for d in "${D[@]}"; do for b in "$d"/*.bin; do n=${b##*/}; [ -e "$tmp/b/$n" ] || cp "$b" "$tmp/b/"; done; done
    if [ "$kind" = missing ]; then rm "$tmp/b/$f.bin"; else printf '\1' | dd of="$tmp/b/$f.bin" bs=1 seek=0 conv=notrunc 2>/dev/null; fi
    if serve "$tmp/log" "$tmp/b"; then echo "$f $kind: started"; fail=1; kill -INT "$PID"
    elif grep -q "engine init" "$tmp/log"; then echo "$f $kind: refused ($(grep "engine init" "$tmp/log" | tail -n 1))"
    else echo "$f $kind: stopped for another reason"; tail -n 3 "$tmp/log"; fail=1; fi
    wait "$PID"
}

for f in k_dsv41_moe_gu_w4a8_sh2_v5_n32_s2nb3_exit1 k_dsv41_moe_gu_w4a8_v6c_w15_s10_s2nb2_nt_exit1 k_dsv41_moe_gu_w4a8_r32_exit1 k_dsv41_router_v6_r6_16x48_winners; do
    for kind in missing changed; do check_refuse 1 "$f" "$kind"; done
done
for kind in missing changed; do check_refuse 2 k_dsv41_router_v6_r6_16x48_noscore "$kind"; done

[ "$fail" = 0 ] && echo SERVER_DRY_C64_EXIT_OK || echo SERVER_DRY_C64_EXIT_FAIL
exit "$fail"
