BUILD := build
ARCH ?= gfx950
OBJDUMP ?= llvm-objdump

KERNELS := \
	k_rmsnorm_k3 \
	k_situ_mul_k3 \
	k_attn_res_k3 \
	k_gemv_fp8_k3 \
	k_gemv_mxfp4_k3 \
	k_gemv_bf16_k3 \
	k_kda_conv4_silu_k3 \
	k_kda_recurrent_k3 \
	k_mla_decode_k3 \
	k_moe_router_k3 \
	k_dspark_markov_conf_k3

KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS))

.PHONY: all kernels verify clean

all: $(KERNEL_BINS) $(BUILD)/kimi_k3_gfx950

kernels: $(KERNEL_BINS)

$(BUILD):
	mkdir -p $@

$(BUILD)/%.bin: kernels/%.asm ../../../toolchain/cdna4_gfx950.inc Makefile | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/kfd.o: ../kfd.asm ../kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -f elf64 $< -o $@

$(BUILD)/kimi_k3_host.o: kimi_k3_host.asm kimi_k3_consts.inc ../kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I. -f elf64 $< -o $@

$(BUILD)/kimi_k3_gfx950: $(BUILD)/kimi_k3_host.o $(BUILD)/kfd.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(KERNEL_BINS) $(BUILD)/kimi_k3_gfx950
	@for k in $(KERNELS); do \
		python3 ../../../toolchain/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $(BUILD)/$$k.bin | tail -n 1 || exit 1; \
	done
	python3 ../../../toolchain/cdna4_verify.py
	! readelf -lW $(BUILD)/kimi_k3_gfx950 | grep -q INTERP
	readelf -lW $(BUILD)/kimi_k3_gfx950 | grep GNU_STACK

clean:
	rm -rf $(BUILD)
