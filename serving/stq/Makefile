# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

ROOT     := ../..
NASM     ?= nasm
CC       ?= gcc
PYTHON   ?= python3
LLVM     ?= /opt/rocm/llvm/bin
MC       := $(LLVM)/llvm-mc
LLD      := $(LLVM)/ld.lld
OBJDUMP  := $(LLVM)/llvm-objdump
AMDGPU   := $(ROOT)/toolchain/verify/amdgpu.py
TRANSLATE := $(ROOT)/arch/gfx1151/translate/plasm_isa.py
MKBLOB   := $(ROOT)/arch/gfx1151/tools/mkblob.py

INC_GPU  := -I. -I$(ROOT)/toolchain/isa
CFLAGS   := -O2 -Wall -Wextra -Werror -std=c11

TRANS_KERNELS := \
	k_stq_pair1_dequant_tile \
	k_stq_spec1_dequant_tile \
	k_stq_pair1_moe_gu \
	k_stq_pair1_moe_dn \
	k_stq_spec1_moe_gu \
	k_stq_spec1_moe_dn \
	k_stq_spec1_gemv \
	k_stq_spec1_n64_fast \
	k_stq_spec1_n80_fast \
	k_stq_spec1_n96_fast \
	k_stq_embed_spec1 \
	k_stq_split_reduce \
	k_stq_build_head_2bit \
	k_stq_build_head_2bit_n80 \
	k_stq_head_screen_2bit \
	k_stq_head_pick_toph \
	k_stq_head_verify_n80 \
	k_stq_head_verify_n96

WMMA_KERNELS := \
	k_stq_spec1_n80_wmma_pf

KERNELS := $(TRANS_KERNELS) $(WMMA_KERNELS)

BUILD       := build
GFX12_BINS  := $(patsubst %,$(BUILD)/gfx1201/%.bin,$(KERNELS))
GFX11_BINS  := $(patsubst %,$(BUILD)/gfx1151/%.bin,$(KERNELS))

.PHONY: all gfx1201 gfx1151 verify-gfx1201 verify-gfx1151 test-oracle clean

all: gfx1201

gfx1201: $(GFX12_BINS) $(BUILD)/test_stq_gpu_gfx1201 $(BUILD)/test_stq_spec1_extra_gfx1201 $(BUILD)/test_stq_n80_embed_gfx1201

gfx1151: $(GFX11_BINS) $(BUILD)/test_stq_gpu_gfx1151 $(BUILD)/test_stq_spec1_extra_gfx1151 $(BUILD)/test_stq_n80_embed_gfx1151

$(BUILD)/gfx1201 $(BUILD)/gfx1151 $(BUILD)/work:
	mkdir -p $@

$(BUILD)/gfx1201/%.bin: %.asm stq_isa.inc stq_tables.inc stq_wmma_isa.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)/gfx1201
	$(NASM) -Wall -Werror $(INC_GPU) -f bin $< -o $@

verify-gfx1201: $(GFX12_BINS)
	@for k in $(KERNELS); do \
		$(PYTHON) $(AMDGPU) --arch gfx1201 --skip-desc 256 --objdump $(OBJDUMP) $(BUILD)/gfx1201/$$k.bin | tail -n 1 || exit 1; \
	done

# Translate non-WMMA gfx1201 blobs -> gfx1151/*.s and assemble/pack -> build/gfx1151/*.bin
$(patsubst %,$(BUILD)/gfx1151/%.bin,$(TRANS_KERNELS)): $(BUILD)/gfx1151/%.bin: $(BUILD)/gfx1201/%.bin | $(BUILD)/gfx1151 $(BUILD)/work
	@w=$(BUILD)/work/$*; mkdir -p gfx1151 $$w && \
	$(PYTHON) -I $(TRANSLATE) split $< $$w/k.code $$w/k.desc.json && \
	printf '.text\n.p2align 8\nplasm_kernel:\n.incbin "%s"\n' "$$w/k.code" > $$w/k.wrap.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj $$w/k.wrap.s -o $$w/k.wrap.o && \
	$(OBJDUMP) -d --mcpu=gfx1201 --mattr=+wavefrontsize32 $$w/k.wrap.o > $$w/k.gfx12.dis && \
	$(PYTHON) -I $(TRANSLATE) rtsrc $$w/k.gfx12.dis $$w/k.desc.json $$w/k.rt.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj $$w/k.rt.s -o $$w/k.rt.o && \
	$(PYTHON) -I $(TRANSLATE) elftext $$w/k.rt.o $$w/k.rt.code && \
	$(PYTHON) -I $(TRANSLATE) cmp $$w/k.code $$w/k.rt.code $$w/k.gfx12.dis && \
	$(PYTHON) -I $(TRANSLATE) translate stq/$* $$w/k.gfx12.dis $$w/k.desc.json gfx1151/$*.s $$w/report.json && \
	! grep -q HAND-REWRITE gfx1151/$*.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj gfx1151/$*.s -o $$w/k.gfx11.o && \
	$(PYTHON) -I $(TRANSLATE) elftext $$w/k.gfx11.o $$w/k.gfx11.code && \
	$(PYTHON) -I $(TRANSLATE) pack $$w/k.gfx11.code $$w/k.desc.json $$w/report.json $@ && \
	$(PYTHON) -c 'import pathlib,sys; p=pathlib.Path(sys.argv[1]); b=p.read_bytes(); c=b[256:]; n=next((i for i in range(len(c),0,-4) if c[i-4:i]!=b"\x00\x00\x9f\xbf"),0); p.write_bytes(b[:256]+c[:n])' $@ && \
	$(OBJDUMP) -d --mcpu=gfx1151 --mattr=+wavefrontsize32 $$w/k.gfx11.o > $$w/k.gfx11.dis && \
	$(PYTHON) -I $(TRANSLATE) verify $$w/k.gfx11.dis gfx1151/$*.s $$(stat -c %s $$w/k.gfx11.code)

