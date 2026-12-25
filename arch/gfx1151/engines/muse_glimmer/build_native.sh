#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# arch/gfx1151/engines/muse_glimmer/build_native.sh - generate, assemble and pack the generated native gfx1151 Muse
# Glimmer kernels into Plasm blobs (64-byte descriptor, code at byte 256), each checked against the engine's 16 KiB
# kernel slot: k_q4k_dot (gen_q4k_dot.py, decode GEMM for B <= MG_DOT_MAX_B) and k_gqa_dsk_s1 (gen_gqa_dsk.py,
# Split-KV decode attention stage 1). CPU only, ROCm's LLVM (/opt/rocm/llvm/bin) or any LLVM >= 20.
# Usage: [LLVM=<bindir>] [OUT=<dir>] build_native.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PORT="$(cd "$HERE/../../../.." && pwd)"
LLVM="${LLVM:-/opt/rocm/llvm/bin}"
OUT="${OUT:-$PORT/arch/gfx1151/build/muse_native}"
mkdir -p "$OUT"
rm -f "$OUT"/k_q4k_dot.* "$OUT"/k_gqa_dsk_s1.*
for spec in k_q4k_dot:gen_q4k_dot.py k_gqa_dsk_s1:gen_gqa_dsk.py; do
  k=${spec%%:*}
  python3 -I "$HERE/${spec#*:}" "$OUT/$k.s"
  "$LLVM/llvm-mc" -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj "$OUT/$k.s" -o "$OUT/$k.o"
  "$LLVM/ld.lld" -shared "$OUT/$k.o" -o "$OUT/$k.so"
  "$LLVM/llvm-objdump" -d --mcpu=gfx1151 "$OUT/$k.so" > "$OUT/$k.dis"
  if grep -qiE 'invalid|<unknown>' "$OUT/$k.dis"; then echo "BAD DECODE in $k" >&2; exit 1; fi
  python3 -I "$PORT/arch/gfx1151/tools/mkblob.py" "$OUT/$k.so" "$k" "$OUT/$k.bin"
  n=$(stat -c %s "$OUT/$k.bin")
  [ "$n" -le 16384 ] || { echo "$k.bin is $n bytes: exceeds the engine's 16 KiB kernel slot" >&2; exit 1; }
done
echo MUSE NATIVE BUILD OK "$OUT"
