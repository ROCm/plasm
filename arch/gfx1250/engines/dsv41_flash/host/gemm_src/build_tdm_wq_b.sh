#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Offline rebuild of the WQ_B cluster image. Output is a separate directory.
set -eu
out=${1:?provide the output directory}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")"
k=k_dsv41_gemm_tdm_wq_b
llvm=${LLVM_BIN:-/opt/rocm/llvm/bin}
"$llvm/llvm-mc" -triple=amdgcn-amd-amdhsa -mcpu=gfx1250 -filetype=obj "$k.s" -o "$out/$k.o"
"$llvm/ld.lld" -shared "$out/$k.o" -o "$out/$k.co"
python3 -B ../../../../tools/co2plasm.py "$out/$k.co" "$k" "$out/$k.asm" \
    --objdump "$llvm/llvm-objdump" --blob "$out/$k.bin" --verify
