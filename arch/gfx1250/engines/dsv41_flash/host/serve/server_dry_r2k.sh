#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Steps of 2,048 rows (Makefile server-dry-test-r2k). Dry mode, no kernels run: continuous admission with the wide-step kernels
# selected, the staged index checked against the direct expansion every step, exact streams.
# The run with prompts near the context limit needs the whole index score buffer at 2,048 rows.
# CFGS: "build, streams, --max-running, prompt, gen, ctx, big rows, extra" separated by |
B="$1"; LUT="$2"; M=/mnt/data/models/DeepSeek-V4.1-Flash; fail=0; mkdir -p r2k
CFGS=${CFGS:-"r2k 512 128 1500 48 4096 2048 --synthetic-al 3.51 --batch-prefill|r2k 192 170 3000 40 20480 2048 --synthetic-al 3.51|r2k 24 24 20300 20 20480 2048|r2k 96 64 2600 40 4096 2048 --big-prefill-mixed 1536|r2k 200 64 900 40 4096 1024 --synthetic-al 3.51|p2 512 128 1500 48 4096 1024 --synthetic-al 3.51 --batch-prefill"}
K="MOE_GU_SH_K4 GEMM_M16_INREG GEMM_M32X64 GEMM_K4 ATTN_INV_MIN_M GEMM_PLANE GEMM_BIG2D GEMM_WOB_128X160 ENGRAM_BIGM ROUTER_V3 ROUTER_BF16_TDM MOE_GU_BIG MOE_GU_TILE MOE_DN_TILE MOE_DN_BIG SEAM_TG1 SEAM_CLUSTER SEAM_PUSH SEAM_TG16 SEAM_TG8 SEAM_TG2 SEAM_WIDE INDEX_STAGE INDEX_CHECK TILE_CACHE LOCAL_PIDS PAR_WIRE DECODE_RR"
for k in $K; do export "DSV41_$k=1"; done; export DSV41_GEMM_M32X64_MASK=7 DSV41_GEMM_K4_MASK=15 DSV41_GEMM_K8=31 DSV41_GEMM_C512=31 DSV41_EARLY_KICK=32
IFS="|" read -ra CFGA <<< "$CFGS"
for cfg in "${CFGA[@]}"; do
    set -- $cfg; BUILD=$1; REQS=$2; RUN=$3; PLEN=$4; GEN=$5; CTX=$6; BIG=$7; shift 7; EXTRA="$*"; BIN=${BIN_r2k:-./dsv41_server_dry_r2k}; [ $BUILD = p2 ] && BIN=./dsv41_server_dry_p2
    PORT=$((${PORT_BASE:-18900} + RANDOM % 90)); LOG=r2k/dry_${BUILD}_${REQS}_${RUN}_$BIG$TAG.log
    DSV41_WIDE_DECODE=$RUN $BIN --model $M --lut "$LUT" --blobs "$B" --ctx $CTX --max-reqs $REQS --max-running $RUN --pages 200000 --port $PORT --flags 63 \
        --big-prefill $BIG --host-threads 1 --par-enqueue 1 --readback 1 $EXTRA > $LOG 2>&1 &
    PID=$!
    for i in $(seq 1 240); do sleep 1; grep -q "listening" $LOG && break; kill -0 $PID 2>/dev/null || break; done
    grep -q "listening" $LOG || { echo "no server: $(tail -n 1 $LOG)"; exit 1; }
    PLEN=$PLEN GEN=$GEN timeout 900 python3 dry_client.py $PORT $REQS | tail -n 2 || fail=1
    kill -INT $PID; wait $PID || fail=1
    echo "$BUILD, $REQS streams, $RUN running, prompts of $PLEN, big rows $BIG $EXTRA:"; grep -E " steps \(|largest step|largest verify|big prefill steps|step failed|index check|host us per step" $LOG
    grep -q "at most 0 launches skipped" $LOG || { echo "launches skipped"; fail=1; }
    grep -q "step failed" $LOG && { echo "step failed"; fail=1; }
    r=$(sed -n 's/^server: largest step \([0-9]*\) rows.*/\1/p' $LOG); [ "${r:-0}" -le $BIG ] && [ "${r:-0}" -gt $((BIG * 9 / 10)) ] || { echo "largest step ${r:-0} rows, asked for $BIG"; fail=1; }
done
[ -n "$TAG" ] && exit $fail
a=$(sed -n 's/.*big prefill steps \([0-9]*\),.*/\1/p' r2k/dry_r2k_512_128_2048.log); b=$(sed -n 's/.*big prefill steps \([0-9]*\),.*/\1/p' r2k/dry_p2_512_128_1024.log)
echo "big prefill steps of the same load: $b at 1,024 rows, $a at 2,048"; [ $((a * 10)) -lt $((b * 7)) ] || { echo "not fewer steps"; fail=1; }
./dsv41_server_dry_p2 --model $M --lut "$LUT" --blobs "$B" --max-reqs 64 --big-prefill 2048 --flags 63 --port 18999 > r2k/guard_p2.log 2>&1
grep -q "needs 96 < ROWS <= 1024" r2k/guard_p2.log && echo "the 1,024-row build refuses 2,048: PASS" || { echo "p2 guard FAIL"; fail=1; }
./dsv41_server_dry_r2k --model $M --lut "$LUT" --blobs "$B" --max-reqs 64 --big-prefill 2049 --flags 63 --port 18999 > r2k/guard_r2k.log 2>&1
grep -q "needs 96 < ROWS <= 2048" r2k/guard_r2k.log && echo "the 2,048-row build refuses 2,049: PASS" || { echo "r2k guard FAIL"; fail=1; }
[ $fail = 0 ] && echo SERVER_DRY_R2K_OK || echo SERVER_DRY_R2K_FAIL
exit $fail
