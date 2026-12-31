#!/bin/bash
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# See LICENSE in the repository root.

# arch/gfx1151/tools/build_qwen4_stq.sh - build Plasm's zero-libc Qwen4-35B-A3B
# Sushi 2.0 STQ Engine (plasm-qwen4-stq-gfx1151) for gfx1151 (Strix Halo APU).
set -euo pipefail

PORT="${PORT:-$(cd "$(dirname "$0")/../../.." && pwd)}"
WORK="${WORK:-$PORT/arch/gfx1151/build}"
B="${B:-$WORK/engine_qwen4_stq}"
NASM="${NASM:-nasm}"
LD="${LD:-ld}"
LLVM="${LLVM:-/opt/rocm/llvm/bin}"
MC="$LLVM/llvm-mc"
LLD="$LLVM/ld.lld"
OBJDUMP="$LLVM/llvm-objdump"
TRANSLATE="$PORT/arch/gfx1151/translate/plasm_isa.py"
AMDGPU="$PORT/toolchain/verify/amdgpu.py"
MKBLOB="$PORT/arch/gfx1151/tools/mkblob.py"
PF_C="${PF_C:-256}"

SRC="$PORT/arch/gfx1201/engines/qwen4-stq"
Q4="$PORT/arch/gfx1201/engines/qwen4"
Q4EX="$PORT/arch/gfx1201/engines/qwen4-exl3/q4_extra"
Q4CTX="$PORT/arch/gfx1151/engines/qwen4ctx"
STQ="$PORT/serving/stq"
DSVPF="$PORT/arch/gfx1201/engines/deepseek_v41/kernels_pf"

rm -rf "$B"
mkdir -p "$B/qwen4_stq/build" "$B/work"
cp "$PORT/arch/gfx1151/runtime/kfd_consts.inc" "$B/kfd_consts.inc"
cp "$PORT/arch/gfx1151/runtime/kfd.asm" "$B/kfd.asm"
cp "$SRC/qwen4_stq_consts.inc" "$SRC/qwen4_stq_loader.asm" "$SRC/qwen4_stq_tok_json.asm" \
   "$SRC/qwen4_stq_forward.asm" "$SRC/qwen4_stq_prefill.asm" "$SRC/qwen4_stq_main.asm" \
   "$B/qwen4_stq/"

cd "$B/qwen4_stq"

