#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
#
# dry_test_tp8.sh: two dry servers on this host play the two trays: the link over loopback, receive memory in shared memory,
# a thread instead of the four GPUs of each (step1_standin.c). No device. Settings as in dry_test.sh, and
#   SET=FILE       the object set (step1_tp8_set.h); SEG=FILE the seg-copy blob; LOGS=DIR; CASES="name name" runs these alone
cd "$(dirname "$0")/../serve" || exit 1
ulimit -c 0
M=${MODEL:-/mnt/data/models/DeepSeek-V4.1-Flash}; LUT=${LUT:?}; B=${BLOBS:?}; SEG=${SEG:?}; SET=${SET:?}; LOGS=${LOGS:-../step1/build}; P=${PORT_BASE:-21300}; fail=0; n=0
BIN=./dsv41_server_dry_tp8; C=../step1/tp8_client.py
ARGS="--model $M --lut $LUT --blobs $B --seg-blob $SEG --ctx 4096 --max-reqs 4 --max-running 1 --flags 55 --readback 1 --step1-rot 3,3,3,3 --step1-fast-host 1"
ENV="DSV41_KV4=1 DSV41_STEP1=1 DSV41_STEP1_GUARD_STEPS=4 DSV41_STEP1_WIDEN_ACTIVE=1 DSV41_STEP1_SET=$SET"
bad() { echo "FAIL $T: $1"; ok=0; fail=1; }
want() { grep -qE -- "$2" $L.$1.log || bad "tray $1: no line '$2'"; }
none() { grep -qE -- "$2" $L.$1.log && bad "tray $1: line '$2'"; }
tray() { local t=$1; shift; env $ENV $1 $BIN $ARGS $2 --tp8-link 127.0.0.1:$P > $L.$t.log 2>&1 < /dev/null & PID[$t]=$!; }
up() {   # ENV0 ENV1 [ARGS0 [ARGS1]]
    P=$((P + 2)); PID=()
    tray 0 "$1" "--port $((P + 1)) --run-tp8-tray 0 $3"; tray 1 "$2" "--run-tp8-tray 1 $4"
    for i in $(seq 240); do sleep 0.25; grep -q listening $L.0.log && return 0; kill -0 ${PID[0]} 2>/dev/null || return 1; done; return 1
}
ask() { timeout 90 python3 $C $((P + 1)) "$@" >> $L.client 2>&1 || bad "client: $*: $(tail -1 $L.client)"; }
code() {   # TRAY CODE SECONDS: it ends by itself with this code
    for i in $(seq $(($3 * 10))); do kill -0 ${PID[$1]} 2>/dev/null || break; sleep 0.1; done
    if kill -0 ${PID[$1]} 2>/dev/null; then bad "tray $1 still runs after $3 s"; kill -9 ${PID[$1]}; fi
    wait ${PID[$1]}; local c=$?; [ $c = $2 ] || bad "tray $1: exit code $c, want $2"
}
clean() { code 0 $1 20; code 1 $1 20; for t in 0 1; do want $t 'taken apart in order$'; none $t 'NOT TAKEN'; done; }
held() { sleep 6; kill -0 ${PID[$1]} 2>/dev/null || bad "tray $1 did not hold its memory"; want $1 'HOLDING'; kill -USR1 ${PID[$1]}; code $1 3 10; want $1 'NOT TAKEN APART'; }
begin() { T=$1; ok=1; [ -z "$CASES" ] || [[ " $CASES " == *" $1 "* ]] || return 1; L=$LOGS/tp8_$1; : > $L.client; n=$((n + 1)); }
end() { for x in "${PID[@]}"; do ls /dev/shm/dsv41_dry_${x}_* > /dev/null 2>&1 && { [ "$1" = left ] || bad "shared memory of $x is left"; rm -f /dev/shm/dsv41_dry_${x}_[0-9]*; }; done; [ $ok = 1 ] && echo "PASS $T"; }
int() { kill -INT ${PID[$1]}; }

begin normal && { up "" "" || bad "did not start"; for k in 1 15 16 17 127 128 133 700 1500; do ask one $k 90; done; int 0; clean 0
    want 0 'step hashes compared, all equal'; want 1 ' 0 gave another token'; want 0 ', 0 verify steps by the engine'; want 1 'one-launch step: total: [1-9]'; end; }
begin lease && { up "DSV41_TP8_ACK_STEPS=4" "DSV41_TP8_ACK_STEPS=4" || bad "did not start"; ask one 300 1200; int 0; clean 0; want 0 '; 4 launches waited'
    python3 - $L.0.log <<< 'import re,sys; m = re.search(r"(\d+) iterations, (\d+) with a look", open(sys.argv[1]).read()); d = re.search(r"total: (\d+) steps", open(sys.argv[1]).read()); assert int(m[1]) - int(m[2]) > int(d[1]) * 0.8, m[0]' || bad "steps waited for messages"; end; }
