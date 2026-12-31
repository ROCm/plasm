# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# ============================================================================
# arch/gfx1201/engines/hy41_flash/kernels/Makefile
# Builds and verifies all 11 custom Hy4.1-Flash GPU kernels for both gfx1201
# (RDNA4) and gfx1151 (RDNA3.5 auto-translated via plasm_isa.py), plus the
# live GPU golden-oracle test harness.
# ============================================================================

ROOT      := ../../../../..
NASM      ?= nasm
CC        ?= gcc
PYTHON    ?= python3
LLVM      ?= /opt/rocm/llvm/bin
MC        := $(LLVM)/llvm-mc
OBJDUMP   := $(LLVM)/llvm-objdump
AMDGPU    := $(ROOT)/toolchain/verify/amdgpu.py
TRANSLATE := $(ROOT)/arch/gfx1151/translate/plasm_isa.py

INC_GPU   := -I. -I$(ROOT)/toolchain/isa
CFLAGS    := -O2 -Wall -Wextra -Werror -std=c11

KERNELS := \
	k_hy41_bf16_gemm \
	k_hy41_ihc_pre \
	k_hy41_ihc_post \
	k_hy41_mla_prep \
	k_hy41_mla_absorb \
	k_hy41_mla_attn \
	k_hy41_indexer_pool \
	k_hy41_indexer_score_topk \
	k_hy41_router_top16 \
	k_hy41_engram \
	k_hy41_aux

BUILD      := build
GFX12_BINS := $(patsubst %,$(BUILD)/gfx1201/%.bin,$(KERNELS))
GFX11_BINS := $(patsubst %,$(BUILD)/gfx1151/%.bin,$(KERNELS))

.PHONY: all gfx1201 gfx1151 verify-gfx1201 verify-gfx1151 clean

all: gfx1201

gfx1201: $(GFX12_BINS) $(BUILD)/test_hy41_kernels_gfx1201

gfx1151: $(GFX11_BINS) $(BUILD)/test_hy41_kernels_gfx1151

$(BUILD) $(BUILD)/gfx1201 $(BUILD)/gfx1151 $(BUILD)/work:
	mkdir -p $@

$(BUILD)/gfx1201/%.bin: %.asm hy41_gpu_isa.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)/gfx1201
	$(NASM) -Wall -Werror $(INC_GPU) -f bin $< -o $@

verify-gfx1201: $(GFX12_BINS)
	@for k in $(KERNELS); do \
		out=$$($(PYTHON) $(AMDGPU) --arch gfx1201 --skip-desc 256 --objdump $(OBJDUMP) $(BUILD)/gfx1201/$$k.bin) || exit 1; \
		printf '%s\n' "$$out" | tail -n 1; \
	done
	@echo "GFX1201_VERIFY_OK: all 11 Hy4.1 kernels verified (0 invalid)"

$(BUILD)/gfx1151/%.bin: $(BUILD)/gfx1201/%.bin | $(BUILD)/gfx1151 $(BUILD)/work
	@w=$(BUILD)/work/$*; mkdir -p gfx1151 $$w && \
	$(PYTHON) -I $(TRANSLATE) split $< $$w/k.code $$w/k.desc.json && \
	printf '.text\n.p2align 8\nplasm_kernel:\n.incbin "%s"\n' "$$w/k.code" > $$w/k.wrap.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj $$w/k.wrap.s -o $$w/k.wrap.o && \
	$(OBJDUMP) -d --mcpu=gfx1201 --mattr=+wavefrontsize32 $$w/k.wrap.o > $$w/k.gfx12.dis && \
	$(PYTHON) -I $(TRANSLATE) rtsrc $$w/k.gfx12.dis $$w/k.desc.json $$w/k.rt.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj $$w/k.rt.s -o $$w/k.rt.o && \
	$(PYTHON) -I $(TRANSLATE) elftext $$w/k.rt.o $$w/k.rt.code && \
	$(PYTHON) -I $(TRANSLATE) cmp $$w/k.code $$w/k.rt.code $$w/k.gfx12.dis && \
	$(PYTHON) -I $(TRANSLATE) translate hy41/$$* $$w/k.gfx12.dis $$w/k.desc.json gfx1151/$*.s $$w/report.json && \
	! grep -q HAND-REWRITE gfx1151/$*.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj gfx1151/$*.s -o $$w/k.gfx11.o && \
	$(PYTHON) -I $(TRANSLATE) elftext $$w/k.gfx11.o $$w/k.gfx11.code && \
	$(PYTHON) -I $(TRANSLATE) pack $$w/k.gfx11.code $$w/k.desc.json $$w/report.json $@ && \
	$(PYTHON) -c 'import pathlib,sys; p=pathlib.Path(sys.argv[1]); b=p.read_bytes(); c=b[256:]; n=next((i for i in range(len(c),0,-4) if c[i-4:i]!=b"\x00\x00\x9f\xbf"),0); p.write_bytes(b[:256]+c[:n])' $@ && \
	$(OBJDUMP) -d --mcpu=gfx1151 --mattr=+wavefrontsize32 $$w/k.gfx11.o > $$w/k.gfx11.dis && \
	$(PYTHON) -I $(TRANSLATE) verify $$w/k.gfx11.dis gfx1151/$*.s $$(stat -c %s $$w/k.gfx11.code)

verify-gfx1151: $(GFX11_BINS)
	@for k in $(KERNELS); do \
		out=$$($(PYTHON) $(AMDGPU) --arch gfx1151 --skip-desc 256 --objdump $(OBJDUMP) $(BUILD)/gfx1151/$$k.bin) || exit 1; \
		printf '%s\n' "$$out" | tail -n 1; \
	done
	@echo "GFX1151_VERIFY_OK: all 11 Hy4.1 kernels verified (0 invalid)"

$(BUILD)/kfd_gfx1201.o: $(ROOT)/arch/gfx1201/runtime/kfd.asm $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)/gfx1201
	$(NASM) -I$(ROOT)/arch/gfx1201/runtime/ -I$(ROOT)/tools/prof/ -Wall -Werror -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/kfd_gfx1151.o: $(ROOT)/arch/gfx1151/runtime/kfd.asm $(ROOT)/arch/gfx1151/runtime/kfd_consts.inc | $(BUILD)/gfx1151
	$(NASM) -I$(ROOT)/arch/gfx1151/runtime/ -Wall -Werror -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/test_hy41_kernels_gfx1201: test_hy41_kernels.c $(BUILD)/kfd_gfx1201.o
	$(CC) $(CFLAGS) -no-pie $< $(BUILD)/kfd_gfx1201.o -lm -o $@

$(BUILD)/test_hy41_kernels_gfx1151: test_hy41_kernels.c $(BUILD)/kfd_gfx1151.o
	$(CC) $(CFLAGS) -no-pie $< $(BUILD)/kfd_gfx1151.o -lm -o $@

clean:
	rm -rf $(BUILD)
