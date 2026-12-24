#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Offline rebuild of the four-wave WO_B tensor-load image.
set -eu
out=${1:?provide the output directory}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")"
llvm=${LLVM_BIN:-/opt/rocm/llvm/bin}
sym=dsv41_gemm_mxfp8_wob_n64w4
k=k_dsv41_gemm_tdm_wo_b
"$llvm/clang++" -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only \
    --no-gpu-bundle-output -nogpulib -D__HIPCC_RTC__ -I. -DWOB_RT=1 -DWOB_NBUF=4 \
    -DWS_COMPACT=0 -DWOB_SYM=$sym -o "$out/$k.co" dsv41_gemm_mxfp8_wob_tdm.cu
python3 -I ../../../../tools/co2plasm.py "$out/$k.co" "$sym" "$out/$k.asm" \
    --objdump "$llvm/llvm-objdump" --blob "$out/$k.bin" --verify