# Translate & pack a gfx1201 NASM kernel -> gfx1151 AMDHSA blob via plasm_isa.py
build_translated_kblob() {
  local name="$1"
  local asm_src="$2"
  local inc_dir="$3"
  local extra_inc="${4:-}"
  local w="$B/work/$name"
  mkdir -p "$w"
  local inc_flags=(-I"$PORT/toolchain/isa/" -I"$inc_dir")
  if [ -n "$extra_inc" ]; then
    inc_flags+=(-I"$extra_inc")
  fi
  "$NASM" -Wall -Werror "${inc_flags[@]}" -f bin "$asm_src" -o "$w/k.gfx12.bin"
  python3 -I "$TRANSLATE" split "$w/k.gfx12.bin" "$w/k.code" "$w/k.desc.json"
  printf '.text\n.p2align 8\nplasm_kernel:\n.incbin "%s"\n' "$w/k.code" > "$w/k.wrap.s"
  "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj "$w/k.wrap.s" -o "$w/k.wrap.o"
  "$OBJDUMP" -d --mcpu=gfx1201 --mattr=+wavefrontsize32 "$w/k.wrap.o" > "$w/k.gfx12.dis"
  python3 -I "$TRANSLATE" rtsrc "$w/k.gfx12.dis" "$w/k.desc.json" "$w/k.rt.s"
  "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj "$w/k.rt.s" -o "$w/k.rt.o"
  python3 -I "$TRANSLATE" elftext "$w/k.rt.o" "$w/k.rt.code"
  python3 -I "$TRANSLATE" cmp "$w/k.code" "$w/k.rt.code" "$w/k.gfx12.dis"
  python3 -I "$TRANSLATE" translate "q4stq/$name" "$w/k.gfx12.dis" "$w/k.desc.json" "$w/k.gfx11.s" "$w/report.json"
  if grep -q 'HAND-REWRITE' "$w/k.gfx11.s"; then
    echo "ERROR: HAND-REWRITE in $name" >&2
    exit 1
  fi
  "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj "$w/k.gfx11.s" -o "$w/k.gfx11.o"
  python3 -I "$TRANSLATE" elftext "$w/k.gfx11.o" "$w/k.gfx11.code"
  python3 -I "$TRANSLATE" pack "$w/k.gfx11.code" "$w/k.desc.json" "$w/report.json" "build/$name.bin"
  python3 -c 'import pathlib,sys; p=pathlib.Path(sys.argv[1]); b=p.read_bytes(); c=b[256:]; n=next((i for i in range(len(c),0,-4) if c[i-4:i]!=b"\x00\x00\x9f\xbf"),0); p.write_bytes(b[:256]+c[:n])' "build/$name.bin"
  "$OBJDUMP" -d --mcpu=gfx1151 --mattr=+wavefrontsize32 "$w/k.gfx11.o" > "$w/k.gfx11.dis"
  if grep -qiE 'invalid|<unknown>' "$w/k.gfx11.dis"; then
    echo "BAD DECODE in $name" >&2
    exit 1
  fi
  python3 -I "$TRANSLATE" verify "$w/k.gfx11.dis" "$w/k.gfx11.s" "$(stat -c %s "$w/k.gfx11.code")"
}

# Build a native gfx1151 .s kernel blob via llvm-mc + ld.lld + mkblob.py
build_native_s_kblob() {
  local name="$1"
  local s_src="$2"
  local w="$B/work/$name"
  mkdir -p "$w"
  "$MC" -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj \
    "$s_src" -o "$w/k.o"
  "$LLD" -shared "$w/k.o" -o "$w/k.so" 2>/dev/null || cp "$w/k.o" "$w/k.so"
  "$OBJDUMP" -d --mcpu=gfx1151 --mattr=+wavefrontsize32 "$w/k.so" > "$w/k.dis"
  if grep -qiE 'invalid|<unknown>' "$w/k.dis"; then
    echo "BAD DECODE in $name" >&2
    exit 1
  fi
  python3 -I "$MKBLOB" "$w/k.so" "$name" "build/$name.bin"
}

# 1. Translate Qwen4 base decode kernels
for k in k_gemv_q8 k_gemv_q8_b4_fast k_gemv_q8_b4_k8192 k_gemv_q8_b4_k256 \
         k_gemv_bf16 k_gemv_bf16_b8_fast k_gemv_f32 \
         k_hc_norm k_hc_pre_mix k_hc_combine k_hc_up_mix_b4 \
         k_ple_conv_add k_ple_conv_add_b8 \
         k_conv4_silu k_conv4_silu_b4 k_delta128_b4_fast \
         k_moe_router k_router_dedup_b8 \
         k_swiglu k_scale_silu k_add_shexp k_init_hc k_quant_q8_1 \
         k_copy_f32 k_mtp_pack_eh k_argmax_s1 k_argmax_s2; do
  build_translated_kblob "$k" "$Q4/kernels/$k.asm" "$Q4/kernels/"
done

# 2. Translate F32 GDN + B=1 MoE dedup kernels
for k in k_delta128_f32 k_gdn_norm_gate_f32 k_moe_dedup_b1; do
  build_translated_kblob "$k" "$Q4EX/$k.asm" "$Q4EX/"
done

