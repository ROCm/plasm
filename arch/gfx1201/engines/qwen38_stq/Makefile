# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# ============================================================================
# arch/gfx1201/engines/qwen38_stq/Makefile
# Builds zero-libc static ELF64 Qwen3.8-Flash-Next-Sushi-STQ Engine
# (build/plasm-qwen38-stq) for gfx1201 (RDNA4 / R9700).
# ============================================================================

ROOT        := ../../../..
NASM        ?= nasm
LD          ?= ld
PYTHON      ?= python3

ISA_INC     := -I$(ROOT)/toolchain/isa/
RT_INC      := -I$(ROOT)/arch/gfx1201/runtime/
SERV_INC    := -I$(ROOT)/serving/ -I$(ROOT)/serving/stq/
DSV_DIR     := $(ROOT)/arch/gfx1201/engines/deepseek_v41
ENG_INC     := -I. $(RT_INC) $(SERV_INC)

NASMFLAGS   := -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs
KBINFLAGS   := -f bin -Wall -Werror -w-unknown-warning

BUILD       := build
ENGINE_BIN  := $(BUILD)/plasm-qwen38-stq

Q38_K       := k_q38_embed_q8 k_q38_q8_gemv k_q38_hc_ops \
               k_q38_gdn_ops k_q38_attn_ops k_q38_moe_ops k_q38_moe_prep_res
STQ_K       := k_stq_spec1_n64_fast k_stq_spec1_n80_fast k_stq_spec1_n96_fast \
               k_stq_spec1_n80_wmma_pf k_stq_split_reduce \
               k_stq_pair1_moe_gu k_stq_pair1_moe_dn \
               k_stq_spec1_moe_gu k_stq_spec1_moe_dn \
               k_stq_build_head_2bit_n80 k_stq_build_head_2bit \
               k_stq_head_screen_2bit k_stq_head_pick_toph \
               k_stq_head_verify_n80 k_stq_head_verify_n96
PF_K        := k_dsv41_had128_suh_batch k_stq_spec1_n96_wmma_pf \
               k_stq_pair1_wmma_moe_gu k_stq_pair1_wmma_moe_dn

KBINS       := $(addprefix $(BUILD)/,$(addsuffix .bin,$(Q38_K) $(STQ_K) $(PF_K) k_stream_copy))

ENG_OBJS    := $(BUILD)/qwen38_main.o $(BUILD)/qwen38_forward.o \
               $(BUILD)/qwen38_weights_load.o $(BUILD)/qwen38_safetensors.o \
               $(BUILD)/qwen38_ple_io.o $(BUILD)/dsv41_tokenizer.o \
               $(BUILD)/kfd.o $(BUILD)/weight_stream.o \
               $(BUILD)/ws_kfd_copy.o $(BUILD)/ws_bridge.o

.PHONY: all engine kbins verify-kernels verify-static clean

all: engine

engine: $(ENGINE_BIN) verify-static

kbins: $(KBINS)

$(BUILD):
	mkdir -p $(BUILD)

# --- GPU Kernel Blobs (gfx1201 RDNA4 raw AMDHSA) ---
$(BUILD)/k_q38_%.bin: kernels/k_q38_%.asm | $(BUILD)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(ROOT)/serving/stq/ $< -o $@

$(BUILD)/k_stq_spec1_n96_wmma_pf.bin: $(DSV_DIR)/kernels_pf/k_stq_spec1_n96_wmma_pf.asm | $(BUILD)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(DSV_DIR)/kernels_pf/ -I$(ROOT)/serving/stq/ $< -o $@

$(BUILD)/k_stq_pair1_wmma_moe_gu.bin: $(DSV_DIR)/kernels_pf/k_stq_pair1_wmma_moe_gu.asm | $(BUILD)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(DSV_DIR)/kernels_pf/ -I$(ROOT)/serving/stq/ $< -o $@

$(BUILD)/k_stq_pair1_wmma_moe_dn.bin: $(DSV_DIR)/kernels_pf/k_stq_pair1_wmma_moe_dn.asm | $(BUILD)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(DSV_DIR)/kernels_pf/ -I$(ROOT)/serving/stq/ $< -o $@