begin turns && { up "" "" || bad "did not start"; ask turns 6; int 0; clean 0; for t in 0 1; do want $t 'streams, [1-9][0-9]* radix resumes'; done; end; }
# Early delivery uses a separate target status ticket. Prep-only has no extra packet.
for a in early prep overlap; do
    begin "$a" && {
        E="DSV41_STEP1_EARLY_TOKENS=1 DSV41_DRY_STEP1_DRAFT_US=500"
        case "$a" in
            prep) E="DSV41_STEP1_OVERLAP_PREP=1";;
            overlap) E="$E DSV41_STEP1_OVERLAP_PREP=1";;
        esac
        up "$E" "$E" || bad "did not start"
        ask one 100 200; ask turns 3; ask eos 1; int 0; clean 0
        for t in 0 1; do
            want $t 'step hashes compared, all equal'
            if [ "$a" != prep ]; then want $t 'early tokens: [1-9][0-9]* steps'; else none $t 'early tokens: '; fi
            if [ "$a" != early ]; then want $t 'overlap_prep on .*hits [1-9]'; fi
        done
        end
    }
done
E="DSV41_STEP1_EARLY_TOKENS=1 DSV41_STEP1_OVERLAP_PREP=1"
begin synth_overlap && {
    for a in ref prep; do
        EV="DSV41_STEP1_EARLY_TOKENS=1 DSV41_DRY_STEP1_DRAFT_US=500"
        [ "$a" = prep ] && EV="$EV DSV41_STEP1_OVERLAP_PREP=1"
        up "$EV" "$EV" "--synthetic-al 3.51" "--synthetic-al 3.51" || bad "did not start"
        ask synthetic 100 1500; int 0; clean 0
        for t in 0 1; do
            want $t 'step hashes compared, all equal'
            if [ "$a" = prep ]; then
                want $t 'overlap_prep on .*hits [34][0-9]{2}, aborts [0-9],'
            fi
            cp "$L.$t.log" "$L.$a.$t.log"
        done
    done
    [ "$(sort -u "$L.client" | wc -l)" = 1 ] && [ "$(wc -l < "$L.client")" = 2 ] || bad "synthetic streams differ"
    end
}
begin early_miss && { up "$E" "$E DSV41_DRY_TP8_EARLY_MISS=1" || bad "did not start"; ask one 100 90; int 0; clean 0
    for t in 0 1; do want $t 'early tokens: 0 steps, [1-9]'; want $t 'step hashes compared, all equal'; done
    want 0 'early miss tray=0 .*local=ready .*peer_missed=1'; want 1 'early miss tray=1 .*local=injected .*peer_missed=0'; end; }
for a in none repeat real; do   # diagnostic: extra copies behind the last prompt step
    begin "primer_$a" && { F="$E DSV41_STEP1_GPU_HANDOFF_IN=1 DSV41_TP8_TRACE=1 DSV41_TP8_PRIMER=$a"
        up "$F" "$F" || bad "did not start"; for k in 1 16 1500; do ask one $k 30; done; int 0; clean 0
        for t in 0 1; do want $t "^TP8PRIME_COUNT $t $a 3\$"; want $t 'step hashes compared, all equal'; done; end; }
done
begin early_skew && { up "$E" "$E DSV41_DRY_TP8_EARLY_SKEW=1" || bad "did not start"; ask broken; clean 1
    want 0 'early target tokens differ'; end; }
begin prep_skew && { up "$E" "$E DSV41_DRY_TP8_PREP_SKEW=1" || bad "did not start"; ask broken; clean 1
    want 0 'early target input mismatch'; end; }
begin early_stop && { up "$E" "$E DSV41_DRY_STEP1_FAULT=stop:20" || bad "did not start"; ask broken; clean 1
    want 1 'invalid early target result or STOP'; end; }

