#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Build the DSv4.1 sparse MLA attention blob (opus_build/k_dsv41_attn_a8w8_h16.bin) from the AITER-derived
# source in opus_src/ (MIT, LICENSE.aiter). CPU only. OUT: output dir (default opus_build).
set -e
# quiet: run a command, print only its last line; on failure print all of it and stop (a "| tail -1"
# pipeline would hide the failure: sh takes the exit status of tail)
quiet() { _o=$("$@" 2>&1) || { printf '%s\n' "$_o"; echo "FAILED: $*" >&2; exit 1; }; printf '%s\n' "$_o" | tail -1; }
cd "$(dirname "$0")/.."
CLANG=${CLANG:-/opt/rocm/llvm/bin/clang++}
NASM=${NASM:-nasm}
OUT=${OUT:-opus_build}
mkdir -p "$OUT"
# k_dsv41_attn_a8w8_h16 and k_dsv41_attn_a8w8_h16_kv4 in opus_build also have a s_wait_kmcnt behind the tile loop
# and an LDS flush (ds_or_b32 of 0 from 6 lanes, s_wait_dscnt) before the tensor store: add both again after a
# rebuild.
$CLANG -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -mllvm -amdgpu-expert-scheduling-mode -mllvm -amdgpu-sched-strategy=coexec \
    -Iopus_src -Iopus_src/inc -o "$OUT/a8w8_16mx1.co" opus_src/mla_v41_prefill_a8w8_16mx1_16nx4.cu
quiet env NASM=$NASM python3 -I ../../../tools/co2plasm.py "$OUT/a8w8_16mx1.co" \
    opus_mla_v41_prefill_a8w8_16mx1_16nx4_kernel "$OUT/k_dsv41_attn_a8w8_h16.asm" \
    --blob "$OUT/k_dsv41_attn_a8w8_h16.bin" --header opus_build/header_a8w8.txt --verify
# H16 attention with the inverse rotation and the MXFP8 pack fused into the output stage
# (k_dsv41_attn_a8w8_h16_inv, DSV41_ATTN_INV_MIN_M): forward pass generated from the header above.
python3 -B opus_src/dsv41_attn_inv_emit.py "$OUT/attn_inv"
$CLANG -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -mllvm -amdgpu-expert-scheduling-mode -mllvm -amdgpu-sched-strategy=coexec -DPKMAX=1 -DKV4=0 \
    -Iopus_src -Iopus_src/inc -o "$OUT/attn_inv.co" "$OUT/attn_inv/dsv41_attn_inv.cu"
quiet env NASM=$NASM python3 -I ../../../tools/co2plasm.py "$OUT/attn_inv.co" k_attn_inv \
    "$OUT/k_dsv41_attn_a8w8_h16_inv.asm" --blob "$OUT/k_dsv41_attn_a8w8_h16_inv.bin" --verify
# The same two kernels for FP4 KV of the compressed layers (DSV41_KV4). The files in opus_build also have
# a v_nop behind each tensor load: add it again after a rebuild.
$CLANG -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -mllvm -amdgpu-expert-scheduling-mode -mllvm -amdgpu-sched-strategy=coexec \
    -Iopus_src -Iopus_src/inc -o "$OUT/a8w8_16mx1_kv4.co" opus_src/mla_v41_prefill_a8w8_16mx1_16nx4_kv4.cu
quiet env NASM=$NASM python3 -I ../../../tools/co2plasm.py "$OUT/a8w8_16mx1_kv4.co" \
    opus_mla_v41_prefill_a8w8_16mx1_16nx4_kv4_kernel "$OUT/k_dsv41_attn_a8w8_h16_kv4.asm" \
    --blob "$OUT/k_dsv41_attn_a8w8_h16_kv4.bin" --header opus_build/header_kv4.txt --verify
$CLANG -x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib \
    -D__HIPCC_RTC__ -mllvm -amdgpu-expert-scheduling-mode -mllvm -amdgpu-sched-strategy=coexec -DPKMAX=1 -DKV4=1 \
    -Iopus_src -Iopus_src/inc -o "$OUT/attn_inv_kv4.co" "$OUT/attn_inv/dsv41_attn_inv.cu"
quiet env NASM=$NASM python3 -I ../../../tools/co2plasm.py "$OUT/attn_inv_kv4.co" k_attn_inv \
    "$OUT/k_dsv41_attn_a8w8_h16_inv_kv4.asm" --blob "$OUT/k_dsv41_attn_a8w8_h16_inv_kv4.bin" --header opus_build/header_kv4.txt \
    --verify
