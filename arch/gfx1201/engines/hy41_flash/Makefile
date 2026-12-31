# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# ============================================================================
# arch/gfx1201/engines/hy41_flash/Makefile
# Builds zero-libc static ELF64 Hy4.1-Flash STQ Streaming Engine:
#   - gfx1201 (1x/2x R9700): build/plasm-hy41
#   - gfx1151 (Strix Halo):  build/plasm-hy41-gfx1151
# ============================================================================

ROOT        := ../../../..
NASM        ?= nasm
LD          ?= ld
PYTHON      ?= python3
LLVM        ?= /opt/rocm/llvm/bin
MC          := $(LLVM)/llvm-mc
LLD         := $(LLVM)/ld.lld
OBJDUMP     := $(LLVM)/llvm-objdump
AMDGPU      := $(ROOT)/toolchain/verify/amdgpu.py
TRANSLATE   := $(ROOT)/arch/gfx1151/translate/plasm_isa.py
MKBLOB      := $(ROOT)/arch/gfx1151/tools/mkblob.py

STQ_DIR     := $(ROOT)/serving/stq
PF_DIR      := $(ROOT)/arch/gfx1201/engines/deepseek_v41/kernels_pf
DSV41_DIR   := $(ROOT)/arch/gfx1201/engines/deepseek_v41
K_DIR       := kernels

ISA_INC     := -I$(ROOT)/toolchain/isa/
SERV_INC    := -I$(ROOT)/serving/ -I$(STQ_DIR)/
RT12_INC    := -I$(ROOT)/arch/gfx1201/runtime/
RT11_INC    := -I$(ROOT)/arch/gfx1151/runtime/

NASMFLAGS   := -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs
KBINFLAGS   := -f bin -Wall -Werror -w-unknown-warning

BUILD       := build
K12_DIR     := $(BUILD)/kbin_gfx1201
K11_DIR     := $(BUILD)/kbin_gfx1151
O12_DIR     := $(BUILD)/obj_gfx1201
O11_DIR     := $(BUILD)/obj_gfx1151

BIN_GFX12   := $(BUILD)/plasm-hy41
BIN_GFX11   := $(BUILD)/plasm-hy41-gfx1151

HY41_K      := k_hy41_bf16_gemm k_hy41_ihc_pre k_hy41_ihc_post \
               k_hy41_mla_prep k_hy41_mla_absorb k_hy41_mla_attn \
               k_hy41_indexer_pool k_hy41_indexer_score_topk \
               k_hy41_router_top16 k_hy41_engram k_hy41_aux k_hy41_dfly

STQ_TRANS_K := k_stq_embed_spec1 k_stq_spec1_n64_fast \
               k_stq_spec1_n80_fast k_stq_spec1_n96_fast \
               k_stq_split_reduce k_stq_pair1_moe_gu k_stq_pair1_moe_dn

WMMA_K      := k_hy41_bf16_wmma k_hy41_mla_attn_wmma \
               k_stq_spec1_n64_wmma_pf k_stq_spec1_n80_wmma_pf k_stq_spec1_n96_wmma_pf \
               k_stq_pair1_wmma_moe_gu k_stq_pair1_wmma_moe_dn \
               k_dsv41_had128_q8_batch k_stq_dequant_i8 k_dsv41_wmma_i8_gemm

ALL_K       := $(HY41_K) $(STQ_TRANS_K) $(WMMA_K) k_dsv41_had128_suh_batch k_stream_copy

K12_BINS    := $(patsubst %,$(K12_DIR)/%.bin,$(ALL_K))
K11_BINS    := $(patsubst %,$(K11_DIR)/%.bin,$(ALL_K))

INC_DEPS    := hy41_consts.inc hy41_engine.inc $(ROOT)/serving/weight_stream_consts.inc

OBJS_12     := $(O12_DIR)/hy41_main.o $(O12_DIR)/hy41_forward.o \
               $(O12_DIR)/hy41_weights_load.o $(O12_DIR)/hy41_safetensors.o \
               $(O12_DIR)/hy41_engram_io.o $(O12_DIR)/dsv41_tokenizer.o \
               $(O12_DIR)/kfd_mgpu2.o $(O12_DIR)/weight_stream.o \
               $(O12_DIR)/ws_kfd_copy.o $(O12_DIR)/ws_bridge.o

OBJS_11     := $(O11_DIR)/hy41_main.o $(O11_DIR)/hy41_forward.o \
               $(O11_DIR)/hy41_weights_load.o $(O11_DIR)/hy41_safetensors.o \
               $(O11_DIR)/hy41_engram_io.o $(O11_DIR)/dsv41_tokenizer.o \
               $(O11_DIR)/kfd.o $(O11_DIR)/weight_stream.o \
               $(O11_DIR)/ws_bridge.o