# Assemble native gfx1151 WMMA kernels directly with llvm-mc + ld.lld + mkblob.py
$(patsubst %,$(BUILD)/gfx1151/%.bin,$(WMMA_KERNELS)): $(BUILD)/gfx1151/%.bin: gfx1151/%.s | $(BUILD)/gfx1151 $(BUILD)/work
	@w=$(BUILD)/work/$*; mkdir -p $$w && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj $< -o $$w/k.o && \
	$(LLD) -shared $$w/k.o -o $$w/k.so && \
	$(OBJDUMP) -d --mcpu=gfx1151 --mattr=+wavefrontsize32 $$w/k.so > $$w/k.dis && \
	! grep -qiE 'invalid|<unknown>' $$w/k.dis && \
	$(PYTHON) -I $(MKBLOB) $$w/k.so $* $@

verify-gfx1151: $(GFX11_BINS)
	@for k in $(KERNELS); do \
		$(PYTHON) $(AMDGPU) --arch gfx1151 --skip-desc 256 --objdump $(OBJDUMP) $(BUILD)/gfx1151/$$k.bin | tail -n 1 || exit 1; \
	done
	@echo "GFX1151_VERIFY_OK: all STQ kernels translated/assembled, packed, and verified (0 invalid)"

$(BUILD)/kfd_gfx1201.o: $(ROOT)/arch/gfx1201/runtime/kfd.asm $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)/gfx1201
	$(NASM) -I$(ROOT)/arch/gfx1201/runtime/ -I$(ROOT)/tools/prof/ -Wall -Werror -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/kfd_gfx1151.o: $(ROOT)/arch/gfx1151/runtime/kfd.asm $(ROOT)/arch/gfx1151/runtime/kfd_consts.inc | $(BUILD)/gfx1151
	$(NASM) -I$(ROOT)/arch/gfx1151/runtime/ -Wall -Werror -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/test_stq_gpu_gfx1201: test_stq_gpu.c $(BUILD)/kfd_gfx1201.o
	$(CC) $(CFLAGS) -no-pie -DSTQ_ARCH_GFX1201 $< $(BUILD)/kfd_gfx1201.o -lm -o $@

$(BUILD)/test_stq_gpu_gfx1151: test_stq_gpu.c $(BUILD)/kfd_gfx1151.o
	$(CC) $(CFLAGS) -no-pie $< $(BUILD)/kfd_gfx1151.o -lm -o $@

$(BUILD)/test_stq_spec1_extra_gfx1201: test_stq_spec1_extra.c $(BUILD)/kfd_gfx1201.o
	$(CC) $(CFLAGS) -no-pie -DSTQ_ARCH_GFX1201 $< $(BUILD)/kfd_gfx1201.o -lm -o $@

$(BUILD)/test_stq_spec1_extra_gfx1151: test_stq_spec1_extra.c $(BUILD)/kfd_gfx1151.o
	$(CC) $(CFLAGS) -no-pie $< $(BUILD)/kfd_gfx1151.o -lm -o $@

$(BUILD)/test_stq_n80_embed_gfx1201: test_stq_n80_embed.c $(BUILD)/kfd_gfx1201.o
	$(CC) $(CFLAGS) -no-pie -DSTQ_ARCH_GFX1201 $< $(BUILD)/kfd_gfx1201.o -lm -o $@

$(BUILD)/test_stq_n80_embed_gfx1151: test_stq_n80_embed.c $(BUILD)/kfd_gfx1151.o
	$(CC) $(CFLAGS) -no-pie $< $(BUILD)/kfd_gfx1151.o -lm -o $@

test-oracle:
	$(PYTHON) stq_oracle.py

clean:
	rm -rf $(BUILD)
