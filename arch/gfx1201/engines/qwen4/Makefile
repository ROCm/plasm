ROOT := ../../../..
Q4CTX := $(ROOT)/arch/gfx1151/engines/qwen4ctx
BUILD := build
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/arch/gfx1201/runtime/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/ -I$(BUILD)/pf_gemm/src/ -I$(Q4CTX)/pf_gemm/
MTP_K ?= 3
Q4_MAX_SLOTS ?= 8
PF ?= 1
PF_C ?= 512
MAX_SEQ ?= 32768
LLVM ?= $(if $(wildcard /opt/rocm/llvm/bin/llvm-mc),/opt/rocm/llvm/bin,$(if $(wildcard /usr/lib/llvm-21/bin/llvm-mc),/usr/lib/llvm-21/bin,))
OBJDUMP_FLAG := $(if $(LLVM),--objdump $(LLVM)/llvm-objdump,)

KERNELS := k_gemv_q8 k_gemv_f32 k_gemv_bf16 k_gemv_q5k k_moe_q4k k_moe_q5k k_moe_q6k k_moe_iq4xs \
           k_hc_norm k_hc_pre_mix k_hc_combine k_ple_gate k_ple_conv_add \
           k_conv4_silu k_delta128 k_qk_norm_rope k_gqa_gate \
           k_moe_router k_swiglu k_scale_silu k_add_shexp \
           k_argmax_s1 k_argmax_s2 k_zero_f32 k_init_hc k_quant_q8_1 \
           k_mtp_pack_eh k_copy_f32 k_gemv_q8_b4 k_delta128_b4 k_conv4_silu_b4 k_gemv_q4_0 k_hc_comb_norm \
           k_moe_gu_q4k k_moe_gu_q5k k_moe_gu_iq4xs k_gemv_q4_0_b4 k_moe_dedup_b4 \
           k_moe_dn_q5k k_moe_dn_q6k k_hc_up_mix_b4 k_router_select_dedup_b4 \
           k_gemv_q4_0_b6 k_gemv_q8_b6 k_conv4_silu_b6 k_delta128_b6 k_moe_dedup_b6 \
           k_moe_gu_q4k_b128 k_moe_gu_q5k_b128 k_moe_gu_iq4xs_b128 \
           k_moe_dn_q5k_b128 k_moe_dn_q6k_b128 \
           k_gemv_q4_0_b4_fast k_gemv_q8_b4_fast \
           k_delta128_b4_fast k_gdn_norm_gate_q8 \
           k_lmhead_q4_0_b4_r128 k_lmhead_q4_0_b1_r128 k_argmax_partials \
           k_gqa_gate_fast k_gemv_q8_b4_k256 k_gemv_q8_b4_k8192 k_delta128_cb \
           k_gemv_q4_0_b8_fast k_gemv_q4_0_b8 k_gemv_q4_0_b8_k512 \
           k_gemv_q8_b8_fast k_gemv_q8_b8_k256 k_gemv_q8_b8_k8192 \
           k_hc_up_mix_b8 k_gemv_bf16_b8 k_gemv_bf16_b8_fast k_gemv_f32_b8 \
           k_shexp_gu_q4_0_b8 k_router_dedup_b8 \
           k_moe_gu_q4k_b8_sr k_moe_gu_q5k_b8_sr k_moe_gu_iq4xs_b8_sr \
           k_moe_dn_q5k_b8_pipe k_moe_dn_q6k_b8_pipe k_lmhead_q4_0_b8_r128 \
           k_head_screen_2bit_b8 k_head_pick_toph k_head_pick_top4x64 k_head_verify_q4_0_b8 \
           k_conv4_silu_b8 k_ple_conv_add_b8 k_delta128_b8_fast \
           k_df_quant_q8_1 k_df_swiglu k_df_rmsnorm k_df_dyn_conv \
           k_df_qk_norm_rope k_df_causal_gqa k_df_gemv_q8_b8 k_df_gemv_q4_0_b8 \
           k_df_topk16_s1 k_df_topk16_s2 k_head_verify_topk16_q4_0_b7
KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS))

ifeq ($(PF),1)
QSA_KERNELS := k_qsa_qk_rope k_qsa_iprep k_qsa_score k_qsa_topk k_qsa_attn k_qsa_combine k_qsa_attn_pf k_qsa_pack_w2bit k_qsa_samp_topk
PF_KERNELS := pf_gdn_scan pf_conv_c pf_misc_ple_gate pf_misc_ple_conv \
              pf_misc_attn_dense pf_misc_rowdot pf_misc_mtp_pack pf_misc_rowcopy
