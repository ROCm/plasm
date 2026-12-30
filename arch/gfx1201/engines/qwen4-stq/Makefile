# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# ============================================================================
# arch/gfx1201/engines/qwen4-stq/Makefile
# Pure zero-libc static ELF64 Qwen4-35B-A3B Sushi 2.0 STQ Engine (gfx1201)
# ============================================================================

ROOT := ../../../..
Q4 := $(ROOT)/arch/gfx1201/engines/qwen4
Q4EX := $(ROOT)/arch/gfx1201/engines/qwen4-exl3/q4_extra
Q4CTX := $(ROOT)/arch/gfx1151/engines/qwen4ctx
SERV := $(ROOT)/serving
STQ := $(ROOT)/serving/stq
DSVPF := $(ROOT)/arch/gfx1201/engines/deepseek_v41/kernels_pf
RT := $(ROOT)/arch/gfx1201/runtime
BUILD := build
PF_C ?= 256
NASM ?= nasm
LD ?= ld
LLVM ?= $(if $(wildcard /opt/rocm/llvm/bin/llvm-mc),/opt/rocm/llvm/bin,$(if $(wildcard /usr/lib/llvm-21/bin/llvm-mc),/usr/lib/llvm-21/bin,))
OBJDUMP_FLAG := $(if $(LLVM),--objdump $(LLVM)/llvm-objdump,)

NASM_ISA := -I$(ROOT)/toolchain/isa/ -I$(STQ)/ -I$(DSVPF)/
HOST_FLAGS := -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs \
              -DKBIN_DIR=$(BUILD) -DPF_C=$(PF_C) \
              -I$(RT)/ -I. -I$(SERV)/ -I$(STQ)/ -I$(BUILD)/pf_gemm/src/ -I$(Q4CTX)/pf_gemm/

# 1. Reused Qwen4 base decode kernels
Q4_KERNELS := k_gemv_q8 k_gemv_q8_b4_fast k_gemv_q8_b4_k8192 k_gemv_q8_b4_k256 \
              k_gemv_bf16 k_gemv_bf16_b8_fast k_gemv_f32 \
              k_hc_norm k_hc_pre_mix k_hc_combine k_hc_up_mix_b4 \
              k_ple_conv_add k_ple_conv_add_b8 \
              k_conv4_silu k_conv4_silu_b4 k_delta128_b4_fast \
              k_moe_router k_router_dedup_b8 \
              k_swiglu k_scale_silu k_add_shexp k_init_hc k_quant_q8_1 \
              k_copy_f32 k_mtp_pack_eh k_argmax_s1 k_argmax_s2

# 2. Reused F32 GDN & B=1 MoE dedup kernels from qwen4-exl3
Q4EX_KERNELS := k_delta128_f32 k_gdn_norm_gate_f32 k_moe_dedup_b1

# 3. Reused Sushi 2.0 STQ decode & 2-bit head screen kernels
STQ_KERNELS := k_stq_spec1_gemv k_stq_spec1_n64_fast k_stq_spec1_n96_fast \
               k_stq_split_reduce k_stq_pair1_moe_gu k_stq_pair1_moe_dn \
               k_stq_build_head_2bit k_stq_head_screen_2bit \
               k_stq_head_pick_toph k_stq_head_verify_n96

# 4. Reused STQ FP16 WMMA prefill kernels from deepseek_v41/kernels_pf
DSVPF_KERNELS := k_dsv41_had128_suh_batch k_stq_spec1_n96_wmma_pf k_stq_spec1_n64_wmma_pf \
                 k_stq_pair1_wmma_moe_gu k_stq_pair1_wmma_moe_dn k_dsv41_pf_glue

# 5. Qwen4-STQ local glue kernels
LOCAL_KERNELS := k_q4stq_exp_gather k_q4stq_pf_moe_prep

# 6. QSA long-context kernels (FP16 KV)
QSA_KERNELS := k_qsa_qk_rope k_qsa_iprep k_qsa_score k_qsa_topk \
               k_qsa_attn k_qsa_combine k_qsa_attn_pf

# 7. Qwen4 prefill scan/conv/misc kernels
PF_KERNELS := pf_gdn_scan pf_conv_c pf_misc_ple_gate pf_misc_ple_conv \
              pf_misc_rowdot pf_misc_mtp_pack pf_misc_rowcopy

# 8. Q8_0 / BF16 pf_gemm kernels
PFG_KERNELS := pf_gemm_hc_dn_c$(PF_C) pf_gemm_hc_up_c$(PF_C) pf_gemm_gdn_ba_c$(PF_C) \
               pf_gemm_bf16_router_c$(PF_C) pf_gemm_bf16_ple_c$(PF_C) pf_gemm_bf16_indexer_c$(PF_C)

