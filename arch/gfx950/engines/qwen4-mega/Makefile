# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Qwen4-35B-A3B on MI355X (gfx950) in one persistent kernel, with the DFlash2 drafter inside it.
#
#   python3 pack_qwen4_mega.py CHECKPOINT_DIR DRAFTER.safetensors DIR/qwen4-35b-a3b/qwen4_mega.bin
#   make && build/qwen4_mega --model-dir DIR --max-tokens 1024 "prompt"
#
# The tokenizer comes from the GGUF file of ../qwen4 in DIR/qwen4-35b-a3b.
ROOT  := ../../../..
RT    := $(ROOT)/arch/gfx950/runtime
ISA   := $(ROOT)/toolchain/isa
TOOLS := $(ROOT)/arch/gfx950/tools
QWEN4 := ../qwen4
BUILD := build
LLVM  ?= /opt/rocm/llvm/bin
OBJDUMP ?= $(LLVM)/llvm-objdump
NASMH := nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I$(RT) -I$(QWEN4) -I. -f elf64

.PHONY: all verify import clean

all: $(BUILD)/qwen4_mega

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/k_qwen4_mega.bin: kernels/k_qwen4_mega.asm $(ISA)/cdna4_gfx950.inc $(ISA)/cdna4_gfx950_ext.inc | $(BUILD)
	nasm -I$(ISA)/ -Wall -Werror -f bin $< -o $@

$(BUILD)/main.o: main.asm $(BUILD)/k_qwen4_mega.bin $(RT)/kfd_consts.inc $(RT)/model_paths.inc | $(BUILD)
	$(NASMH) $< -o $@

$(BUILD)/gguf_qwen4.o: $(QWEN4)/gguf_qwen4.asm $(QWEN4)/qwen4_consts.inc $(RT)/kfd_consts.inc | $(BUILD)
	$(NASMH) -DMETA_ONLY $< -o $@

$(BUILD)/tokenizer_qwen4.o: $(QWEN4)/tokenizer_qwen4.asm $(RT)/kfd_consts.inc | $(BUILD)
	$(NASMH) $< -o $@

$(BUILD)/kfd.o: $(RT)/kfd.asm $(RT)/kfd_consts.inc | $(BUILD)
	$(NASMH) $< -o $@

$(BUILD)/qwen4_mega: $(BUILD)/main.o $(BUILD)/gguf_qwen4.o $(BUILD)/tokenizer_qwen4.o $(BUILD)/kfd.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(BUILD)/qwen4_mega
	python3 $(ROOT)/toolchain/verify/rdna.py --arch gfx950 --objdump $(OBJDUMP) --skip-desc 256 $(BUILD)/k_qwen4_mega.bin | tail -n 1
	! readelf -lW $(BUILD)/qwen4_mega | grep -q INTERP
	readelf -lW $(BUILD)/qwen4_mega | grep GNU_STACK

# Compile kernels/qwen4_mega.hip and import it as macro assembly. ROCm 7.0's compiler reproduces the
# committed k_qwen4_mega.asm. ROCM: the ROCm installation (headers and device libraries).
ROCM ?= /opt/rocm
import: kernels/qwen4_mega.hip $(wildcard kernels/*.h) | $(BUILD)
	$(LLVM)/clang++ -x hip --offload-arch=gfx950:xnack- --offload-device-only --rocm-path=$(ROCM) --hip-path=$(ROCM) \
	  -O3 -std=c++17 -ffp-contract=off -S $< -o $(BUILD)/qwen4_mega.s
	python3 $(TOOLS)/finish_inline_asm.py $(BUILD)/qwen4_mega.s --first-agpr 90
	$(LLVM)/clang -target amdgcn-amd-amdhsa -mcpu=gfx950:xnack- $(BUILD)/qwen4_mega.s -o $(BUILD)/qwen4_mega.co
	python3 $(TOOLS)/hsaco2plasm.py --llvm $(LLVM) --out kernels --inc $(ISA)/cdna4_gfx950_ext.inc $(BUILD)/qwen4_mega.co

clean:
	rm -rf $(BUILD)