PF_GEMM_BASE := gdn_in gdn_ba qsa_in out hc_dn hc_up shexp_gu shexp_dn bf16_router bf16_ple bf16_indexer \
                moe_group moe_gu_q4k moe_gu_q5k moe_gu_iq4xs moe_dn_q5k moe_dn_q6k \
                mtp_eh mtp_hc_dn mtp_hc_up mtp_qsa_in
PF_GEMM_BINS := $(patsubst %,$(BUILD)/pf_gemm_%_c$(PF_C).bin,$(PF_GEMM_BASE)) $(BUILD)/pf_gemm_moe_combine.bin
EXTRA_BINS := $(patsubst %,$(BUILD)/%.bin,$(QSA_KERNELS) $(PF_KERNELS)) $(PF_GEMM_BINS)
COMMON_DEFS := -DQSA_CTX -DQ4_MAX_SEQ=$(MAX_SEQ)
PF_DEFS := -DPF_CHUNK -DPF_C=$(PF_C) -DPF_QSA
PF_OBJS := $(BUILD)/prefill_qwen4.o
else
EXTRA_BINS :=
COMMON_DEFS :=
PF_DEFS :=
PF_OBJS :=
endif

.PHONY: all cb serve verify run clean

all: $(BUILD)/qwen4_kfd

cb: $(BUILD)/qwen4_kfd_cb

serve: $(BUILD)/qwen4_kfd_serve

$(BUILD):
	mkdir -p $@

$(BUILD)/%.bin: kernels/%.asm kernels/q8_1_inline.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -I kernels -f bin $< -o $@

ifeq ($(PF),1)
$(BUILD)/.qsa_stamp: $(wildcard $(Q4CTX)/qsa_*.s $(Q4CTX)/qsa_*.inc) $(Q4CTX)/gfx12_asm.py $(Q4CTX)/build_qsa.sh | $(BUILD)
	@test -n "$(LLVM)" || { echo "PF=1 requires LLVM (llvm-mc/ld.lld/llvm-objdump); pass LLVM=<dir> or PF=0" >&2; exit 1; }
	MCPU=gfx1201 LLVM=$(LLVM) OUT=$(CURDIR)/$(BUILD)/qsa bash $(Q4CTX)/build_qsa.sh
	cp $(BUILD)/qsa/k_qsa_*.bin $(BUILD)/
	touch $@

$(BUILD)/.pf_stamp: $(Q4CTX)/gen_pf.py $(Q4CTX)/gfx12_asm.py $(Q4CTX)/build_prefill.sh | $(BUILD)
	@test -n "$(LLVM)" || { echo "PF=1 requires LLVM (llvm-mc/ld.lld/llvm-objdump); pass LLVM=<dir> or PF=0" >&2; exit 1; }
	MCPU=gfx1201 LLVM=$(LLVM) OUT=$(CURDIR)/$(BUILD)/pf bash $(Q4CTX)/build_prefill.sh
	cp $(BUILD)/pf/pf_*.bin $(BUILD)/
	touch $@

$(BUILD)/.pf_gemm_c$(PF_C)_stamp: $(Q4CTX)/pf_gemm/gen/pfgen.py $(Q4CTX)/gfx12_asm.py $(Q4CTX)/pf_gemm/build_pf.sh | $(BUILD)
	@test -n "$(LLVM)" || { echo "PF=1 requires LLVM (llvm-mc/ld.lld/llvm-objdump); pass LLVM=<dir> or PF=0" >&2; exit 1; }
	MCPU=gfx1201 LLVM=$(LLVM) OUT=$(CURDIR)/$(BUILD)/pf_gemm bash $(Q4CTX)/pf_gemm/build_pf.sh $(PF_C)
	cp $(BUILD)/pf_gemm/bin/pf_gemm_*.bin $(BUILD)/
	touch $@

$(patsubst %,$(BUILD)/%.bin,$(QSA_KERNELS)): $(BUILD)/.qsa_stamp
$(patsubst %,$(BUILD)/%.bin,$(PF_KERNELS)): $(BUILD)/.pf_stamp
$(PF_GEMM_BINS): $(BUILD)/.pf_gemm_c$(PF_C)_stamp

$(BUILD)/prefill_qwen4.o: prefill_qwen4.asm prefill_qwen4.inc qwen4_consts.inc qwen4_ctx.inc $(EXTRA_BINS) | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs $(COMMON_DEFS) -DKBIN_DIR=$(BUILD) -DMTP_K=$(MTP_K) $(PF_DEFS) -I$(ROOT)/arch/gfx1201/runtime -I. -f elf64 $< -o $@

$(BUILD)/prefill_qwen4_cb.o: prefill_qwen4.asm prefill_qwen4.inc qwen4_consts.inc qwen4_ctx.inc $(EXTRA_BINS) | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs $(COMMON_DEFS) -DKBIN_DIR=$(BUILD) -DMTP_K=$(MTP_K) $(PF_DEFS) -DSERVE_CB -DQ4_MAX_SLOTS=$(Q4_MAX_SLOTS) -I$(ROOT)/arch/gfx1201/runtime -I. -f elf64 $< -o $@
endif

