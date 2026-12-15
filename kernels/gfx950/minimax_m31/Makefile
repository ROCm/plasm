BUILD := build
ARCH := gfx950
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
	k_argmax_f32

KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS))

.PHONY: all verify clean

all: $(BUILD)/minimax_m31_gfx950

$(BUILD):
	mkdir -p $@

$(BUILD)/%.bin: kernels/%.asm ../../../toolchain/cdna4_gfx950.inc | $(BUILD)
	nasm -Wall -Werror -f bin $< -o $@

$(BUILD)/kfd.o: ../kfd.asm ../kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I.. -f elf64 $< -o $@

$(BUILD)/minimax_host_gfx950.o: minimax_host_gfx950.asm minimax_consts.inc ../kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	nasm -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I. -I.. -f elf64 $< -o $@

$(BUILD)/minimax_m31_gfx950: $(BUILD)/minimax_host_gfx950.o $(BUILD)/kfd.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(KERNEL_BINS) $(BUILD)/minimax_m31_gfx950
	@for k in $(KERNELS); do \
		python3 ../../../toolchain/rdna.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $(BUILD)/$$k.bin > /tmp/mm950_v.txt || { cat /tmp/mm950_v.txt; exit 1; }; \
		tail -n 1 /tmp/mm950_v.txt; \
	done
	! readelf -lW $(BUILD)/minimax_m31_gfx950 | grep -q INTERP
	@echo "STATIC_ELF_OK: $(BUILD)/minimax_m31_gfx950"

clean:
	rm -rf $(BUILD)
