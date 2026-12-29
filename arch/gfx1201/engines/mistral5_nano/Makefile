# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# ============================================================================
# mistral5_nano/Makefile — Pure-ASM RDNA4 (gfx1201) TP=1 / TP=2 Engine for
#   Mistral 5 Nano (NemoChonk-Nano-95B-A7B-Preview-EXL3-INT8)
# Zero libc, zero ROCm, zero HIP, zero C code. Direct /dev/kfd PM4.
# ============================================================================
ROOT := ../../../..
NASM ?= nasm
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/arch/gfx1201/runtime/ -I$(ROOT)/serving/ -I$(ROOT)/serving/fast_dense/ -I$(ROOT)/serving/stq/ -I. -Ikernels/
BUILD := build
OBJDUMP ?= $(shell if [ -x /opt/rocm/llvm/bin/llvm-objdump ]; then echo /opt/rocm/llvm/bin/llvm-objdump; elif [ -x /usr/lib/llvm-21/bin/llvm-objdump ]; then echo /usr/lib/llvm-21/bin/llvm-objdump; else which llvm-objdump; fi)

KERNELS := \
	k_m5_exl3_k12 \
	k_m5_moe_w1_k6 \
	k_m5_moe_w2_k7 \
	k_m5_i8w32_lmhead \
	k_m5_lmhead_reduce_tp \
	k_m5_bf16_gemv \
	k_m5_wide_rw \
	k_m5_ar_pair \
	k_m5_ar_wide_write \
	k_m5_gdp3_step \
	k_m5_dsa_kv_idx \
	k_m5_dsa_score_topk \
	k_m5_dsa_mqa \
	k_m5_router_top10 \
	k_m5_init_wide \
	k_m5_splitk_reduce \
	k_m5_rmsnorm \
	k_m5_gdp_rollback \
	k_m5_vram_copy \
	k_m5_build_head_screen \
	k_m5_quant_x_q8_1 \
	k_m5_head_screen_2bit \
	k_m5_head_pick_toph \
	k_m5_head_verify_i8w32 \
	k_m5_argmax_embed \
	k_m5_zero_vram \
	k_m5_pf_exl3_k12 \
	k_m5_pf_bf16_gemm \
	k_m5_pf_router_sort \
	k_m5_pf_moe_w1_k6 \
	k_m5_pf_moe_w2_k7 \
	k_m5_pf_gdp3_chunk \
	k_m5_pf_dsa_flash \
	k_m5_pf_embed \
	k_m5_pf_ar_wide_write

FAST6_KERNELS := \
	k_fast6_g1_dequant_rows \
	k_fast6_g1_gemv \
	k_fast6_g1_quant_x \
	k_fast6_g1_pf_wmma \
	k_fast6_g1_build_head_2bit \
	k_fast6_g1_head_verify

STQ_KERNELS := \
	k_stq_head_screen_2bit \
	k_stq_head_pick_toph \
	k_stq_pair1_m5_w1_crelu2 \
	k_stq_pair1_m5_w2 \
	k_stq_pair1_m5_pf_w1_crelu2 \
	k_stq_pair1_m5_pf_w2

KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS) $(FAST6_KERNELS) $(STQ_KERNELS)) $(BUILD)/k_m5_exl3_k12_crelu2.bin $(BUILD)/k_m5_pf_exl3_k12_crelu2.bin $(BUILD)/k_stream_copy.bin

TARGET := $(BUILD)/mistral5_nano_kfd
TARGET_SERVE := $(BUILD)/mistral5_nano_kfd_serve
HOST_OBJS := $(BUILD)/main.o $(BUILD)/main_serve.o $(BUILD)/safetensors_m5.o $(BUILD)/safetensors_m5_stq.o $(BUILD)/kfd_mgpu.o $(BUILD)/kfd.o $(BUILD)/weight_stream.o $(BUILD)/ws_kfd_copy.o

.PHONY: all serve kernels verify verify-host test-sampling clean

all: $(TARGET) $(TARGET_SERVE)

serve: $(TARGET_SERVE)

kernels: $(KERNEL_BINS)

$(BUILD):
	mkdir -p $@

$(BUILD)/k_m5_exl3_k12_crelu2.bin: kernels/k_m5_exl3_k12.asm kernels/exl3_isa.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -DFUSE_CRELU2 -f bin $< -o $@

