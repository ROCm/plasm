#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# arch/gfx1151/tools/build_mistral5_nano.sh - Build Mistral 5 Nano (NemoChonk-Nano-95B-A7B-Preview-EXL3-INT8)
# pure-ASM /dev/kfd engine (TP=1, full Wide-M WMMA Chunked Prefill + MTP=3 Decode) + unit test harnesses
# for AMD Strix Halo (gfx1151, RDNA 3.5).
#
# Zero libc, zero ROCm runtime, zero HIP. CPU-only build (nasm, ROCm LLVM >= 20, GNU ld, python3).
#
# Outputs under $B/mistral5_nano/:
#   build/mistral5_nano_gfx1151               (CLI binary, full wide-M chunked prefill + MTP=3)
#   build/mistral5_nano_gfx1151_serve         (-DSERVE_STDIN persistent server binary)
#   build_ktest/test_exl3_kernels_gfx1151     (EXL3 decode WMMA + LM head + BF16 GEMV unit test)
#   build_nonlin/test_nonlin_kernels_gfx1151  (GDP-3 + DSA FP8 + Router + Wide-RW unit test)
#   build_pf/test_pf_kernels_gfx1151          (ALL 8 Wide-M WMMA + FP8 prefill kernel unit tests)
set -euo pipefail

PORT="${PORT:-$(cd "$(dirname "$0")/../../.." && pwd)}"
WORK="${WORK:-$PORT/arch/gfx1151/build/mistral5_nano}"
B="${B:-$WORK/engine}"
LLVM="${LLVM:-/opt/rocm/llvm/bin}"
NASM="${NASM:-$(command -v nasm || echo /home/davidtai/plasm-work/toolchain/nasm/bin/nasm)}"
MAX_SEQ="${MAX_SEQ:-131072}"

MC="$LLVM/llvm-mc"
LLD="$LLVM/ld.lld"
OBJDUMP="$LLVM/llvm-objdump"
M5_GFX12="$PORT/arch/gfx1201/engines/mistral5_nano"
M5_GFX11="$PORT/arch/gfx1151/engines/mistral5_nano"

for t in "$NASM" "$MC" "$LLD" "$OBJDUMP"; do
  [ -x "$t" ] || command -v "$t" >/dev/null || { echo "FAIL missing tool: $t" >&2; exit 1; }
done

KBIN="$WORK/kbin"
mkdir -p "$KBIN" "$WORK/isa" "$WORK/sys" "$WORK/native" "$WORK/pf_wmma"

echo "=== [1/5] Translating 18 non-WMMA gfx1201 kernels -> gfx1151 ==="
NASM="$NASM" LLVM="$LLVM" bash "$PORT/arch/gfx1151/translate/build_kernels.sh" \
  -o "$WORK/isa" "$PORT/arch/gfx1151/translate/lists/mistral5_nano.txt"
cp "$WORK/isa/bin/"*.bin "$KBIN/"

echo "=== [2/5] Translating 7 coherent sys-bypass + router_sort kernels -> gfx1151 ==="
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_sys_bypass.py" "$WORK/sys" \
  "$M5_GFX12/kernels/k_m5_argmax_embed.asm" \
  "$M5_GFX12/kernels/k_m5_lmhead_reduce_tp.asm" \
  "$M5_GFX12/kernels/k_m5_ar_pair.asm" \
  "$M5_GFX12/kernels/k_m5_ar_wide_write.asm" \
  "$M5_GFX12/kernels/k_m5_pf_embed.asm" \
  "$M5_GFX12/kernels/k_m5_pf_ar_wide_write.asm" \
  "$M5_GFX12/kernels/k_m5_pf_router_sort.asm"
cp "$WORK/sys/bin/"*.bin "$KBIN/"