# 3. Translate STQ decode & 2-bit head screen kernels
for k in k_stq_spec1_gemv k_stq_spec1_n64_fast k_stq_spec1_n96_fast \
         k_stq_split_reduce k_stq_pair1_moe_gu k_stq_pair1_moe_dn \
         k_stq_build_head_2bit k_stq_head_screen_2bit \
         k_stq_head_pick_toph k_stq_head_verify_n96; do
  build_translated_kblob "$k" "$STQ/$k.asm" "$STQ/"
done

# 4. Translate non-WMMA prefill glue kernels + local Qwen4-STQ glue kernels
for k in k_dsv41_had128_suh_batch k_dsv41_pf_glue; do
  build_translated_kblob "$k" "$DSVPF/$k.asm" "$DSVPF/" "$STQ/"
done
for k in k_q4stq_exp_gather k_q4stq_pf_moe_prep; do
  build_translated_kblob "$k" "$SRC/kernels/$k.asm" "$SRC/kernels/" "$STQ/"
done
build_translated_kblob "k_stream_copy" "$PORT/serving/k_stream_copy.asm" "$PORT/serving/"

# 5. Native gfx1151 FP16 WMMA STQ prefill kernels
for k in k_stq_spec1_n96_wmma_pf k_stq_spec1_n64_wmma_pf \
         k_stq_pair1_wmma_moe_gu k_stq_pair1_wmma_moe_dn; do
  build_native_s_kblob "$k" "$DSVPF/gfx1151/$k.s"
done

# 6. Native gfx1151 QSA kernels (FP16 KV)
QSA_OUT="$B/work/qsa"
MCPU=gfx1151 QSA_KV_F16=1 LLVM="$LLVM" OUT="$QSA_OUT" bash "$Q4CTX/build_qsa.sh"
for k in k_qsa_qk_rope k_qsa_iprep k_qsa_score k_qsa_topk \
         k_qsa_attn k_qsa_combine k_qsa_attn_pf; do
  cp "$QSA_OUT/$k.bin" build/
done

# 7. Native gfx1151 split pf_gdn_scan (F32 pre-norm output) + pf_conv_c (modes 0/1) + pf_misc_*
PF_OUT="$B/work/pf_split"
mkdir -p "$PF_OUT"
python3 -I - "$Q4CTX" "$PF_OUT" <<'PY'
import os, sys
sys.path.insert(0, sys.argv[1])
import gen_pf
out = sys.argv[2]
for name in ("pf_gdn_scan", "pf_conv_c", "pf_misc_ple_gate", "pf_misc_ple_conv",
             "pf_misc_rowdot", "pf_misc_mtp_pack", "pf_misc_rowcopy"):
    txt = gen_pf.GEN_GFX1201[name]()
    bad = gen_pf.check_vopd(txt)
    if bad:
        sys.exit(f"{name}: VOPD parity violations: {bad[:3]}")
    with open(os.path.join(out, name + ".s"), "w") as f:
        f.write(gen_pf.LICENSE_HEADER + txt)
PY
for k in pf_gdn_scan pf_conv_c pf_misc_ple_gate pf_misc_ple_conv \
         pf_misc_rowdot pf_misc_mtp_pack pf_misc_rowcopy; do
  build_native_s_kblob "$k" "$PF_OUT/$k.s"
done

# 8. Native gfx1151 pf_gemm kernels (Q8_0 HC / BA + BF16 router / PLE / indexer)
PFG_OUT="$B/work/pf_gemm"
MCPU=gfx1151 LLVM="$LLVM" OUT="$PFG_OUT" bash "$Q4CTX/pf_gemm/build_pf.sh" "$PF_C"
cp "$PFG_OUT/src/pf_abi.inc" .
cp "$PFG_OUT/bin/pf_gemm_hc_dn_c${PF_C}.bin" build/
cp "$PFG_OUT/bin/pf_gemm_hc_up_c${PF_C}.bin" build/
cp "$PFG_OUT/bin/pf_gemm_ba_c${PF_C}.bin" "build/pf_gemm_gdn_ba_c${PF_C}.bin"
cp "$PFG_OUT/bin/pf_gemm_bf16_router_c${PF_C}.bin" build/
cp "$PFG_OUT/bin/pf_gemm_bf16_ple_c${PF_C}.bin" build/
cp "$PFG_OUT/bin/pf_gemm_bf16_indexer_c${PF_C}.bin" build/

