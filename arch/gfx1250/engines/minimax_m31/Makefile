ROOT := ../../../..
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/arch/gfx1250/runtime/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/
BUILD := build
ARCH ?= gfx1250
OBJDUMP ?= /opt/rocm/llvm/bin/llvm-objdump

KERNELS := \
	k_embed_bf16 \
	k_rmsnorm_gemma \
	k_gemv_mxfp8 \
	k_gemv_mxfp4 \
	k_gemv_bf16 \
	k_gemv_f32 \
	k_qk_norm_rope_kv \
	k_gqa_decode \
	k_swigluoai \
	k_router_topk4 \
	k_allreduce_8gpu_res \
	k_argmax_f32

KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS))

.PHONY: all verify clean

all: $(BUILD)/minimax_m31_kfd

$(BUILD):
	mkdir -p $@

$(BUILD)/%.bin: kernels/%.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -I $(ROOT)/toolchain/isa -f bin $< -o $@

$(BUILD)/kfd_mgpu.o: $(ROOT)/arch/gfx1250/runtime/kfd_mgpu.asm $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/safetensors_minimax.o: safetensors_minimax.asm minimax_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I. -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/minimax_main.o: minimax_main.asm minimax_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I. -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/minimax_m31_kfd: $(BUILD)/minimax_main.o $(BUILD)/safetensors_minimax.o $(BUILD)/kfd_mgpu.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(KERNEL_BINS) $(BUILD)/minimax_m31_kfd
	@for k in $(KERNELS); do \
		python3 $(ROOT)/toolchain/verify/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $(BUILD)/$$k.bin | tail -n 1 || exit 1; \
	done
	! readelf -lW $(BUILD)/minimax_m31_kfd | grep -q INTERP
	@echo "STATIC_ELF_OK: $(BUILD)/minimax_m31_kfd"

clean:
	rm -rf $(BUILD)
