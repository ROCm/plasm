#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Rebuild k_dsv41_gemm_mxfp8_m32x32_tdm5.bin from dsv41_gemm_mxfp8_m32x32_tdm5.cu
# and verify byte-exact match against the checked-in NASM assembly.
set -eu

OUT="${1:-/tmp/tdm5_rebuild}"
DIR="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$(cd "$DIR/../../../../tools" && pwd)"
CLANG="${CLANG:-/opt/rocm/llvm/bin/clang++}"
NASM="${NASM:-nasm}"

mkdir -p "$OUT"
"$CLANG" -x hip --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -O3 \
    -I"$DIR" -DTDM_NUM_BUFS=5 \
    "$DIR/dsv41_gemm_mxfp8_m32x32_tdm5.cu" -o "$OUT/dsv41_gemm_mxfp8_m32x32_tdm5.co"

python3 -I "$TOOLS/co2plasm.py" \
    "$OUT/dsv41_gemm_mxfp8_m32x32_tdm5.co" \
    dsv41_gemm_mxfp8_m32x32_tdm5 \
    "$OUT/k_dsv41_gemm_mxfp8_m32x32_tdm5.asm" \
    --blob "$OUT/k_dsv41_gemm_mxfp8_m32x32_tdm5.bin" --verify

"$NASM" -f bin "$DIR/../gemm_build/k_dsv41_gemm_mxfp8_m32x32_tdm5.asm" \
    -o "$OUT/k_dsv41_gemm_mxfp8_m32x32_tdm5.nasm.bin"

cmp "$OUT/k_dsv41_gemm_mxfp8_m32x32_tdm5.bin" "$OUT/k_dsv41_gemm_mxfp8_m32x32_tdm5.nasm.bin"
python3 -I "$DIR/check_wmma_scale_vgpr.py" "$OUT/k_dsv41_gemm_mxfp8_m32x32_tdm5.asm"
sha256sum "$OUT/k_dsv41_gemm_mxfp8_m32x32_tdm5.bin"
