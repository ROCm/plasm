#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Build WO_B 128x160 K=256 cluster TDM (c4x2) MXFP8 GEMM blob for gfx1250 (CPU only).
set -eu
cd "$(dirname "$0")/.."
CLANG=${CLANG:-/opt/rocm/llvm/bin/clang++}
NASM=${NASM:-nasm}
CO2=../../../tools/co2plasm.py
CHK=gemm_src/check_wmma_scale_vgpr.py
SRC=gemm_src/dsv41_gemm_mxfp8_wob_128x160.cu
OUT=gemm_build
mkdir -p "$OUT"

sym=dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2
name="k_${sym}"
"$CLANG" -x hip --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -O3 -Igemm_src \
    -DC512_MT=128 -DC512_NT=160 -DC512_KT=256 -DC512_NBUF=4 -DC512_CM=4 -DC512_CN=2 -DC512_KMAX=2048 -DC512_SYM="$sym" \
    "$SRC" -o "$OUT/$name.co"
env NASM="$NASM" python3 -I "$CO2" "$OUT/$name.co" "$sym" "$OUT/$name.asm" --blob "$OUT/$name.bin" --verify
python3 -I "$CHK" "$OUT/$name.asm"
rm -f "$OUT/$name.co"