# 9. Verify ALL 69 gfx1151 kernel blobs via amdgpu.py
QSA_ROPE_TAB_BYTES=$(( 4 * $(grep -c '^ *\.long' "$Q4CTX/qsa_rope_tab.inc") ))
for kb in build/*.bin; do
  tab=0
  case "$(basename "$kb")" in
    k_qsa_qk_rope.bin|k_qsa_iprep.bin) tab=$QSA_ROPE_TAB_BYTES ;;
  esac
  python3 -I "$AMDGPU" --arch gfx1151 --skip-desc 256 --data-tail "$tab" --objdump "$OBJDUMP" "$kb" | tail -n 1
done

# 10. Assemble zero-libc x86-64 host engine + runtime objects (-DGFX1151)
WFLAGS=(-f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -DGFX1151 -DKBIN_DIR=build "-DPF_C=$PF_C")
INCS=(-I.. -I. -I"$PORT/serving" -I"$STQ")

"$NASM" -f elf64 -Wall -Werror -w-reloc-rel -w-reloc-abs -I.. ../kfd.asm -o build/kfd.o
"$NASM" -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I"$PORT/serving" "$PORT/serving/weight_stream.asm" -o build/weight_stream.o
"$NASM" -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I"$PORT/serving" "$PORT/serving/ws_kfd_copy.asm" -o build/ws_kfd_copy.o
"$NASM" -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I"$PORT/serving" "$PORT/serving/ws_bridge.asm" -o build/ws_bridge.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen4_stq_loader.asm -o build/qwen4_stq_loader.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen4_stq_tok_json.asm -o build/qwen4_stq_tok_json.o
"$NASM" -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -DGFX1151 \
  -DTOK_TEST_MAX_IDS=1048576 -I.. -I"$Q4" "$Q4/tokenizer_qwen4.asm" -o build/tokenizer_qwen4.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen4_stq_forward.asm -o build/qwen4_stq_forward.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen4_stq_prefill.asm -o build/qwen4_stq_prefill.o
"$NASM" "${WFLAGS[@]}" "${INCS[@]}" qwen4_stq_main.asm -o build/qwen4_stq_main.o

ENGINE_OBJS=(build/qwen4_stq_main.o build/qwen4_stq_loader.o build/qwen4_stq_tok_json.o \
             build/tokenizer_qwen4.o build/qwen4_stq_forward.o build/qwen4_stq_prefill.o \
             build/weight_stream.o build/ws_kfd_copy.o build/ws_bridge.o)
HOST_OBJS=("${ENGINE_OBJS[@]}" build/kfd.o)
python3 "$PORT/toolchain/verify/x86_call_clobber.py" "${ENGINE_OBJS[@]}"

# 11. Link static zero-libc ELF64 binary
BIN="build/plasm-qwen4-stq-gfx1151"
"$LD" -static -nostdlib -z noexecstack -o "$BIN" "${HOST_OBJS[@]}"

# 12. Verify zero-libc static ELF64 + non-executable stack
python3 -I "$PORT/toolchain/verify/host_elf.py" --static "$BIN"
if readelf -lW "$BIN" | grep -q INTERP; then
  echo "ERROR: $BIN is not static (INTERP present)" >&2
  exit 1
fi
if readelf -lW "$BIN" | grep GNU_STACK | grep -q RWE; then
  echo "ERROR: $BIN has executable GNU_STACK" >&2
  exit 1
fi

sha256sum "$BIN"
echo "GFX1151 QWEN4-STQ BUILD OK: $B/qwen4_stq/$BIN"