echo "=== [3/5] Assembling 4 native gfx1151 INT8-WMMA decode kernels ==="
build_native() {
  local src="$1" sym="$2" out="$3"
  shift 3
  "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 "$@" -filetype=obj "$src" -o "$WORK/native/$sym.o"
  "$LLD" -shared "$WORK/native/$sym.o" -o "$WORK/native/$sym.so"
  "$OBJDUMP" -d --mcpu=gfx1151 --mattr=+wavefrontsize32 "$WORK/native/$sym.so" > "$WORK/native/$sym.dis"
  if grep -qiE 'invalid|<unknown>' "$WORK/native/$sym.dis"; then
    echo "FAIL bad decode in native kernel $sym" >&2
    exit 1
  fi
  python3 -I "$PORT/arch/gfx1151/tools/mkblob.py" "$WORK/native/$sym.so" "$sym" "$out"
  python3 -I "$PORT/arch/gfx1151/tests/qwen4ctx/kd_check.py" "$out"
}

build_native "$M5_GFX11/kernels/k_m5_exl3_k12.s"  k_m5_exl3_k12        "$KBIN/k_m5_exl3_k12.bin"
build_native "$M5_GFX11/kernels/k_m5_exl3_k12.s"  k_m5_exl3_k12_crelu2 "$KBIN/k_m5_exl3_k12_crelu2.bin" --defsym FUSE_CRELU2=1
build_native "$M5_GFX11/kernels/k_m5_moe_w1_k6.s" k_m5_moe_w1_k6       "$KBIN/k_m5_moe_w1_k6.bin"
build_native "$M5_GFX11/kernels/k_m5_moe_w2_k7.s" k_m5_moe_w2_k7       "$KBIN/k_m5_moe_w2_k7.bin"
build_native "$M5_GFX11/kernels/k_stream_copy.s"  k_stream_copy        "$KBIN/k_stream_copy.bin"

echo "=== [4/5] Lowering 9 WMMA / software-OCP-FP8 kernels (7 prefill + 2 Split-S/KV DSA) -> gfx1151 ==="
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_dsa_score_topk.asm"
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_dsa_mqa.asm"
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_pf_bf16_gemm.asm"
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_pf_exl3_k12.asm"
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_pf_exl3_k12.asm" --out-name k_m5_pf_exl3_k12_crelu2 --nasm-def FUSE_CRELU2
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_pf_moe_w1_k6.asm"
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_pf_moe_w2_k7.asm"
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_pf_gdp3_chunk.asm"
NASM="$NASM" LLVM="$LLVM" python3 -I "$M5_GFX11/translate_pf_wmma.py" "$WORK/pf_wmma" "$M5_GFX12/kernels/k_m5_pf_dsa_flash.asm"
cp "$WORK/pf_wmma/bin/"*.bin "$KBIN/"

echo "=== [4a/5] Building & translating 12 FAST6-G1 + STQ PAIR1 kernels -> gfx1151 ==="
make -C "$PORT/serving/fast_dense" NASM="$NASM" LLVM="$LLVM" verify-gfx1151
make -C "$PORT/serving/stq" NASM="$NASM" LLVM="$LLVM" verify-gfx1151
for k in k_fast6_g1_dequant_rows k_fast6_g1_gemv k_fast6_g1_quant_x \
         k_fast6_g1_pf_wmma k_fast6_g1_build_head_2bit k_fast6_g1_head_verify; do
  cp "$PORT/serving/fast_dense/build/gfx1151/$k.bin" "$KBIN/$k.bin"
done
for k in k_stq_head_screen_2bit k_stq_head_pick_toph \
         k_stq_pair1_m5_w1_crelu2 k_stq_pair1_m5_w2 \
         k_stq_pair1_m5_pf_w1_crelu2 k_stq_pair1_m5_pf_w2; do
  cp "$PORT/serving/stq/build/gfx1151/$k.bin" "$KBIN/$k.bin"
done

