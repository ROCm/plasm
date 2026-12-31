#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
#
# dry_test.sh: the dry server with the one-launch step on a stand-in GPU (no kernel runs, nothing is loaded from the
# checkpoint but its headers). Needs `make blobs` and the Engram LUT, or BLOBS and LUT from elsewhere. The stand-in
# reads the uploaded inputs and tables as the kernels do and checks every row.
#   on     lone requests one after the other: exact streams, all decode steps in one launch
#   fast   early tokens, hand-over by the GPU, delta uploads, a rotation, one running request of three: no step by the engine
#   bank   as fast, and the inputs of the next step go into a second bank while the draft runs
#   pair   two requests at a time: exact streams, the engine takes over and gives back
#   limit  DSV41_STEP1_MAX_POS: the engine goes on above the position
#   off    DSV41_STEP1=0: exact streams, no line of the step
#   start  refused without DSV41_KV4, without a set, with a set of eight objects
#   fault  a time-out ends the server with an error
cd "$(dirname "$0")/../serve" || exit 1
M=${MODEL:-/mnt/data/models/DeepSeek-V4.1-Flash}; LUT=${LUT:-../loader/engram_lut.u32}; SET=$(realpath ../step1/build/step1.sha256); D=../step1/build; fail=0
B=${BLOBS:-../big_build:../../hc/hc_build:../gemm_build:../opus_build:../../build:../../e24a/build:../../e24b/build:../../build/index:../../build/head}
P=${PORT_BASE:-19100}; ARGS=
start() {   # NAME [VAR=VALUE ...]
    L=$D/dry_$1.log; shift; P=$((P + 1))
    env "$@" ./dsv41_server_dry_step1 --model $M --lut $LUT --blobs "$B" --ctx 4096 --max-reqs 4 --port $P --flags 55 $ARGS > $L 2>&1 < /dev/null & PID=$!
    for i in $(seq 1 480); do sleep 0.25; grep -q listening $L && return 0; kill -0 $PID 2>/dev/null || return 1; done
    return 1
}
ask() { PLEN=$1 GEN=$2 timeout 300 python3 dry_client.py $P $3 > $L.client 2>&1 || bad "streams differ"; }
bad() { echo "FAIL $T: $1"; fail=1; ok=0; }
want() { grep -qE "$1" $L || bad "no line '$1'"; }
stop() { kill -INT $PID 2>/dev/null; wait $PID || bad "exit code"; grep -qE "GUARD OVERWRITTEN|wrong|step failed" $L && bad "error in the log"; }
ON="DSV41_KV4=1 DSV41_STEP1=1 DSV41_STEP1_GUARD_STEPS=8 DSV41_STEP1_SET=$SET"   # comparing all guards is most of the time of a dry step
T=on; ok=1; if start on $ON; then for n in 1 15 16 17 127 128 133 700; do ask $n 90 1; done; stop; want 'total: [1-9][0-9]* steps'; want ', 0 verify steps by the engine'; else bad "did not start"; fi; [ $ok = 1 ] && echo "PASS $T"
T=fast; ok=1; HI=$(realpath $D/hi_copy.co); FAST="$ON DSV41_STEP1_EARLY_TOKENS=1 DSV41_STEP1_GPU_HANDOFF_IN=1 DSV41_STEP1_HI_OBJ=$HI DSV41_STEP1_HI_SHA=$(sha256sum $HI | cut -d' ' -f1) DSV41_STEP1_WIDEN_ACTIVE=1"
ARGS="--max-running 1 --step1-rot 3,2,1,0 --step1-fast-host 1"
if start fast $FAST; then for n in 1 16 17 128 700; do ask $n 90 1; done; ask 100 200 3; stop; want 'early tokens: [1-9][0-9]* steps, 0 missed'; want 'GPU handoff-in launches: [1-9]'; want 'fixed rotation 3,2,1,0'; want ', 0 verify steps by the engine'; else bad "did not start"; fi; [ $ok = 1 ] && echo "PASS $T"
T=bank; ok=1
if start bank $FAST DSV41_STEP1_OVERLAP_PREP=1; then for n in 1 16 17 128 700; do ask $n 90 1; done; ask 100 200 3; stop; want 'overlap_prep on \(preps [1-9][0-9]*, hits [1-9]'; want ', 0 verify steps by the engine'; else bad "did not start"; fi; [ $ok = 1 ] && echo "PASS $T"
ARGS=""
T=pair; ok=1; if start pair $ON; then ask 200 300 1; ask 100 200 2; ask 60 200 1; stop; want ', [1-9][0-9]* verify steps by the engine'; want 'total: [1-9][0-9]* steps'; else bad "did not start"; fi; [ $ok = 1 ] && echo "PASS $T"
T=limit; ok=1; if start limit $ON DSV41_STEP1_MAX_POS=500; then ask 380 300 1; stop; want ' 1 out, [1-9][0-9]* verify steps by the engine'; else bad "did not start"; fi; [ $ok = 1 ] && echo "PASS $T"
T=off; ok=1; if start off DSV41_KV4=1 DSV41_STEP1=0; then ask 300 90 3; stop; grep -q "one-launch" $L && bad "the step is active"; else bad "did not start"; fi; [ $ok = 1 ] && echo "PASS $T"
T=start; ok=1; head -n 8 "$SET" > $D/eight.sha256
refused() { local w="$1"; shift; if start start "$@"; then kill -INT $PID; wait $PID; bad "accepted: $w"; else wait $PID && bad "exit code 0: $w"; want "$w"; fi; }
refused 'needs DSV41_KV4=1' DSV41_STEP1=1 DSV41_STEP1_SET=$SET
refused 'needs DSV41_STEP1_SET' DSV41_KV4=1 DSV41_STEP1=1
refused 'object set: .*wt_copy' DSV41_KV4=1 DSV41_STEP1=1 DSV41_STEP1_SET=$(realpath $D/eight.sha256)
refused 'reads preshuffled weights' DSV41_KV4=1 DSV41_STEP1=1 DSV41_STEP1_SET=$SET DSV41_STEP1_PRESHUFFLED=0
refused 'draft object reads preshuffled weights' DSV41_KV4=1 DSV41_STEP1=1 DSV41_STEP1_SET=$SET DSV41_STEP1_DRAFT_PRESHUFFLED=0
refused 'needs DSV41_STEP1_HI_SHA' DSV41_KV4=1 DSV41_STEP1=1 DSV41_STEP1_SET=$SET DSV41_STEP1_GPU_HANDOFF_IN=1
refused 'OVERLAP_PREP=1 needs DSV41_STEP1_EARLY_TOKENS=1' DSV41_KV4=1 DSV41_STEP1=1 DSV41_STEP1_SET=$SET DSV41_STEP1_EARLY_TOKENS=0 DSV41_STEP1_OVERLAP_PREP=1
[ $ok = 1 ] && echo "PASS $T"
T=fault; ok=1; if start fault $ON DSV41_DRY_STEP1_FAULT=timeout:20; then PLEN=100 GEN=400 timeout 60 python3 dry_client.py $P 1 > $L.client 2>&1 && bad "the stream was complete"
    wait $PID && bad "exit code 0"; want 'timed out'; want 'ENDED BY A FAULT: 19 steps'; else bad "did not start"; fi; [ $ok = 1 ] && echo "PASS $T"
[ $fail = 0 ] && echo STEP1_DRY_OK || echo STEP1_DRY_FAIL
exit $fail