.PHONY: all gfx1201 gfx1151 verify-static-12 verify-static-11 verify-kernels-12 verify-kernels-11 clean

all: gfx1201

gfx1201: $(BIN_GFX12) verify-static-12

gfx1151: $(BIN_GFX11) verify-static-11

$(BUILD) $(K12_DIR) $(K11_DIR) $(O12_DIR) $(O11_DIR) $(BUILD)/work:
	mkdir -p $@

# --- gfx1201 GPU Kernel Blobs ---
$(K12_DIR)/k_hy41_%.bin: $(K_DIR)/k_hy41_%.asm $(K_DIR)/hy41_gpu_isa.inc | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ -I$(K_DIR)/ $< -o $@

$(K12_DIR)/k_stq_embed_spec1.bin: $(STQ_DIR)/k_stq_embed_spec1.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_spec1_n64_fast.bin: $(STQ_DIR)/k_stq_spec1_n64_fast.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_spec1_n80_fast.bin: $(STQ_DIR)/k_stq_spec1_n80_fast.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_spec1_n96_fast.bin: $(STQ_DIR)/k_stq_spec1_n96_fast.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_split_reduce.bin: $(STQ_DIR)/k_stq_split_reduce.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_spec1_n80_wmma_pf.bin: $(STQ_DIR)/k_stq_spec1_n80_wmma_pf.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_pair1_moe_gu.bin: $(STQ_DIR)/k_stq_pair1_moe_gu.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_pair1_moe_dn.bin: $(STQ_DIR)/k_stq_pair1_moe_dn.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_spec1_n64_wmma_pf.bin: $(PF_DIR)/k_stq_spec1_n64_wmma_pf.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_spec1_n96_wmma_pf.bin: $(PF_DIR)/k_stq_spec1_n96_wmma_pf.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_pair1_wmma_moe_gu.bin: $(PF_DIR)/k_stq_pair1_wmma_moe_gu.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_pair1_wmma_moe_dn.bin: $(PF_DIR)/k_stq_pair1_wmma_moe_dn.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_dsv41_had128_suh_batch.bin: $(PF_DIR)/k_dsv41_had128_suh_batch.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_dsv41_had128_q8_batch.bin: $(PF_DIR)/k_dsv41_had128_q8_batch.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stq_dequant_i8.bin: $(PF_DIR)/k_stq_dequant_i8.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_dsv41_wmma_i8_gemm.bin: $(PF_DIR)/k_dsv41_wmma_i8_gemm.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(PF_DIR)/ -I$(STQ_DIR)/ $< -o $@

$(K12_DIR)/k_stream_copy.bin: $(ROOT)/serving/k_stream_copy.asm | $(K12_DIR)
	$(NASM) $(KBINFLAGS) $(ISA_INC) $< -o $@

# --- gfx1151 GPU Kernel Blobs (auto-translated non-WMMA + native WMMA .s) ---
define TRANSLATE_RULE
$(K11_DIR)/$(1).bin: $(K12_DIR)/$(1).bin | $(K11_DIR) $(BUILD)/work
	@w=$(BUILD)/work/$(1); mkdir -p $$$$w && \
	$(PYTHON) -I $(TRANSLATE) split $$< $$$$w/k.code $$$$w/k.desc.json && \
	printf '.text\n.p2align 8\nplasm_kernel:\n.incbin "%s"\n' "$$$$w/k.code" > $$$$w/k.wrap.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj $$$$w/k.wrap.s -o $$$$w/k.wrap.o && \
	$(OBJDUMP) -d --mcpu=gfx1201 --mattr=+wavefrontsize32 $$$$w/k.wrap.o > $$$$w/k.gfx12.dis && \
	$(PYTHON) -I $(TRANSLATE) rtsrc $$$$w/k.gfx12.dis $$$$w/k.desc.json $$$$w/k.rt.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1201 -mattr=+wavefrontsize32 -filetype=obj $$$$w/k.rt.s -o $$$$w/k.rt.o && \
	$(PYTHON) -I $(TRANSLATE) elftext $$$$w/k.rt.o $$$$w/k.rt.code && \
	$(PYTHON) -I $(TRANSLATE) cmp $$$$w/k.code $$$$w/k.rt.code $$$$w/k.gfx12.dis && \
	$(PYTHON) -I $(TRANSLATE) translate hy41/$(1) $$$$w/k.gfx12.dis $$$$w/k.desc.json $$$$w/k.gfx11.s $$$$w/report.json && \
	! grep -q HAND-REWRITE $$$$w/k.gfx11.s && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj $$$$w/k.gfx11.s -o $$$$w/k.gfx11.o && \
	$(PYTHON) -I $(TRANSLATE) elftext $$$$w/k.gfx11.o $$$$w/k.gfx11.code && \
	$(PYTHON) -I $(TRANSLATE) pack $$$$w/k.gfx11.code $$$$w/k.desc.json $$$$w/report.json $$@ && \
	$(PYTHON) -c 'import pathlib,sys; p=pathlib.Path(sys.argv[1]); b=p.read_bytes(); c=b[256:]; n=next((i for i in range(len(c),0,-4) if c[i-4:i]!=b"\x00\x00\x9f\xbf"),0); p.write_bytes(b[:256]+c[:n])' $$@