$(BUILD)/kfd.o: $(ROOT)/arch/gfx1201/runtime/kfd.asm $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -I$(ROOT)/arch/gfx1201/runtime -f elf64 $< -o $@

$(BUILD)/gguf_qwen4.o: gguf_qwen4.asm qwen4_consts.inc qwen4_ctx.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs $(COMMON_DEFS) -I$(ROOT)/arch/gfx1201/runtime -I. -f elf64 $< -o $@

$(BUILD)/tokenizer_qwen4.o: tokenizer_qwen4.asm qwen4_consts.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs $(COMMON_DEFS) -I$(ROOT)/arch/gfx1201/runtime -I. -f elf64 $< -o $@

$(BUILD)/main.o: main.asm dflash2_qwen4.asm sampling_qwen4.asm qwen4_consts.inc qwen4_ctx.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc $(ROOT)/arch/gfx1201/runtime/model_paths.inc $(KERNEL_BINS) $(EXTRA_BINS) | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs $(COMMON_DEFS) -DKBIN_DIR=$(BUILD) -DMTP_K=$(MTP_K) $(PF_DEFS) -I$(ROOT)/arch/gfx1201/runtime -I. -f elf64 $< -o $@

$(BUILD)/qwen4_kfd: $(BUILD)/main.o $(BUILD)/gguf_qwen4.o $(BUILD)/tokenizer_qwen4.o $(BUILD)/kfd.o $(PF_OBJS)
	ld -static -nostdlib -z noexecstack -o $@ $^

$(BUILD)/main_cb.o: main.asm dflash2_qwen4.asm sampling_qwen4.asm qwen4_consts.inc qwen4_ctx.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc $(ROOT)/arch/gfx1201/runtime/model_paths.inc $(KERNEL_BINS) $(EXTRA_BINS) | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs $(COMMON_DEFS) -DKBIN_DIR=$(BUILD) -DMTP_K=$(MTP_K) $(PF_DEFS) -DSERVE_CB -DQ4_MAX_SLOTS=$(Q4_MAX_SLOTS) -I$(ROOT)/arch/gfx1201/runtime -I. -f elf64 $< -o $@

$(BUILD)/qwen4_kfd_cb: $(BUILD)/main_cb.o $(BUILD)/gguf_qwen4.o $(BUILD)/tokenizer_qwen4.o $(BUILD)/kfd.o $(patsubst $(BUILD)/prefill_qwen4.o,$(BUILD)/prefill_qwen4_cb.o,$(PF_OBJS))
	ld -static -nostdlib -z noexecstack -o $@ $^

$(BUILD)/main_serve.o: main.asm dflash2_qwen4.asm sampling_qwen4.asm qwen4_consts.inc qwen4_ctx.inc $(ROOT)/arch/gfx1201/runtime/kfd_consts.inc $(ROOT)/arch/gfx1201/runtime/model_paths.inc $(KERNEL_BINS) $(EXTRA_BINS) | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs $(COMMON_DEFS) -DKBIN_DIR=$(BUILD) -DMTP_K=$(MTP_K) $(PF_DEFS) -DSERVE_STDIN -I$(ROOT)/arch/gfx1201/runtime -I. -f elf64 $< -o $@

$(BUILD)/qwen4_kfd_serve: $(BUILD)/main_serve.o $(BUILD)/gguf_qwen4.o $(BUILD)/tokenizer_qwen4.o $(BUILD)/kfd.o $(PF_OBJS)
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(KERNEL_BINS) $(EXTRA_BINS) $(BUILD)/qwen4_kfd $(BUILD)/qwen4_kfd_cb
	@for k in $(KERNELS); do \
		python3 $(ROOT)/toolchain/verify/amdgpu.py $(OBJDUMP_FLAG) --skip-desc 256 $(BUILD)/$$k.bin | tail -n 1 || exit 1; \
	done
ifeq ($(PF),1)
	@for b in $(EXTRA_BINS); do \
		python3 $(ROOT)/toolchain/verify/amdgpu.py $(OBJDUMP_FLAG) --skip-desc 256 $$b | tail -n 1 || exit 1; \
	done
endif
	! readelf -lW $(BUILD)/qwen4_kfd | grep -q INTERP
	readelf -lW $(BUILD)/qwen4_kfd | grep GNU_STACK
	! readelf -lW $(BUILD)/qwen4_kfd_cb | grep -q INTERP
	readelf -lW $(BUILD)/qwen4_kfd_cb | grep GNU_STACK

run: $(BUILD)/qwen4_kfd
	./$(BUILD)/qwen4_kfd

clean:
	rm -rf $(BUILD)
