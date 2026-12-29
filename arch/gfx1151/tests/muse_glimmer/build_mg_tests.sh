#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# arch/gfx1151/tests/muse_glimmer/build_mg_tests.sh - build the Muse Glimmer kernel GPU tests (C + the runtime's
# kfd.asm via ../qwen4ctx/kfd_c.asm and qsa_gpu.h).
# Linux x86-64. Off the Strix Halo it is a compile and link check; the binaries run on gfx1151 (run_mg_q4k.sh).
# Usage: [NASM=...] [OUT=dir] build_mg_tests.sh   (OUT default arch/gfx1151/build/mg_tests)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
PORT="$(cd "$HERE/../../../.." && pwd)"
Q4="$HERE/../qwen4ctx"
NASM="${NASM:-nasm}"
OUT="${OUT:-$PORT/arch/gfx1151/build/mg_tests}"
mkdir -p "$OUT"
"$NASM" -Wall -Werror -w-reloc-rel -w-reloc-abs -I "$PORT/arch/gfx1151/runtime/" -f elf64 "$PORT/arch/gfx1151/runtime/kfd.asm" -o "$OUT/kfd.o"
"$NASM" -Wall -Werror -w-reloc-rel-dword -f elf64 "$Q4/kfd_c.asm" -o "$OUT/kfd_c.o"
for c in "$HERE"/gpu_test_*.c; do
  [ -e "$c" ] || continue
  t=$(basename "$c" .c)
  gcc -O2 -Wall -Wextra -Werror -std=c11 -static -Wl,-z,noexecstack -no-pie -pthread -I "$Q4" "$c" "$OUT/kfd_c.o" "$OUT/kfd.o" -lm -o "$OUT/$t"
  echo "built $OUT/$t"
done
echo MG TESTS BUILD OK "$OUT"
