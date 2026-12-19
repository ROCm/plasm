ROOT := ../../../..
BUILD := build
RUNTIME := ../../runtime
ISA := $(ROOT)/toolchain/isa
QWEN := ../qwen4/kernels
NASM_INC := -I$(ISA)/ -I$(RUNTIME)/ -I$(QWEN)/
HOST_FLAGS := $(NASM_INC) -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64
KERNEL_FLAGS := $(NASM_INC) -Ikernels/ -Wall -Werror -f bin
LINK_FLAGS := -static -nostdlib -z noexecstack

PROGRAMS := $(BUILD)/test_allreduce
KERNELS := k_copy_f32 k_quant_q8_1 k_rmsnorm \
	k_l3_rope_kv k_l3_argmax k_l3_projection k_l3_gemv_q8 k_l3_prefill_q8 \
	k_l3_attn_split k_l3_attn_merge k_l3_rmsnorm_q8 \
	k_lamport_ar_res k_ar_two_shot k_ar_res_norm_q8_1 k_ar_batch k_ar_batch_norm_q8_1
KERNEL_BINS := $(KERNELS:%=$(BUILD)/%.bin)
AR_KERNELS := $(filter k_lamport_% k_ar_%,$(KERNELS))
TIMED_BINS := $(AR_KERNELS:%=$(BUILD)/%_timed.bin)
AR_BINS := $(AR_KERNELS:%=$(BUILD)/%.bin) $(TIMED_BINS)

vpath k_%.asm kernels $(QWEN) ../dense

.PHONY: all verify clean
all: $(PROGRAMS) $(KERNEL_BINS)

$(BUILD):
	mkdir -p $@

$(BUILD)/%.bin: %.asm $(ISA)/rdna4_gfx12.inc | $(BUILD)
	nasm $(KERNEL_FLAGS) $< -o $@

$(BUILD)/%_timed.bin: %.asm $(ISA)/rdna4_gfx12.inc | $(BUILD)
	nasm $(KERNEL_FLAGS) -DAR_TIMESTAMPS=1 $< -o $@

$(AR_BINS): kernels/k_lamport_ar_res.asm
$(filter $(BUILD)/k_ar_res_% $(BUILD)/k_ar_batch%,$(AR_BINS)): kernels/k_ar_two_shot.asm
$(filter $(BUILD)/k_ar_batch_norm_%,$(AR_BINS)): kernels/k_ar_batch.asm kernels/k_ar_res_norm_q8_1.asm

$(BUILD)/%.o: %.asm $(RUNTIME)/kfd_consts.inc | $(BUILD)
	nasm $(HOST_FLAGS) $< -o $@

$(BUILD)/test_allreduce.o: $(AR_BINS) $(BUILD)/k_copy_f32.bin $(BUILD)/k_rmsnorm.bin $(BUILD)/k_quant_q8_1.bin

$(BUILD)/kfd.o $(BUILD)/kfd_mgpu.o: $(BUILD)/%.o: $(RUNTIME)/%.asm $(RUNTIME)/kfd_consts.inc | $(BUILD)
	nasm $(HOST_FLAGS) $< -o $@

$(BUILD)/test_allreduce: $(BUILD)/test_allreduce.o $(BUILD)/kfd_mgpu.o $(BUILD)/kfd.o
	ld $(LINK_FLAGS) -o $@ $^

verify: all
	@set -e; for bin in $(KERNEL_BINS) $(TIMED_BINS); do \
		python3 $(ROOT)/toolchain/verify/amdgpu.py --skip-desc 256 $$bin; \
	done
	@set -e; for program in $(PROGRAMS); do \
		headers=$$(readelf -lW $$program); \
		if echo "$$headers" | grep -q INTERP; then exit 1; fi; \
		echo "$$headers" | grep 'GNU_STACK.* RW '; \
	done

clean:
	rm -rf $(BUILD)
