#!/usr/bin/env bash
# Assemble host objects and link them with synthetic model outputs.
set -euo pipefail
ulimit -c 0
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../../.." && pwd)
serving="$root/arch/gfx1250/engines/muse_spark/serving"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
inc=(-I"$root/toolchain/isa/" -I"$root/arch/gfx1250/runtime/" -I"$root/tools/prof/" -I"$root/serving/" -I"$serving/")
for obj in http_epoll paged_kv radix_tree scheduler; do
  nasm -felf64 "${inc[@]}" "$root/serving/$obj.asm" -o "$obj.o"
done
cp "$serving/muse_serve_816b.asm" full.asm
python3 -IB "$here/pressure_diff.py" > pressure.patch
patch -s -o pressure.asm full.asm < pressure.patch
for t in full pressure; do
  nasm -felf64 -w-reloc-rel -w-reloc-abs -DMS_SPX_TP4 "${inc[@]}" "$t.asm" -o "$t.o"
  gcc -O2 -mstackrealign -mincoming-stack-boundary=3 -no-pie "$here/mock.c" "$t.o"       scheduler.o paged_kv.o radix_tree.o http_epoll.o -o "cpu_$t"
done
python3 -IB "$here/loopback.py"
python3 -IB "$here/loopback.py" --draft