ALL_NASM_BINS := $(patsubst %,$(BUILD)/%.bin,$(Q4_KERNELS) $(Q4EX_KERNELS) $(STQ_KERNELS) $(DSVPF_KERNELS) $(LOCAL_KERNELS) k_stream_copy)
ALL_LLVM_BINS := $(patsubst %,$(BUILD)/%.bin,$(QSA_KERNELS) $(PF_KERNELS) $(PFG_KERNELS))
ALL_KBINS := $(ALL_NASM_BINS) $(ALL_LLVM_BINS)

HOST_OBJS := $(BUILD)/qwen4_stq_main.o $(BUILD)/qwen4_stq_loader.o \
             $(BUILD)/qwen4_stq_tok_json.o $(BUILD)/tokenizer_qwen4.o \
             $(BUILD)/qwen4_stq_forward.o $(BUILD)/qwen4_stq_prefill.o \
             $(BUILD)/kfd.o $(BUILD)/weight_stream.o \
             $(BUILD)/ws_kfd_copy.o $(BUILD)/ws_bridge.o

BIN := $(BUILD)/plasm-qwen4-stq

.PHONY: all verify verify-host clean

all: $(BIN)

$(BUILD):
	mkdir -p $@

# NASM kernel rules
$(patsubst %,$(BUILD)/%.bin,$(Q4_KERNELS)): $(BUILD)/%.bin: $(Q4)/kernels/%.asm $(Q4)/kernels/q8_1_inline.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_ISA) -I$(Q4)/kernels/ -Wall -Werror -f bin $< -o $@

$(patsubst %,$(BUILD)/%.bin,$(Q4EX_KERNELS)): $(BUILD)/%.bin: $(Q4EX)/%.asm $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_ISA) -I$(Q4EX)/ -Wall -Werror -f bin $< -o $@

$(patsubst %,$(BUILD)/%.bin,$(STQ_KERNELS)): $(BUILD)/%.bin: $(STQ)/%.asm $(STQ)/stq_isa.inc $(STQ)/stq_tables.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_ISA) -Wall -Werror -f bin $< -o $@

$(patsubst %,$(BUILD)/%.bin,$(DSVPF_KERNELS)): $(BUILD)/%.bin: $(DSVPF)/%.asm $(DSVPF)/dsv41_pf_isa.inc $(STQ)/stq_isa.inc $(STQ)/stq_tables.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_ISA) -Wall -Werror -f bin $< -o $@

$(patsubst %,$(BUILD)/%.bin,$(LOCAL_KERNELS)): $(BUILD)/%.bin: kernels/%.asm $(STQ)/stq_isa.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_ISA) -Wall -Werror -f bin $< -o $@

$(BUILD)/k_stream_copy.bin: $(SERV)/k_stream_copy.asm $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	$(NASM) $(NASM_ISA) -Wall -Werror -f bin $< -o $@

# LLVM-assembled QSA / PF / PF_GEMM rules
$(BUILD)/.qsa_stamp: $(wildcard $(Q4CTX)/qsa_*.s $(Q4CTX)/qsa_*.inc) $(Q4CTX)/gfx12_asm.py $(Q4CTX)/build_qsa.sh | $(BUILD)
	@test -n "$(LLVM)" || { echo "LLVM (llvm-mc/ld.lld/llvm-objdump) required" >&2; exit 1; }
	MCPU=gfx1201 QSA_KV_F16=1 LLVM=$(LLVM) OUT=$(CURDIR)/$(BUILD)/qsa bash $(Q4CTX)/build_qsa.sh
	cp $(BUILD)/qsa/k_qsa_*.bin $(BUILD)/
	touch $@

$(BUILD)/.pf_stamp: $(Q4CTX)/gen_pf.py $(Q4CTX)/gfx12_asm.py $(Q4CTX)/build_prefill.sh | $(BUILD)
	@test -n "$(LLVM)" || { echo "LLVM required" >&2; exit 1; }
	MCPU=gfx1201 LLVM=$(LLVM) OUT=$(CURDIR)/$(BUILD)/pf bash $(Q4CTX)/build_prefill.sh
	cp $(BUILD)/pf/pf_*.bin $(BUILD)/
	touch $@

$(BUILD)/.pfg_c$(PF_C)_stamp: $(Q4CTX)/pf_gemm/gen/pfgen.py $(Q4CTX)/gfx12_asm.py $(Q4CTX)/pf_gemm/build_pf.sh | $(BUILD)
	@test -n "$(LLVM)" || { echo "LLVM required" >&2; exit 1; }
	MCPU=gfx1201 LLVM=$(LLVM) OUT=$(CURDIR)/$(BUILD)/pf_gemm bash $(Q4CTX)/pf_gemm/build_pf.sh $(PF_C)
	cp $(BUILD)/pf_gemm/bin/pf_gemm_*.bin $(BUILD)/
	touch $@

