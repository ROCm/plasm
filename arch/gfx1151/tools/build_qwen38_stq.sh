#!/usr/bin/env bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# ============================================================================
# arch/gfx1151/tools/build_qwen38_stq.sh
# Builds Plasm's zero-libc static ELF64 Qwen3.8-Flash-Next-Sushi-STQ Engine
# (plasm-qwen38-stq-gfx1151) for gfx1151 (Strix Halo APU, 128 GB unified).
# ============================================================================
set -euo pipefail

PORT="$(cd "$(dirname "$0")/../../.." && pwd)"
B="${B:-$PORT/arch/gfx1201/engines/qwen38_stq/build_gfx1151}"
NASM="${NASM:-nasm}"
LLVM="${LLVM:-/opt/rocm/llvm/bin}"
MC="$LLVM/llvm-mc"
LLD="$LLVM/ld.lld"
OBJDUMP="$LLVM/llvm-objdump"
TRANSLATE="$PORT/arch/gfx1151/translate/plasm_isa.py"
MKBLOB="$PORT/arch/gfx1151/tools/mkblob.py"
AMDGPU="$PORT/toolchain/verify/amdgpu.py"

SRC="$PORT/arch/gfx1201/engines/qwen38_stq"
DSV="$PORT/arch/gfx1201/engines/deepseek_v41"
STQ="$PORT/serving/stq"

mkdir -p "$B/q38/build" "$B/work"
cp "$SRC"/qwen38_*.inc "$SRC"/qwen38_*.asm "$B/q38/"
cp "$DSV/dsv41_tokenizer.asm" "$B/q38/"

cd "$B/q38"

translate_one() {
    local name="$1" src_asm="$2" extra_inc="$3"
    local w="$B/work/$name"
    mkdir -p "$w"
    "$NASM" -f bin -Wall -Werror -w-unknown-warning \
        -I"$PORT/toolchain/isa/" -I"$STQ/" ${extra_inc:+"$extra_inc"} \
        "$src_asm" -o "$w/k.g12.bin"
    python3 -I "$TRANSLATE" split "$w/k.g12.bin" "$w/k.code" "$w/k.desc.json"
    printf '.text\n.p2align 8\nplasm_kernel:\n.incbin "%s"\n' "$w/k.code" > "$w/k.wrap.s"
    "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj "$w/k.wrap.s" -o "$w/k.wrap.o"
    "$OBJDUMP" -d --mcpu=gfx1201 --mattr=+wavefrontsize32 "$w/k.wrap.o" > "$w/k.g12.dis"
    python3 -I "$TRANSLATE" translate "q38/$name" "$w/k.g12.dis" "$w/k.desc.json" "$w/k.g11.s" "$w/report.json"
    if grep -q HAND-REWRITE "$w/k.g11.s"; then
        echo "ERROR: HAND-REWRITE in $name" >&2
        grep HAND-REWRITE "$w/k.g11.s" >&2
        exit 1
    fi
    "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj "$w/k.g11.s" -o "$w/k.g11.o"
    python3 -I "$TRANSLATE" elftext "$w/k.g11.o" "$w/k.g11.code"
    python3 -I "$TRANSLATE" pack "$w/k.g11.code" "$w/k.desc.json" "$w/report.json" "build/$name.bin"
    python3 -c 'import pathlib,sys; p=pathlib.Path(sys.argv[1]); b=p.read_bytes(); c=b[256:]; n=next((i for i in range(len(c),0,-4) if c[i-4:i]!=b"\x00\x00\x9f\xbf"),0); p.write_bytes(b[:256]+c[:n])' "build/$name.bin"
    python3 "$AMDGPU" --arch gfx1151 --skip-desc 256 --objdump "$OBJDUMP" "build/$name.bin" | tail -n 1
}

assemble_native_g11() {
    local name="$1" src_s="$2"
    local w="$B/work/$name"
    mkdir -p "$w"
    "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj "$src_s" -o "$w/k.o"
    "$LLD" -shared "$w/k.o" -o "$w/k.so"
    python3 -I "$MKBLOB" "$w/k.so" "$name" "build/$name.bin"
    python3 "$AMDGPU" --arch gfx1151 --skip-desc 256 --objdump "$OBJDUMP" "build/$name.bin" | tail -n 1
}