$(BUILD)/k_dsv41_had128_suh_batch.bin: $(DSV_DIR)/kernels_pf/k_dsv41_had128_suh_batch.asm | $(BUILD)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(DSV_DIR)/kernels_pf/ -I$(ROOT)/serving/stq/ $< -o $@

$(BUILD)/k_stq_%.bin: $(ROOT)/serving/stq/k_stq_%.asm | $(BUILD)
	$(NASM) $(KBINFLAGS) $(ISA_INC) -I$(ROOT)/serving/stq/ $< -o $@

$(BUILD)/k_stream_copy.bin: $(ROOT)/serving/k_stream_copy.asm | $(BUILD)
	$(NASM) $(KBINFLAGS) $(ISA_INC) $< -o $@

# --- Host Zero-Libc x86-64 Objects ---
INC_DEPS := qwen38_consts.inc qwen38_pack.inc qwen38_engine.inc $(ROOT)/serving/weight_stream_consts.inc

$(BUILD)/qwen38_main.o: qwen38_main.asm $(INC_DEPS) | $(BUILD)
	$(NASM) $(NASMFLAGS) $(ENG_INC) $< -o $@

$(BUILD)/qwen38_forward.o: qwen38_forward.asm $(INC_DEPS) $(KBINS) | $(BUILD)
	$(NASM) $(NASMFLAGS) $(ENG_INC) $< -o $@

$(BUILD)/qwen38_weights_load.o: qwen38_weights_load.asm $(INC_DEPS) | $(BUILD)
	$(NASM) $(NASMFLAGS) $(ENG_INC) $< -o $@

$(BUILD)/qwen38_safetensors.o: qwen38_safetensors.asm $(INC_DEPS) | $(BUILD)
	$(NASM) $(NASMFLAGS) $(ENG_INC) $< -o $@

$(BUILD)/qwen38_ple_io.o: qwen38_ple_io.asm $(INC_DEPS) | $(BUILD)
	$(NASM) $(NASMFLAGS) $(ENG_INC) $< -o $@

$(BUILD)/dsv41_tokenizer.o: $(DSV_DIR)/dsv41_tokenizer.asm | $(BUILD)
	$(NASM) $(NASMFLAGS) $(ENG_INC) $< -o $@

$(BUILD)/kfd.o: $(ROOT)/arch/gfx1201/runtime/kfd.asm | $(BUILD)
	$(NASM) $(NASMFLAGS) $(RT_INC) $< -o $@

$(BUILD)/weight_stream.o: $(ROOT)/serving/weight_stream.asm $(ROOT)/serving/weight_stream_consts.inc | $(BUILD)
	$(NASM) $(NASMFLAGS) $(SERV_INC) $< -o $@

$(BUILD)/ws_kfd_copy.o: $(ROOT)/serving/ws_kfd_copy.asm $(ROOT)/serving/weight_stream_consts.inc | $(BUILD)
	$(NASM) $(NASMFLAGS) $(RT_INC) $(SERV_INC) $< -o $@

$(BUILD)/ws_bridge.o: $(ROOT)/serving/ws_bridge.asm $(ROOT)/serving/weight_stream_consts.inc | $(BUILD)
	$(NASM) $(NASMFLAGS) $(RT_INC) $(SERV_INC) $< -o $@

$(ENGINE_BIN): $(ENG_OBJS)
	$(LD) -static -nostdlib -z noexecstack -o $@ $(ENG_OBJS)

verify-static: $(ENGINE_BIN)
	@if readelf -lW $(ENGINE_BIN) | grep -q INTERP; then \
		echo "ERROR: $(ENGINE_BIN) is not static (INTERP present)"; exit 1; \
	fi
	@if readelf -lW $(ENGINE_BIN) | grep GNU_STACK | grep -q RWE; then \
		echo "ERROR: $(ENGINE_BIN) has executable GNU_STACK"; exit 1; \
	fi
	@echo "STATIC_ZERO_LIBC_OK: $(ENGINE_BIN)"

verify-kernels: $(KBINS)
	@for k in $(KBINS); do \
		$(PYTHON) $(ROOT)/toolchain/verify/amdgpu.py --arch gfx1201 --skip-desc 256 "$$k" | tail -n 1 || exit 1; \
	done
	@echo "AMDGPU_VERIFY_OK: all 26 qwen38_stq kernels"

clean:
	rm -rf $(BUILD)
