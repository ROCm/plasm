#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Build the DSv4.1 MXFP8 GEMM blobs in gemm_build/. CPU only.
set -e
# quiet: run a command, print only its last line; on failure print all of it and stop (a "| tail -1"
# pipeline would hide the failure: sh takes the exit status of tail)
quiet() { _o=$("$@" 2>&1) || { printf '%s\n' "$_o"; echo "FAILED: $*" >&2; exit 1; }; printf '%s\n' "$_o" | tail -1; }
cd "$(dirname "$0")/.."
CLANG=/opt/rocm/llvm/bin/clang++
NASM=${NASM:-nasm}
OUT=${OUT:-gemm_build}   # OUT=gemm_build_mgrid: M-slab build, kept apart until its GPU check passes
mkdir -p "$OUT"
# Each eight-wave split-K tile has a dedicated translation unit.
for tile in 16 32; do
    sym=dsv41_gemm_mxfp8_m16x${tile}_k8
    stem=$OUT/k_$sym
    "$CLANG" -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
        -D__HIPCC_RTC__ -Igemm_src -o "$stem.co" "gemm_src/$sym.cu"
    quiet env NASM="$NASM" python3 -I ../../../tools/co2plasm.py "$stem.co" "$sym" "$stem.asm" \
        --blob "$stem.bin" --verify
done
$CLANG -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -o $OUT/gemm.co gemm_src/dsv41_gemm_mxfp8.cu
for v in m1_kw8 m1_kw4 m2_kw8 m2_kw4 m4_kw4 m6_kw4; do
    quiet env NASM=$NASM python3 -I ../../../tools/co2plasm.py $OUT/gemm.co dsv41_gemm_mxfp8_$v \
        $OUT/k_dsv41_gemm_mxfp8_$v.asm --blob $OUT/k_dsv41_gemm_mxfp8_$v.bin \
        --header gemm_build/header.txt --verify
done

# Planar weight layout variants (m2, m4, m6)
$CLANG -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -DGEMM_PLANAR=1 -o $OUT/gemm_plane.co gemm_src/dsv41_gemm_mxfp8.cu
for v in m2_kw4 m4_kw4 m6_kw4; do
    quiet env NASM=$NASM python3 -I ../../../tools/co2plasm.py $OUT/gemm_plane.co dsv41_gemm_mxfp8_$v \
        $OUT/k_dsv41_gemm_mxfp8_${v}_plane.asm --blob $OUT/k_dsv41_gemm_mxfp8_${v}_plane.bin \
        --verify
done

# Dedicated planar tiled GEMMs (big2d, m32x64, m32x32_k4, m16x32_inreg, c8 = 8-workgroup clusters)
for spec in \
    "big2d:dsv41_gemm_mxfp8_big2d_v3" \
    "m32x64:dsv41_gemm_mxfp8_m32x64_v2" \
    "m32x32_k4:dsv41_gemm_mxfp8_m32x32_k4" \
    "m16x32_inreg:dsv41_gemm_mxfp8_m16x32_inreg" \
    "c8:dsv41_gemm_mxfp8_c8"; do
    name=${spec%%:*}
    sym=${spec#*:}
    stem=$OUT/k_dsv41_gemm_mxfp8_$name
    "$CLANG" -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
        -D__HIPCC_RTC__ -Igemm_src -o "$stem.co" "gemm_src/dsv41_gemm_mxfp8_$name.cu"
    quiet env NASM="$NASM" python3 -I ../../../tools/co2plasm.py "$stem.co" "$sym" "$stem.asm" \
        --blob "$stem.bin" --verify
done

# attention input at M <= 16: dual_qkv prep and WQ_B in one launch
stem=$OUT/k_dsv41_wqb_in
"$CLANG" -x hip -std=c++20 -O3 -ffp-contract=off --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -Igemm_src -o "$stem.co" gemm_src/dsv41_wqb_in.cu
quiet env NASM="$NASM" python3 -I ../../../tools/co2plasm.py "$stem.co" dsv41_wqb_in "$stem.asm" --blob "$stem.bin" --verify

# target MoE at small M in one launch: router, routed and shared experts, push
sym=dsv41_moe_mono_m16_e384
"$CLANG" -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -DMM_SHAPE=384 -DMM_NAME=$sym -Igemm_src -o "$OUT/$sym.co" gemm_src/dsv41_moe_mono_m16.cpp
quiet env NASM="$NASM" python3 -I ../../../tools/co2plasm.py "$OUT/$sym.co" "$sym" "$OUT/k_$sym.asm" --blob "$OUT/k_$sym.bin" --verify