# 1. Auto-translate all non-WMMA kernels
for k in k_q38_embed_q8 k_q38_q8_gemv k_q38_hc_ops k_q38_gdn_ops k_q38_attn_ops k_q38_moe_ops k_q38_moe_prep_res; do
    translate_one "$k" "$SRC/kernels/$k.asm" ""
done

for k in k_stq_spec1_n64_fast k_stq_spec1_n80_fast k_stq_spec1_n96_fast \
         k_stq_split_reduce k_stq_pair1_moe_gu k_stq_pair1_moe_dn \
         k_stq_spec1_moe_gu k_stq_spec1_moe_dn \
         k_stq_build_head_2bit_n80 k_stq_build_head_2bit \
         k_stq_head_screen_2bit k_stq_head_pick_toph \
         k_stq_head_verify_n80 k_stq_head_verify_n96; do
    translate_one "$k" "$STQ/$k.asm" ""
done

translate_one "k_dsv41_had128_suh_batch" "$DSV/kernels_pf/k_dsv41_had128_suh_batch.asm" "-I$DSV/kernels_pf/"
translate_one "k_stream_copy" "$PORT/serving/k_stream_copy.asm" ""

# 2. Assemble native RDNA3.5 FP16 WMMA kernels
assemble_native_g11 "k_stq_spec1_n80_wmma_pf"  "$STQ/gfx1151/k_stq_spec1_n80_wmma_pf.s"
assemble_native_g11 "k_stq_spec1_n96_wmma_pf"  "$DSV/kernels_pf/gfx1151/k_stq_spec1_n96_wmma_pf.s"
assemble_native_g11 "k_stq_pair1_wmma_moe_gu"  "$DSV/kernels_pf/gfx1151/k_stq_pair1_wmma_moe_gu.s"
assemble_native_g11 "k_stq_pair1_wmma_moe_dn"  "$DSV/kernels_pf/gfx1151/k_stq_pair1_wmma_moe_dn.s"

# 3. Assemble host zero-libc x86-64 objects with -DGFX1151
WFLAGS=(-f elf64 -DGFX1151 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs)
INCS=(-I. "-I$PORT/arch/gfx1151/runtime/" "-I$PORT/serving/" "-I$PORT/serving/stq/")

"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen38_main.asm         -o build/qwen38_main.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen38_forward.asm      -o build/qwen38_forward.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen38_weights_load.asm -o build/qwen38_weights_load.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen38_safetensors.asm  -o build/qwen38_safetensors.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen38_ple_io.asm       -o build/qwen38_ple_io.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" dsv41_tokenizer.asm     -o build/dsv41_tokenizer.o
"$NASM" "${WFLAGS[@]}" "-I$PORT/arch/gfx1151/runtime/" "$PORT/arch/gfx1151/runtime/kfd.asm" -o build/kfd.o
"$NASM" "${WFLAGS[@]}" "-I$PORT/serving/" "$PORT/serving/weight_stream.asm" -o build/weight_stream.o
"$NASM" "${WFLAGS[@]}" "-I$PORT/arch/gfx1151/runtime/" "-I$PORT/serving/" "$PORT/serving/ws_kfd_copy.asm" -o build/ws_kfd_copy.o
"$NASM" "${WFLAGS[@]}" "-I$PORT/arch/gfx1151/runtime/" "-I$PORT/serving/" "$PORT/serving/ws_bridge.asm" -o build/ws_bridge.o

BIN="build/plasm-qwen38-stq-gfx1151"
ld -static -nostdlib -z noexecstack -o "$BIN" \
    build/qwen38_main.o build/qwen38_forward.o build/qwen38_weights_load.o \
    build/qwen38_safetensors.o build/qwen38_ple_io.o build/dsv41_tokenizer.o \
    build/kfd.o build/weight_stream.o build/ws_kfd_copy.o build/ws_bridge.o

if readelf -lW "$BIN" | grep -q INTERP; then
    echo "ERROR: $BIN is not static (INTERP present)" >&2; exit 1
fi
if readelf -lW "$BIN" | grep GNU_STACK | grep -q RWE; then
    echo "ERROR: $BIN has executable GNU_STACK" >&2; exit 1
fi

echo "GFX1151 QWEN38-STQ BUILD OK: $B/q38/$BIN"
