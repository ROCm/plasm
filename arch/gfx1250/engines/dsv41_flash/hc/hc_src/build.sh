#!/bin/sh
# Build the hc blobs (hc_build/): seam, ar_push, router (M <= 96), router_m16 and router_big (M <= 4096,
# prefill; not in the default set until its GPU check passes). CPU only.
# Usage: hc_src/build.sh [seam|seam_tg1|seam_tg2|push|router|router_m16|router_big ...]
#        (default: seam push router router_m16)
set -e
# quiet: run a command, print only its last line; on failure print all of it and stop (a "| tail -1"
# pipeline would hide the failure: sh takes the exit status of tail)
quiet() { _o=$("$@" 2>&1) || { printf '%s\n' "$_o"; echo "FAILED: $*" >&2; exit 1; }; printf '%s\n' "$_o" | tail -1; }
cd "$(dirname "$0")/.."
CLANG=/opt/rocm/llvm/bin/clang++
NASM=${NASM:-nasm}
FLAGS="-x hip -std=c++20 -O3 --offload-arch=gfx1250 --cuda-device-only --no-gpu-bundle-output -nogpulib -D__HIPCC_RTC__"
# HC_OUT: output dir (default hc_build). servers load hc_build: build candidates elsewhere.
OUT=${HC_OUT:-hc_build}
mkdir -p "$OUT"
one() {  # name source symbol header [extra flags]
    $CLANG $FLAGS $5 -o $OUT/$1.co hc_src/$2
    quiet env NASM=$NASM python3 -I ../../../tools/co2plasm.py $OUT/$1.co $3 $OUT/k_$3$6.asm \
        --blob $OUT/k_$3$6.bin --header hc_build/$4 --verify
}
targets=${*:-seam push router router_m16}
for t in $targets; do
    case $t in
    seam)       one hc_seam dsv41_hc_seam.cpp dsv41_hc_seam header.txt "" "" ;;
    seam_tg1)   one hc_seam_tg1 dsv41_hc_seam.cpp dsv41_hc_seam header.txt "-DHC_TG=1" _tg1 ;;
    seam_tg2)   one hc_seam_tg2 dsv41_hc_seam.cpp dsv41_hc_seam header.txt "-DHC_TG=2" _tg2 ;;
    push)       one ar_push dsv41_ar_push.cpp dsv41_ar_push header_push.txt "" "" ;;
    router)     one router dsv41_router.cpp dsv41_router header_router.txt "" "" ;;
    router_m16) one router_m16 dsv41_router.cpp dsv41_router header_router_m16.txt "-DRT_MAX_M=16" _m16 ;;
    router_big) one router_big dsv41_router.cpp dsv41_router_big header_router.txt "" "" ;;
    *) echo "unknown target $t"; exit 1 ;;
    esac
done