begin endtoken && { up "" "" || bad "did not start"; ask eos 1; ask one 90 40; int 0; clean 0; end; }
begin cancel && { up "" "" || bad "did not start"; ask cancel 200 25; ask cancel 90 1; ask cancel 1200 60; int 0; clean 0; want 0 'step hashes compared, all equal'; end; }
begin queue && { up "DSV41_FIFO_SKIP=1" "" || bad "did not start"; ask queued; ask partial; PLEN=100 GEN=60 timeout 90 python3 dry_client.py $((P + 1)) 4 >> $L.client 2>&1 || bad "four at once"; int 0; clean 0; want 0 'step hashes compared, all equal'; end; }
begin stop1 && { up "" "" || bad "did not start"; ask one 50 40; int 1; clean 0; end; }
# Slow steps: the stream must still run when the stop comes.
SLOW="DSV41_STEP1_EARLY_TOKENS=1 DSV41_DRY_STEP1_DRAFT_US=5000"
begin stoprun && { up "$SLOW" "$SLOW" || bad "did not start"; timeout 60 python3 $C $((P + 1)) broken > $L.client 2>&1 & CL=$!; sleep 1; int 0; clean 0; wait $CL || bad "client"; end; }
begin wrap && { up "DSV41_TP8_EPOCH0=1048560" "DSV41_TP8_EPOCH0=1048560" || bad "did not start"; ask one 100 200; int 0; clean 0; end; }
begin check_first && { up "$E" "$E" || bad "did not start"; ask one 1 1; ask one 100 90; ask turns 3; int 0; clean 0
    want 0 ' [1-9][0-9]* first tokens compared, 0 first tokens different, .* ms total wait before the first token'
    for t in 0 1; do want $t 'step hashes compared, all equal'; done; end; }
begin first_skew && { up "$E" "$E DSV41_DRY_TP8_SKEW=1" || bad "did not start"; ask one 100 90; ask turns 3; int 0; clean 0
    want 0 ' [1-9][0-9]* first tokens compared, [1-9][0-9]* first tokens different,'
    want 1 ' [1-9][0-9]* gave another token'
    for t in 0 1; do want $t 'step hashes compared, all equal'; done; end; }
begin first_off && { up "DSV41_TP8_CHECK_FIRST=0" "DSV41_TP8_CHECK_FIRST=0 DSV41_DRY_TP8_SKEW=1" || bad "did not start"
    ask one 100 90; int 0; clean 0; none 0 'first tokens compared'; want 1 ' [1-9][0-9]* gave another token'; end; }
begin skew && { up "" "DSV41_DRY_TP8_SKEW=1" || bad "did not start"; ask one 100 90; ask turns 3; int 0; clean 0; want 1 ' [1-9][0-9]* gave another token'; end; }
begin load && { up "" "" "--tp8-stage load" "--tp8-stage load"; clean 0; for t in 0 1; do want $t 'stage load'; want $t 'links test: a line from each'; done; end; }

begin missing_hash && { up "" "DSV41_DRY_TP8_DROP_HASH=2" || bad "did not start"; ask one 100 90; int 0; clean 1
    want 0 'incomplete step hashes'; for t in 0 1; do none $t 'step hashes compared, all equal'; done; end; }
begin hash && { up "" "DSV41_DRY_TP8_LIE=20" || bad "did not start"; ask broken; clean 1; want 0 'step 40: the trays had different results|the other tray stopped: step 40'; end; }
for f in stop diverge nostamp; do begin fault_$f && { up "" "DSV41_DRY_STEP1_FAULT=$f:20" || bad "did not start"; ask broken; clean 1; want 1 'FAULT'; want 0 'FAULT: (the other tray stopped|local rank . stopped inside)'; end; }; done
begin fault_timeout && { up "" "DSV41_DRY_STEP1_FAULT=timeout:20" || bad "did not start"; ask broken; want 1 'IMPORTS STAY MAPPED'; sleep 1; kill -0 ${PID[0]} 2>/dev/null || bad "tray 0 freed memory that tray 1 still maps"; held 0; held 1; end left; }
begin hang0 && { E="DSV41_TP8_STEP_S=2"; up "$E DSV41_DRY_TP8_HANG=0:20:12" "$E" || bad "did not start"; timeout 60 python3 $C $((P + 1)) broken > $L.client 2>&1 & CL=$!; sleep 9.5; want 0 'FAULT: .*the main thread is stuck in: a decode step'; want 1 'FAULT: .*the main thread is stuck'
    want 1 HOLDING; kill -0 ${PID[1]} 2>/dev/null || bad "tray 1 freed memory while tray 0 was stuck"; clean 1; wait $CL || bad client; end; }
begin hang1 && { E="DSV41_TP8_STEP_S=2"; up "$E" "$E DSV41_DRY_TP8_HANG=1:20:12" || bad "did not start"; ask broken; want 1 'FAULT: .*the main thread is stuck'; clean 1; end; }
for t in 0 1; do for w in before during after; do begin die${t}_$w && { E=DSV41_DRY_TP8_DIE=$t:$w:20; up "$E" "$E" || bad "did not start"; ask broken; code $t 137 20; want $((1 - t)) 'FAULT: .*(other tray|stopped inside)'; held $((1 - t)); end left; }; done; done
begin die_idle && { up "" "" || bad "did not start"; ask one 50 40; kill -9 ${PID[1]}; code 1 137 5; held 0; end left; }
begin crash && { up "" "" || bad "did not start"; ask one 50 40; kill -SEGV ${PID[1]}; code 1 139 20; want 1 'CRASHED'; want 0 'the other tray stopped: it got a signal'; held 0; end left; }

