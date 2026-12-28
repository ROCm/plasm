#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# start-up refusals of the server's switches (dry server, no model): each line is "expected text|flags|environment"
# usage: test_switches.sh <engram lut> [server]
LUT="$1"; BIN=${2:-./dsv41_server_dry}; bad=0; n=0
while IFS="|" read -r want flags envs; do
    [ -z "$want" ] && continue
    out=$(env $envs timeout 20 $BIN --model /nonexistent --lut "$LUT" --blobs /nonexistent --flags $flags 2>&1); rc=$?
    n=$((n + 1))
    if [ $rc != 2 ] || ! grep -qF -- "$want" <<< "$out"; then echo "FAIL rc $rc [$envs] flags $flags, want: $want"; tail -2 <<< "$out"; bad=1; fi
done < <(
    for s in MOE_GU_SH_K4 MOE_GU_BIG MOE_GU_TILE MOE_DN_TILE MOE_DN_BIG GEMM_PLANE GEMM_BIG2D GEMM_M32X64 GEMM_K4 GEMM_M16_INREG \
             ROUTER_BIG_V2 ROUTER_V3 SEAM_TG1 SEAM_TG2 SEAM_TG8 SEAM_TG16 SEAM_PUSH SEAM_CLUSTER KV4 INDEX_STAGE TILE_CACHE LOCAL_PIDS PAR_WIRE; do
        for v in 2 on 01; do echo "DSV41_$s=$v: want 0 or 1|63|DSV41_$s=$v"; done
    done
    cat test_switches.txt
)
# a limit of a switch that is off is legal, with a note; the run then stops at the missing model or blobs, not at a switch
out=$(DSV41_GEMM_K4_MASK=15 timeout 20 $BIN --model /nonexistent --lut "$LUT" --blobs /nonexistent --flags 63 2>&1); rc=$?
grep -q "DSV41_GEMM_K4_MASK has no effect without DSV41_GEMM_K4" <<< "$out" && [ $rc != 2 ] || { echo "FAIL note for an unused mask (rc $rc)"; bad=1; }
[ $bad = 0 ] && echo "switch refusals: $n cases PASS" && echo SWITCHES_OK || echo SWITCHES_FAIL
exit $bad