echo "=== [4b/5] Verifying ALL gfx1151 blobs via llvm-objdump --mcpu=gfx1151 ==="
for b in "$KBIN"/*.bin; do
  python3 -I - "$b" "$MC" "$OBJDUMP" << 'PY'
import struct, subprocess, sys, tempfile
from pathlib import Path
blob = Path(sys.argv[1]).read_bytes()
mc, objdump = sys.argv[2], sys.argv[3]
assert len(blob) > 256, f"{sys.argv[1]} too short"
entry_off = struct.unpack_from("<q", blob, 0x10)[0]
assert entry_off == 256, f"{sys.argv[1]} entry_off={entry_off}"
code = blob[256:]
with tempfile.TemporaryDirectory() as td:
    c = Path(td) / "c.bin"
    s = Path(td) / "w.s"
    o = Path(td) / "w.o"
    c.write_bytes(code)
    s.write_text(f'.text\n.p2align 8\nk:\n.incbin "{c}"\n')
    subprocess.run([mc, "-triple=amdgcn-amd-amdhsa", "-mcpu=gfx1151", "-mattr=+wavefrontsize32",
                    "-filetype=obj", str(s), "-o", str(o)], check=True)
    out = subprocess.check_output([objdump, "-d", "--mcpu=gfx1151", "--mattr=+wavefrontsize32", str(o)], text=True)
    bad = [ln for ln in out.splitlines() if "invalid" in ln.lower() or "<unknown>" in ln.lower()]
    if bad:
        raise SystemExit(f"FAIL {sys.argv[1]}: {bad[:3]}")
PY
done
N_BLOBS=$(find "$KBIN" -maxdepth 1 -name '*.bin' | wc -l)
echo "ALL $N_BLOBS gfx1151 kernel blobs verified with 0 invalid instructions!"

echo "=== [5/5] Staging & linking Mistral 5 Nano TP=1 gfx1151 engine (Wide-M Prefill + MTP=3) + unit tests ==="
rm -rf "$B/mistral5_nano"
mkdir -p "$B/mistral5_nano/build" "$B/mistral5_nano/build_ktest" "$B/mistral5_nano/build_nonlin" "$B/mistral5_nano/build_pf"

cp "$PORT/arch/gfx1151/runtime/kfd_consts.inc" "$B/kfd_consts.inc"
printf '\n%%define KFD_MGPU_ALL_VISIBLE (1 << 31)\n' >> "$B/kfd_consts.inc"
cp "$PORT/arch/gfx1151/runtime/kfd.asm" "$B/kfd.asm"
cp "$M5_GFX11/kfd_mgpu_tp1_gfx1151.asm" "$B/kfd_mgpu.asm"

cp "$M5_GFX12/m5_consts.inc" "$M5_GFX12/main.asm" "$M5_GFX12/safetensors_m5.asm" "$M5_GFX12/safetensors_m5_stq.asm" \
   "$M5_GFX12/test_exl3_kernels.asm" "$M5_GFX12/test_exl3_kernels.py" \
   "$M5_GFX12/test_nonlin_kernels.asm" "$M5_GFX12/test_nonlin_kernels.py" \
   "$M5_GFX12/test_pf_kernels.asm" "$M5_GFX12/test_pf_kernels.py" \
   "$B/mistral5_nano/"

cp "$KBIN/"*.bin "$B/mistral5_nano/build/"
cp "$KBIN/"*.bin "$B/mistral5_nano/build_ktest/"
cp "$KBIN/"*.bin "$B/mistral5_nano/build_nonlin/"
cp "$KBIN/"*.bin "$B/mistral5_nano/build_pf/"

# gfx1151 lowered k_m5_pf_gdp3_chunk is ~40 KiB (> 32 KiB default slot in test_pf_kernels.asm);
# bump staged test_pf_kernels.asm KERN_STRIDE to 64 KiB (8 * 64 KiB = 512 KiB < 1 MiB KERNARG_OFF).
sed -i 's/%define KERN_STRIDE[[:space:]]*0x8000/%define KERN_STRIDE   0x10000/; s/shl eax,15[[:space:]]*; \* KERN_STRIDE/shl eax,16 ; * KERN_STRIDE/' "$B/mistral5_nano/test_pf_kernels.asm"

cd "$B/mistral5_nano"
W=(-Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs "-DM5_MAX_SEQ=$MAX_SEQ")

"$NASM" -Wall -Werror -w-reloc-rel -w-reloc-abs -I.. -f elf64 ../kfd.asm -o build/kfd.o
"$NASM" -Wall -Werror -w-reloc-rel -w-reloc-abs -I.. -f elf64 ../kfd_mgpu.asm -o build/kfd_mgpu.o
"$NASM" -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I"$PORT/serving" -f elf64 "$PORT/serving/weight_stream.asm" -o build/weight_stream.o
"$NASM" -DWS_KFD_MGPU -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I"$PORT/serving" -f elf64 "$PORT/serving/ws_kfd_copy.asm" -o build/ws_kfd_copy.o
"$NASM" "${W[@]}" -I.. -I"$PORT/serving" -I. -f elf64 safetensors_m5.asm -o build/safetensors_m5.o
"$NASM" "${W[@]}" -I.. -I"$PORT/serving" -I"$PORT/serving/fast_dense" -I"$PORT/serving/stq" -I. -f elf64 safetensors_m5_stq.asm -o build/safetensors_m5_stq.o
"$NASM" "${W[@]}" -I.. -I"$PORT/serving" -I. -f elf64 main.asm -o build/main.o
"$NASM" "${W[@]}" -DSERVE_STDIN -I.. -I"$PORT/serving" -I. -f elf64 main.asm -o build/main_serve.o

ld -static -nostdlib -z noexecstack -o build/mistral5_nano_gfx1151 \
  build/main.o build/safetensors_m5.o build/safetensors_m5_stq.o build/kfd_mgpu.o build/kfd.o build/weight_stream.o build/ws_kfd_copy.o
ld -static -nostdlib -z noexecstack -o build/mistral5_nano_gfx1151_serve \
  build/main_serve.o build/safetensors_m5.o build/safetensors_m5_stq.o build/kfd_mgpu.o build/kfd.o build/weight_stream.o build/ws_kfd_copy.o

"$NASM" "${W[@]}" -I.. -I. -f elf64 test_exl3_kernels.asm -o build_ktest/test_exl3_kernels.o
ld -static -nostdlib -z noexecstack -o build_ktest/test_exl3_kernels_gfx1151 \
  build_ktest/test_exl3_kernels.o build/kfd.o

"$NASM" "${W[@]}" -I.. -I. -f elf64 test_nonlin_kernels.asm -o build_nonlin/test_nonlin_kernels.o
ld -static -nostdlib -z noexecstack -o build_nonlin/test_nonlin_kernels_gfx1151 \
  build_nonlin/test_nonlin_kernels.o build/kfd_mgpu.o build/kfd.o

"$NASM" "${W[@]}" -I.. -I. -f elf64 test_pf_kernels.asm -o build_pf/test_pf_kernels.o
ld -static -nostdlib -z noexecstack -o build_pf/test_pf_kernels_gfx1151 \
  build_pf/test_pf_kernels.o build/kfd.o

# The staged Python drivers look up these executable names.
ln -s test_exl3_kernels_gfx1151 build_ktest/test_exl3_kernels
ln -s test_pf_kernels_gfx1151 build_pf/test_pf_kernels

for bin in build/mistral5_nano_gfx1151 build/mistral5_nano_gfx1151_serve \
           build_ktest/test_exl3_kernels_gfx1151 build_nonlin/test_nonlin_kernels_gfx1151 \
           build_pf/test_pf_kernels_gfx1151; do
  if readelf -lW "$bin" | grep -q INTERP; then
    echo "FAIL $bin is not static!" >&2
    exit 1
  fi
done

sha256sum build/mistral5_nano_gfx1151 build/mistral5_nano_gfx1151_serve \
          build_ktest/test_exl3_kernels_gfx1151 build_nonlin/test_nonlin_kernels_gfx1151 \
          build_pf/test_pf_kernels_gfx1151
echo "BUILD OK: $B/mistral5_nano/build (M5_MAX_SEQ=$MAX_SEQ)"
