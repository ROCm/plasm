BUILD := build
ARCH ?= gfx1250
OBJDUMP ?= /opt/rocm/llvm/bin/llvm-objdump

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
	k_dspark_markov_conf_k3 \
	k_allreduce_8gpu_k3 \
	k_embed_lookup_k3 \
	k_lmhead_argmax_k3

KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS))

.PHONY: all kernels verify clean

all: $(KERNEL_BINS) $(BUILD)/kimi_k3_kfd

kernels: $(KERNEL_BINS)

$(BUILD):
	mkdir -p $@

$(BUILD)/%.bin: kernels/%.asm ../../../toolchain/gfx1250_strict.inc ../../../toolchain/rdna4_gfx12.inc Makefile | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/kfd_mgpu.o: ../kfd_mgpu.asm ../kfd_consts.inc ../../common/plasm_prof.asm ../../common/plasm_prof.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -f elf64 $< -o $@

$(BUILD)/kimi_k3_main.o: kimi_k3_main.asm kimi_k3_consts.inc ../kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I. -f elf64 $< -o $@

$(BUILD)/kimi_k3_kfd: $(BUILD)/kimi_k3_main.o $(BUILD)/kfd_mgpu.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(KERNEL_BINS) $(BUILD)/kimi_k3_kfd
	@for k in $(KERNELS); do \
		python3 ../../../toolchain/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $(BUILD)/$$k.bin | tail -n 1 || exit 1; \
	done
	! readelf -lW $(BUILD)/kimi_k3_kfd | grep -q INTERP
	readelf -lW $(BUILD)/kimi_k3_kfd | grep GNU_STACK

clean:
	rm -rf $(BUILD)