begin break_export && { up "DSV41_DRY_TP8_BREAK=export" "" && bad "started"; clean 1; want 0 'export: made to fail'; end; }
begin break_import && { up "" "DSV41_DRY_TP8_BREAK=import" && bad "started"; clean 1; want 1 'import on GPU .: made to fail'; end; }
begin break_drop && { up "" "DSV41_DRY_TP8_BREAK=drop" || bad "did not start"; ask one 50 40; int 0; held 0; held 1; want 1 'IMPORTS STAY MAPPED: the driver refused'; end left; }

begin refuse && { P=$((P + 2)); PID=()
    no() { local w=$1; tray 0 "$2" "$3"; code 0 ${4:-2} 20; want 0 "$w"; cp $L.0.log $L.$((++rn)).txt; }
    DIR=$(dirname $(realpath $SET)); ABS=$L.abs.set   # the same set with absolute paths
    awk -v d=$DIR 'NF == 3 && $3 !~ /^\// {$3 = d "/" $3} {print}' $SET > $ABS; SET=$ABS
    ed() { sed "$1" $SET > $L.set; echo DSV41_STEP1_SET=$(realpath $L.set); }
    no 'starts only with --run-tp8-tray' "" ""; no 'bad --run-tp8-tray' "" "--run-tp8-tray 2"; no 'unset it' "ROCR_VISIBLE_DEVICES=0" "--run-tp8-tray 0"
    no 'requires DSV41_STEP1=1' "DSV41_STEP1=0 DSV41_STEP1_WIDEN_ACTIVE=0" "--run-tp8-tray 0 --step1-rot 0,0,0,0" 2
    no 'EARLY_TOKENS is 0 or 1' "DSV41_STEP1_EARLY_TOKENS=2" "--run-tp8-tray 0"
    no 'no line r3_draft' "$(ed '/^r3_draft/d')" "--check-only 1"; no 'no line registry' "$(ed '/^registry/d')" "--check-only 1"
    no 'have the same object' "$(ed 's#^r1_target .*#r1_target '"$(awk '$1=="r0_target"{print $2, $3}' $SET)"'#')" "--check-only 1"
    X=$(awk '$1=="r5_target"{print $2, $3}' $SET); Y=$(awk '$1=="r6_target"{print $2, $3}' $SET)
    no 'object .* is target rank [56] .*, wanted target rank [56]' "$(ed "s#^r5_target .*#r5_target $Y#;s#^r6_target .*#r6_target $X#")" "--check-only 1"   # ranks of the other tray too
    BL=$(printf 1%.0s $(seq 64)); cp $(awk '$1 == "registry" {print $3}' $SET) $L.registry; echo "$BL blocked - test" >> $L.registry
    no 'is blocked rank -' "$(ed "s#^r2_target [0-9a-f]*#r2_target $BL#;s#^registry .*#registry $(sha256sum < $L.registry | cut -d' ' -f1) $(realpath $L.registry)#")" "--check-only 1"
    no 'is not in the registry' "$(ed "s#^r2_target [0-9a-f]*#r2_target $(printf 0%.0s $(seq 64))#")" "--check-only 1"
    no 'the object set says' "$(ed "s#^registry [0-9a-f]*#registry $(printf 0%.0s $(seq 64))#")" "--check-only 1"
    no 'r1_draft: ' "$(ed 's#^\(r1_draft [0-9a-f]*\) .*#\1 /nonexistent.hsaco#')" "--check-only 1"
    no 'r1_draft: ' "$(ed 's#^\(r1_draft [0-9a-f]*\) .*#\1 '"$(awk '$1=="r2_draft"{print $3}' $SET)"'#')" "--check-only 1"
    no 'is good, no device was opened' "" "--check-only 1" 0; none 0 'waiting for tray'
    no 'no link to tray 1' "DSV41_TP8_PEER_S=2" "--run-tp8-tray 0" 1; end; }
begin differ && { up "" "" "" "--evict-batch 16" && bad "started"; code 0 1 20; code 1 1 20; want 0 'the trays differ|have another form'; end; }
begin differ_env && { up "DSV41_STEP1_GUARD_STEPS=5" "DSV41_STEP1_GUARD_STEPS=6" && bad "started"; code 0 1 20; code 1 1 20; want 1 'the trays differ: here "DSV41_STEP1_GUARD_STEPS=6", there "DSV41_STEP1_GUARD_STEPS=5"'; end; }
[ $fail = 0 ] && echo "TP8_DRY_OK $n" || echo TP8_DRY_FAIL
exit $fail