$(patsubst %,$(BUILD)/%.bin,$(QSA_KERNELS)): $(BUILD)/.qsa_stamp
$(patsubst %,$(BUILD)/%.bin,$(PF_KERNELS)): $(BUILD)/.pf_stamp
$(patsubst %,$(BUILD)/%.bin,$(PFG_KERNELS)): $(BUILD)/.pfg_c$(PF_C)_stamp

# Host x86-64 zero-libc objects
$(BUILD)/kfd.o: $(RT)/kfd.asm $(RT)/kfd_consts.inc | $(BUILD)
	$(NASM) -f elf64 -Wall -Werror -w-reloc-rel -w-reloc-abs -I$(RT)/ $< -o $@

$(BUILD)/weight_stream.o: $(SERV)/weight_stream.asm $(SERV)/weight_stream_consts.inc | $(BUILD)
	$(NASM) -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I$(SERV)/ $< -o $@

$(BUILD)/ws_kfd_copy.o: $(SERV)/ws_kfd_copy.asm $(SERV)/weight_stream_consts.inc $(RT)/kfd_consts.inc | $(BUILD)
	$(NASM) -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I$(RT)/ -I$(SERV)/ $< -o $@

$(BUILD)/ws_bridge.o: $(SERV)/ws_bridge.asm $(SERV)/ws_bridge.inc $(SERV)/weight_stream_consts.inc $(RT)/kfd_consts.inc | $(BUILD)
	$(NASM) -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I$(RT)/ -I$(SERV)/ $< -o $@

$(BUILD)/qwen4_stq_loader.o: qwen4_stq_loader.asm qwen4_stq_consts.inc $(RT)/kfd_consts.inc $(SERV)/ws_bridge.inc $(SERV)/weight_stream_consts.inc | $(BUILD)
	$(NASM) $(HOST_FLAGS) $< -o $@

$(BUILD)/qwen4_stq_tok_json.o: qwen4_stq_tok_json.asm qwen4_stq_consts.inc | $(BUILD)
	$(NASM) $(HOST_FLAGS) $< -o $@

$(BUILD)/tokenizer_qwen4.o: $(Q4)/tokenizer_qwen4.asm $(Q4)/qwen4_consts.inc $(RT)/kfd_consts.inc | $(BUILD)
	$(NASM) -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs \
	  -DTOK_TEST_MAX_IDS=1048576 -I$(RT)/ -I$(Q4)/ $< -o $@

$(BUILD)/qwen4_stq_forward.o: qwen4_stq_forward.asm qwen4_stq_consts.inc $(STQ)/stq_tables.inc $(RT)/kfd_consts.inc $(ALL_KBINS) | $(BUILD)
	$(NASM) $(HOST_FLAGS) $< -o $@

$(BUILD)/qwen4_stq_prefill.o: qwen4_stq_prefill.asm qwen4_stq_consts.inc $(RT)/kfd_consts.inc $(BUILD)/.pfg_c$(PF_C)_stamp | $(BUILD)
	$(NASM) $(HOST_FLAGS) $< -o $@

$(BUILD)/qwen4_stq_main.o: qwen4_stq_main.asm qwen4_stq_consts.inc $(RT)/kfd_consts.inc $(SERV)/ws_bridge.inc $(SERV)/weight_stream_consts.inc | $(BUILD)
	$(NASM) $(HOST_FLAGS) $< -o $@

$(BIN): $(HOST_OBJS)
	$(LD) -static -nostdlib -z noexecstack -o $@ $^

QSA_ROPE_BINS := $(patsubst qsa_%.s,$(BUILD)/k_qsa_%.bin,$(notdir $(shell grep -l 'qsa_rope_tab\.inc' $(Q4CTX)/qsa_*.s)))
QSA_ROPE_TAB_BYTES := $(shell expr 4 \* `grep -c '^ *\.long' $(Q4CTX)/qsa_rope_tab.inc`)

verify-host: $(HOST_OBJS)
	python3 $(ROOT)/toolchain/verify/x86_call_clobber.py $(HOST_OBJS)

verify: $(ALL_KBINS) $(BIN) verify-host
	@for b in $(ALL_KBINS); do \
		tab=0; case " $(QSA_ROPE_BINS) " in *" $$b "*) tab=$(QSA_ROPE_TAB_BYTES);; esac; \
		out=$$(python3 $(ROOT)/toolchain/verify/amdgpu.py $(OBJDUMP_FLAG) --skip-desc 256 --data-tail $$tab $$b) || exit 1; \
		echo "$$out" | tail -n 1; \
	done
	python3 -I $(ROOT)/toolchain/verify/host_elf.py --static $(BIN)

clean:
	rm -rf $(BUILD)
