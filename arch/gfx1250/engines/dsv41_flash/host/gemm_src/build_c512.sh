#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Rebuild the four c512 cluster TDM MXFP8 GEMM blobs from dsv41_gemm_mxfp8_c512_k256.cu
# and verify byte-exact match against the checked-in NASM assemblies.
set -eu

OUT="${1:-/tmp/c512_rebuild}"
DIR="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$(cd "$DIR/../../../../tools" && pwd)"
CLANG="${CLANG:-/opt/rocm/llvm/bin/clang++}"
NASM="${NASM:-nasm}"

mkdir -p "$OUT"

build_one() {
    name="$1"; sym="$2"; mt="$3"; nt="$4"; cm="$5"; cn="$6"; wpe="$7"
    "$CLANG" -x hip --offload-arch=gfx1250 --cuda-device-only \
        --no-gpu-bundle-output -O3 -I"$DIR" \
        -DC512_MT="$mt" -DC512_NT="$nt" -DC512_KT=256 -DC512_NBUF=4 \
        -DC512_CM="$cm" -DC512_CN="$cn" -DC512_WPE="$wpe" -DC512_SYM="$sym" \
        "$DIR/dsv41_gemm_mxfp8_c512_k256.cu" -o "$OUT/$name.co"

    python3 -I "$TOOLS/co2plasm.py" \
        "$OUT/$name.co" "$sym" "$OUT/$name.asm" \
        --blob "$OUT/$name.bin" --verify

    "$NASM" -f bin "$DIR/../gemm_build/$name.asm" -o "$OUT/$name.nasm.bin"
    cmp "$OUT/$name.bin" "$OUT/$name.nasm.bin"
    python3 -I "$DIR/check_wmma_scale_vgpr.py" "$OUT/$name.asm"
}

build_one k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2   dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2    32  64 4 2 2
build_one k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x2  dsv41_gemm_mxfp8_c512_m64n128_k256_c4x2   64 128 4 2 1
build_one k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x1  dsv41_gemm_mxfp8_c512_m64n128_k256_c4x1   64 128 4 1 1
build_one k_dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2 dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2 128 128 4 2 1

sha256sum "$OUT"/k_dsv41_gemm_mxfp8_c512_*.bin
