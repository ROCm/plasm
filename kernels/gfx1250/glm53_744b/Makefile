BUILD := build
ARCH ?= gfx1250
OBJDUMP ?= /opt/rocm/llvm/bin/llvm-objdump

GLM_KERNELS := \
	k_glm_embed_lookup \
	k_glm_rmsnorm_bf16 \
	k_glm_gemv_fp8 \
	k_glm_gemv_bf16 \
	k_glm_mla_rope_kv \
	k_glm_mla_decode \
	k_glm_moe_gu_swiglu_mxfp4 \
	k_glm_moe_dn_accum_mxfp4 \
	k_glm_swiglu \
	k_glm_res_add \
	k_glm_lmhead_argmax

REUSED_MUSE_KERNELS := \
	k_gemv_mxfp4 \
	k_allreduce_8gpu

REUSED_ERGO_KERNELS := \
	k_ergo_router

ALL_BINS := \
	$(patsubst %,$(BUILD)/%.bin,$(GLM_KERNELS)) \
	$(patsubst %,$(BUILD)/%.bin,$(REUSED_MUSE_KERNELS)) \
	$(patsubst %,$(BUILD)/%.bin,$(REUSED_ERGO_KERNELS))

.PHONY: all verify clean

all: $(ALL_BINS) $(BUILD)/glm53_744b_kfd

$(BUILD):
	mkdir -p $@

$(BUILD)/k_glm_%.bin: kernels/k_glm_%.asm ../../../toolchain/gfx1250_strict.inc ../../../toolchain/rdna4_gfx12.inc | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/k_gemv_mxfp4.bin: ../muse_spark/kernels/k_gemv_mxfp4.asm ../../../toolchain/gfx1250_strict.inc ../../../toolchain/rdna4_gfx12.inc | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/k_allreduce_8gpu.bin: ../muse_spark/kernels/k_allreduce_8gpu.asm ../../../toolchain/gfx1250_strict.inc ../../../toolchain/rdna4_gfx12.inc | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/k_ergo_router.bin: ../ergo/kernels/k_ergo_router.asm ../../../toolchain/gfx1250_strict.inc ../../../toolchain/rdna4_gfx12.inc | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/kfd_mgpu.o: ../kfd_mgpu.asm ../kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -f elf64 $< -o $@

$(BUILD)/safetensors_glm53.o: safetensors_glm53.asm glm53_consts.inc ../kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I. -f elf64 $< -o $@

$(BUILD)/glm53_main.o: glm53_main.asm glm53_consts.inc ../kfd_consts.inc $(ALL_BINS) | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I. -f elf64 $< -o $@

$(BUILD)/glm53_744b_kfd: $(BUILD)/glm53_main.o $(BUILD)/safetensors_glm53.o $(BUILD)/kfd_mgpu.o
	ld -static -nostdlib -z noexecstack -o $@ $^
	@! readelf -lW $@ | grep -q INTERP && echo "STATIC_ELF_OK: $@"

verify: $(ALL_BINS) $(BUILD)/glm53_744b_kfd
	@for b in $(ALL_BINS); do \
		python3 ../../../toolchain/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 "$$b" > /dev/null || exit 1; \
		echo "ISA_PASS: $$b"; \
	done
	@! readelf -lW $(BUILD)/glm53_744b_kfd | grep -q INTERP && echo "STATIC_ELF_OK: $(BUILD)/glm53_744b_kfd"

clean:
	rm -rf $(BUILD)