$(BUILD)/k_m5_pf_exl3_k12_crelu2.bin: kernels/k_m5_pf_exl3_k12.asm kernels/exl3_isa.inc kernels/pf_isa.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -DFUSE_CRELU2 -f bin $< -o $@

$(BUILD)/k_stream_copy.bin: $(ROOT)/serving/k_stream_copy.asm $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -f bin $< -o $@

$(patsubst %,$(BUILD)/%.bin,$(FAST6_KERNELS)): $(BUILD)/%.bin: $(ROOT)/serving/fast_dense/%.asm $(ROOT)/serving/fast_dense/fast_dense_isa.inc $(ROOT)/serving/fast_dense/fast_dense_tables.inc $(ROOT)/serving/stq/stq_isa.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -f bin $< -o $@

$(patsubst %,$(BUILD)/%.bin,$(STQ_KERNELS)): $(BUILD)/%.bin: $(ROOT)/serving/stq/%.asm $(ROOT)/serving/stq/stq_isa.inc $(ROOT)/serving/stq/stq_tables.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -f bin $< -o $@

$(BUILD)/%.bin: kernels/%.asm kernels/exl3_isa.inc kernels/pf_isa.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -f bin $< -o $@

$(BUILD)/weight_stream.o: $(ROOT)/serving/weight_stream.asm $(ROOT)/serving/weight_stream_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/ws_kfd_copy.o: $(ROOT)/serving/ws_kfd_copy.asm $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) -DWS_KFD_MGPU -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/kfd.o: $(ROOT)/arch/gfx1201/runtime/kfd.asm $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/kfd_mgpu.o: $(ROOT)/arch/gfx1201/runtime/kfd_mgpu.asm $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/safetensors_m5.o: safetensors_m5.asm m5_consts.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/safetensors_m5_stq.o: safetensors_m5_stq.asm m5_consts.inc $(ROOT)/serving/weight_stream_consts.inc $(ROOT)/serving/fast_dense/fast_dense_tables.inc $(ROOT)/serving/stq/stq_tables.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/main.o: main.asm m5_consts.inc $(ROOT)/serving/weight_stream_consts.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/main_serve.o: main.asm m5_consts.inc $(ROOT)/serving/weight_stream_consts.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	$(NASM) $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -DSERVE_STDIN -f elf64 $< -o $@

$(TARGET): $(BUILD)/main.o $(BUILD)/safetensors_m5.o $(BUILD)/safetensors_m5_stq.o $(BUILD)/kfd_mgpu.o $(BUILD)/kfd.o $(BUILD)/weight_stream.o $(BUILD)/ws_kfd_copy.o
	ld -static -nostdlib -z noexecstack -o $@ $^

$(TARGET_SERVE): $(BUILD)/main_serve.o $(BUILD)/safetensors_m5.o $(BUILD)/safetensors_m5_stq.o $(BUILD)/kfd_mgpu.o $(BUILD)/kfd.o $(BUILD)/weight_stream.o $(BUILD)/ws_kfd_copy.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify-host: $(HOST_OBJS)
	python3 $(ROOT)/toolchain/verify/x86_call_clobber.py $(HOST_OBJS)

$(BUILD)/test_sampling.o: test_sampling.asm $(BUILD)/main.o
	$(NASM) $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/test_sampling: $(BUILD)/test_sampling.o $(filter-out $(BUILD)/main.o $(BUILD)/main_serve.o,$(HOST_OBJS))
	ld -static -nostdlib -z noexecstack -e test_sampling --wrap=kfd_mgpu_download -o $@ $^

test-sampling: $(BUILD)/test_sampling
	./$<

verify: test-sampling $(KERNEL_BINS) $(TARGET) $(TARGET_SERVE) verify-host
	@for b in $(KERNEL_BINS); do \
		out=$$(python3 $(ROOT)/toolchain/verify/amdgpu.py --objdump "$(OBJDUMP)" --skip-desc 256 $$b) || exit 1; \
		echo "$$out" | tail -n 1; \
	done
	! readelf -lW $(TARGET) | grep -q INTERP
	! readelf -lW $(TARGET_SERVE) | grep -q INTERP
	readelf -lW $(TARGET) | grep GNU_STACK
	readelf -lW $(TARGET_SERVE) | grep GNU_STACK

clean:
	rm -rf $(BUILD)
