#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# server_dry_sets.sh BLOBS LUT [NAME ...]: the runs of server_dry_sets.txt on the dry server (no kernel runs), with the index check of
# server_dry_r2k.sh. Checks: exact streams, no skipped launch, no failed step, the switches in the start line, the wanted number of running requests,
# a count above 0 for the switches that report one.
cd "$(dirname "$0")"; B="$1"; LUT="$2"; shift 2; T=server_dry_sets.txt; M=${MODEL:-/mnt/data/models/DeepSeek-V4.1-Flash}; fail=0; n=0; mkdir -p p2
expand() { local w o=; for w in $1; do case $w in @*) o="$o $(expand "$(sed -n "s/^${w#@}|\\(DSV41\\|@\\)/\\1/p" $T)")";; *) o="$o $w";; esac; done; echo "$o"; }
while IFS="|" read -r name bin reqs run plen gen extra vars; do
    case $bin in dry) x=./dsv41_server_dry;; p2) x=./dsv41_server_dry_p2;; r2k) x=./dsv41_server_dry_r2k;; *) continue;; esac
    [ $# = 0 ] || case " $* " in *" $name "*) ;; *) continue;; esac
    env=$(expand "$vars"); L=p2/server_dry_sets_$name.log; P=$((${PORT_BASE:-18700} + n % 90)); n=$((n + 1)); ctx=4096; case $extra in *--ctx*) ctx=;; esac
    env DSV41_INDEX_CHECK=1 $env $x --model $M --lut "$LUT" --blobs "$B" ${ctx:+--ctx $ctx} --max-reqs $reqs $([ $run = $reqs ] || echo --max-running $run) --pages 200000 --port $P --flags 63 $extra > $L 2>&1 < /dev/null & PID=$!
    for i in $(seq 1 480); do sleep 0.25; grep -q listening $L && break; kill -0 $PID 2>/dev/null || break; done
    ok=1; why=; kill -0 $PID 2>/dev/null || { ok=0; why="did not start: $(tail -n 1 $L)"; }
    [ $ok = 0 ] || { PLEN=$plen GEN=$gen timeout 900 python3 dry_client.py $P $reqs < /dev/null > $L.client 2>&1 || { ok=0; why="streams differ"; }; }
    [[ $why == "did not start"* ]] && { wait $PID; echo "FAIL $name: $why"; fail=1; continue; }
    kill -INT $PID 2>/dev/null; wait $PID || { ok=0; why="$why, exit code"; }
    grep -q "at most 0 launches skipped" $L || { ok=0; why="$why, launches skipped"; }
    grep -qE "step failed|index check.*(differ|fail)" $L && { ok=0; why="$why, failed step"; }
    line=$(grep '^server: active switches:' $L)
    for w in $env; do case $w in *=|*=0) ;; *) [[ " $line " == *" ${w#DSV41_} "* ]] || { ok=0; why="$why, $w not in the start line"; };; esac; done
    # a switch that is on must have done something
    did() { [[ " $env " =~ \ DSV41_$1=[1-9] ]] || return 0; local c=$(sed -nE "s/^server: $2.*/\1/p" $L); [ "${c:-0}" -gt 0 ] || { ok=0; why="$why, DSV41_$1 had no effect"; }; }
    did PAR '([0-9]+) launches started beside'; did SPLIT_LAYER 'split step: ([0-9]+) split'; did LAMPORT_OVERLAP '([0-9]+) seams started'; did RIDE 'big mixed steps ([0-9]+)'
    [ $plen -lt 9000 ] || did 'SELECT[196]*' 'index selection: ([0-9]+) single'
    v=$(sed -n 's/^server: largest verify [0-9]* rows, \([0-9]*\) runs.*/\1/p' $L); [ "${v:-0}" -ge $((run * 3 / 4)) ] || { ok=0; why="$why, only ${v:-0} running"; }
    [ $ok = 1 ] && echo "PASS $name: $(tail -n 2 $L.client | head -n 1), $(grep -oE 'largest step [0-9]+ rows' $L), $v decoding together" || { echo "FAIL $name: $why"; fail=1; }
done < <(grep -v '^#' $T)
[ $fail = 0 ] && [ $n -gt 0 ] && echo "$n runs, SERVER_DRY_SETS_OK" || { echo SERVER_DRY_SETS_FAIL; exit 1; }
