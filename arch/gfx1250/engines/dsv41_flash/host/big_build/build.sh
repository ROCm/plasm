#!/bin/sh
# _big variants for big mid-prefill steps (M > 96): the per-row kernels embed / draft tap / draft norm /
# draft kv and the 48-row LM head (top_head48, for big decode steps: C512_PLAN.md) from ../kernels
# with the row guard raised to 4096. The engine runs
# "<stem>_big.bin" for launches with M > PL_MAX_M. CPU only. CHECK=1 also rebuilds the default variants
# and compares them with blobs byte for byte (the pipeline reproduces them).
set -e
# quiet: run a command, print only its last line; on failure print all of it and stop (a "| tail -1"
# pipeline would hide the failure: sh takes the exit status of tail)
quiet() { _o=$("$@" 2>&1) || { printf '%s\n' "$_o"; echo "FAILED: $*" >&2; exit 1; }; printf '%s\n' "$_o" | tail -1; }
cd "$(dirname "$0")/.."
L=/opt/rocm/llvm/bin
NASM=${NASM:-nasm}
F="--target=amdgcn-amd-amdhsa -mcpu=gfx1250 -nogpulib -O3 -ffreestanding -std=c++17 -ffp-contract=off -fno-exceptions -fno-rtti"
one() {  # source symbol out defines
    o=big_build/$3
    $L/clang++ $F $4 -S ../kernels/$1.cpp -o $o.s
    $L/llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx1250 -filetype=obj $o.s -o $o.o
    $L/ld.lld -shared $o.o -o $o.co
    quiet env NASM=$NASM python3 -B ../../../tools/co2plasm.py $o.co $2 $o.asm --objdump $L/llvm-objdump --blob $o.bin --verify
}
BIG="-DDSV41_ROW_GUARD=4096 -DDSV41_EMBED_GUARD=4096 -DDSV41_HEAD_GUARD=4096"
# source symbol extra-defines (the symbol is also the blob stem)
while read src sym defs; do
    one $src $sym ${sym}_big "$BIG $defs"
    if [ -n "$CHECK" ]; then
        one $src $sym ${sym}_ref "$defs"
        cmp big_build/${sym}_ref.bin ../build/head/$sym.bin || { echo "$sym: default build DIFFERS from ../build/head/$sym.bin"; exit 1; }
        echo "$sym: default build == blob"
    fi
done <<LIST
k_dsv41_embed k_dsv41_embed
k_dsv41_draft_tap k_dsv41_draft_tap
k_dsv41_draft_norm k_dsv41_draft_norm
k_dsv41_draft_kv k_dsv41_draft_kv
k_dsv41_head k_dsv41_top_head48 -DDS_GREEDY -DDS_HEAD48
LIST
# top exchange: own [2,4,1024] slot region after the [2,4,96] one (B_DTBOX grows for max_m > 96)
one k_dsv41_top_exchange k_dsv41_top_exchange k_dsv41_top_exchange_big \
    "-DDSV41_XCHG_BASE=768u -DDSV41_XCHG_STRIDE=1024u -DDSV41_XCHG_GUARD=1024u -DDSV41_XCHG_LOOP=256u"
if [ -n "$CHECK" ]; then
    one k_dsv41_top_exchange k_dsv41_top_exchange k_dsv41_top_exchange_ref ""
    cmp big_build/k_dsv41_top_exchange_ref.bin ../build/head/k_dsv41_top_exchange.bin || { echo "k_dsv41_top_exchange: default build DIFFERS from ../build/head/k_dsv41_top_exchange.bin"; exit 1; }
    echo "k_dsv41_top_exchange: default build == blob"
fi
cp gemm_build/k_dsv41_gemm_mxfp8_m6_kw4.bin big_build/k_dsv41_gemm_mxfp8_m6_kw4_big.bin   # row slabs (VGPR-scale fix)
ls big_build/*_big.bin