endef

$(foreach k,$(HY41_K) $(STQ_TRANS_K) k_dsv41_had128_suh_batch k_stream_copy,$(eval $(call TRANSLATE_RULE,$(k))))

define NATIVE_WMMA_RULE
$(K11_DIR)/$(1).bin: $(2)/$(1).s | $(K11_DIR) $(BUILD)/work
	@w=$(BUILD)/work/$(1); mkdir -p $$$$w && \
	$(MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1151 -mattr=+wavefrontsize32 -filetype=obj $$< -o $$$$w/k.o && \
	$(LLD) -shared $$$$w/k.o -o $$$$w/k.so && \
	$(OBJDUMP) -d --mcpu=gfx1151 --mattr=+wavefrontsize32 $$$$w/k.so > $$$$w/k.dis && \
	! grep -qiE 'invalid|<unknown>' $$$$w/k.dis && \
	$(PYTHON) -I $(MKBLOB) $$$$w/k.so $(1) $$@
endef

$(eval $(call NATIVE_WMMA_RULE,k_hy41_bf16_wmma,$(K_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_hy41_mla_attn_wmma,$(K_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_stq_spec1_n64_wmma_pf,$(PF_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_stq_spec1_n80_wmma_pf,$(STQ_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_stq_spec1_n96_wmma_pf,$(PF_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_stq_pair1_wmma_moe_gu,$(PF_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_stq_pair1_wmma_moe_dn,$(PF_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_dsv41_had128_q8_batch,$(PF_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_stq_dequant_i8,$(PF_DIR)/gfx1151))
$(eval $(call NATIVE_WMMA_RULE,k_dsv41_wmma_i8_gemm,$(PF_DIR)/gfx1151))

# --- Host Zero-Libc Objects (gfx1201) ---
$(O12_DIR)/hy41_main.o: hy41_main.asm $(INC_DEPS) | $(O12_DIR)
	$(NASM) $(NASMFLAGS) -I. $(RT12_INC) $(SERV_INC) $< -o $@

$(O12_DIR)/hy41_forward.o: hy41_forward.asm $(INC_DEPS) $(K12_BINS) | $(O12_DIR)
	$(NASM) $(NASMFLAGS) -DKBIN_DIR='"$(K12_DIR)"' -I. $(RT12_INC) $(SERV_INC) $< -o $@

$(O12_DIR)/hy41_weights_load.o: hy41_weights_load.asm $(INC_DEPS) | $(O12_DIR)
	$(NASM) $(NASMFLAGS) -I. $(RT12_INC) $(SERV_INC) $< -o $@

$(O12_DIR)/hy41_safetensors.o: hy41_safetensors.asm $(INC_DEPS) | $(O12_DIR)
	$(NASM) $(NASMFLAGS) -I. $(SERV_INC) $< -o $@

$(O12_DIR)/hy41_engram_io.o: hy41_engram_io.asm $(INC_DEPS) | $(O12_DIR)
	$(NASM) $(NASMFLAGS) -I. $(SERV_INC) $< -o $@

$(O12_DIR)/dsv41_tokenizer.o: $(DSV41_DIR)/dsv41_tokenizer.asm | $(O12_DIR)
	$(NASM) $(NASMFLAGS) -I$(DSV41_DIR)/ $< -o $@

$(O12_DIR)/kfd_mgpu2.o: $(ROOT)/arch/gfx1201/runtime/kfd_mgpu2.asm | $(O12_DIR)
	$(NASM) $(NASMFLAGS) $(RT12_INC) $< -o $@

$(O12_DIR)/weight_stream.o: $(ROOT)/serving/weight_stream.asm | $(O12_DIR)
	$(NASM) $(NASMFLAGS) $(SERV_INC) $< -o $@

$(O12_DIR)/ws_kfd_copy.o: $(ROOT)/serving/ws_kfd_copy.asm | $(O12_DIR)
	$(NASM) $(NASMFLAGS) $(RT12_INC) $(SERV_INC) $< -o $@

$(O12_DIR)/ws_bridge.o: $(ROOT)/serving/ws_bridge.asm | $(O12_DIR)
	$(NASM) $(NASMFLAGS) $(RT12_INC) $(SERV_INC) $< -o $@

$(BIN_GFX12): $(OBJS_12)
	$(LD) -static -nostdlib -z noexecstack -o $@ $(OBJS_12)

# --- Host Zero-Libc Objects (gfx1151) ---
$(O11_DIR)/hy41_main.o: hy41_main.asm $(INC_DEPS) | $(O11_DIR)
	$(NASM) $(NASMFLAGS) -DGFX1151 -I. $(RT11_INC) $(SERV_INC) $< -o $@

$(O11_DIR)/hy41_forward.o: hy41_forward.asm $(INC_DEPS) $(K11_BINS) | $(O11_DIR)
	$(NASM) $(NASMFLAGS) -DGFX1151 -DKBIN_DIR='"$(K11_DIR)"' -I. $(RT11_INC) $(SERV_INC) $< -o $@

$(O11_DIR)/hy41_weights_load.o: hy41_weights_load.asm $(INC_DEPS) | $(O11_DIR)
	$(NASM) $(NASMFLAGS) -DGFX1151 -I. $(RT11_INC) $(SERV_INC) $< -o $@

$(O11_DIR)/hy41_safetensors.o: hy41_safetensors.asm $(INC_DEPS) | $(O11_DIR)
	$(NASM) $(NASMFLAGS) -DGFX1151 -I. $(SERV_INC) $< -o $@

$(O11_DIR)/hy41_engram_io.o: hy41_engram_io.asm $(INC_DEPS) | $(O11_DIR)
	$(NASM) $(NASMFLAGS) -DGFX1151 -I. $(SERV_INC) $< -o $@

$(O11_DIR)/dsv41_tokenizer.o: $(DSV41_DIR)/dsv41_tokenizer.asm | $(O11_DIR)
	$(NASM) $(NASMFLAGS) -I$(DSV41_DIR)/ $< -o $@

$(O11_DIR)/kfd.o: $(ROOT)/arch/gfx1151/runtime/kfd.asm | $(O11_DIR)
	$(NASM) $(NASMFLAGS) $(RT11_INC) $< -o $@

$(O11_DIR)/weight_stream.o: $(ROOT)/serving/weight_stream.asm | $(O11_DIR)
	$(NASM) $(NASMFLAGS) $(SERV_INC) $< -o $@

$(O11_DIR)/ws_bridge.o: $(ROOT)/serving/ws_bridge.asm | $(O11_DIR)
	$(NASM) $(NASMFLAGS) -DGFX1151 $(RT11_INC) $(SERV_INC) $< -o $@

$(BIN_GFX11): $(OBJS_11)
	$(LD) -static -nostdlib -z noexecstack -o $@ $(OBJS_11)

# --- Verification Targets ---
verify-static-12: $(BIN_GFX12)
	@! readelf -lW $(BIN_GFX12) | grep -q INTERP
	@! readelf -lW $(BIN_GFX12) | grep GNU_STACK | grep -q RWE
	@echo "STATIC_ZERO_LIBC_OK: $(BIN_GFX12)"

verify-static-11: $(BIN_GFX11)
	@! readelf -lW $(BIN_GFX11) | grep -q INTERP
	@! readelf -lW $(BIN_GFX11) | grep GNU_STACK | grep -q RWE
	@echo "STATIC_ZERO_LIBC_OK: $(BIN_GFX11)"

verify-kernels-12: $(K12_BINS)
	@for k in $(ALL_K); do \
		out=$$($(PYTHON) $(AMDGPU) --arch gfx1201 --skip-desc 256 --objdump $(OBJDUMP) $(K12_DIR)/$$k.bin) || exit 1; \
		printf '%s\n' "$$out" | tail -n 1; \
	done
	@echo "AMDGPU_VERIFY_12_OK: 31 kernels (0 invalid)"

verify-kernels-11: $(K11_BINS)
	@for k in $(ALL_K); do \
		out=$$($(PYTHON) $(AMDGPU) --arch gfx1151 --skip-desc 256 --objdump $(OBJDUMP) $(K11_DIR)/$$k.bin) || exit 1; \
		printf '%s\n' "$$out" | tail -n 1; \
	done
	@echo "AMDGPU_VERIFY_11_OK: 31 kernels (0 invalid)"

clean:
	rm -rf $(BUILD)
