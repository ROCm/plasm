#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Rebuild the two Engram large-M cluster TDM MXFP8 GEMM blobs (full cluster barrier, LDS-staged
# coalesced bf16 epilogue) from dsv41_gemm_mxfp8_engram_bigm.cu and verify byte-exact match
# against the checked-in NASM assemblies.
set -eu

OUT="${1:-/tmp/engram_bigm_rebuild}"
DIR="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$(cd "$DIR/../../../../tools" && pwd)"
CLANG="${CLANG:-/opt/rocm/llvm/bin/clang++}"
NASM="${NASM:-nasm}"

mkdir -p "$OUT"

build_one() {
    name="$1"; sym="$2"; mt="$3"; nbuf="$4"
    "$CLANG" -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only \
        --no-gpu-bundle-output -nogpulib -D__HIPCC_RTC__ -Wall -Wno-unused-function -I"$DIR" \
        -DBM_MT="$mt" -DBM_NT=416 -DBM_NBUF="$nbuf" -DBM_SYNC_COL=0 \
        -DBM_SYM="$sym" \
        "$DIR/dsv41_gemm_mxfp8_engram_bigm.cu" -o "$OUT/$name.co"

    python3 -I "$TOOLS/co2plasm.py" \
        "$OUT/$name.co" "$sym" "$OUT/$name.asm" \
        --blob "$OUT/$name.bin" --verify

    "$NASM" -f bin "$DIR/../gemm_build/$name.asm" -o "$OUT/$name.nasm.bin"
    cmp "$OUT/$name.bin" "$OUT/$name.nasm.bin"
    python3 -I "$DIR/check_wmma_scale_vgpr.py" "$OUT/$name.asm"
}

build_one k_dsv41_gemm_mxfp8_bigm_m128n416f dsv41_gemm_mxfp8_bigm_m128n416f 128 4
build_one k_dsv41_gemm_mxfp8_bigm_m256n416f dsv41_gemm_mxfp8_bigm_m256n416f 256 3

sha256sum "$OUT"/k_dsv41_gemm_mxfp8_bigm_*.bin
