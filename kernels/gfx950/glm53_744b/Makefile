BUILD := build
ARCH ?= gfx950
OBJDUMP ?= /opt/rocm/llvm/bin/llvm-objdump

GLM_KERNELS := \
	k_glm_rmsnorm_bf16 \
	k_glm_gemv_fp8 \
	k_glm_gemv_mxfp4 \
	k_glm_gemv_bf16 \
	k_glm_mla_rope_kv \
	k_glm_mla_decode \
	k_glm_router \
	k_glm_res_add \
	k_glm_lmhead_argmax

ALL_BINS := \
	$(patsubst %,$(BUILD)/%.bin,$(GLM_KERNELS)) \
	$(BUILD)/k_swiglu.bin

.PHONY: all verify clean

all: $(ALL_BINS) $(BUILD)/glm53_744b_gfx950

$(BUILD):
	mkdir -p $@

$(BUILD)/k_glm_%.bin: kernels/k_glm_%.asm ../../../toolchain/cdna4_gfx950.inc | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/k_swiglu.bin: ../dense/k_swiglu.asm ../../../toolchain/cdna4_gfx950.inc | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/kfd.o: ../kfd.asm ../kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -f elf64 $< -o $@

$(BUILD)/glm53_main.o: glm53_main.asm ../kfd_consts.inc $(ALL_BINS) | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I. -f elf64 $< -o $@

$(BUILD)/glm53_744b_gfx950: $(BUILD)/glm53_main.o $(BUILD)/kfd.o
	ld -static -nostdlib -z noexecstack -o $@ $^
	@! readelf -lW $@ | grep -q INTERP && echo "STATIC_ELF_OK: $@"

verify: $(ALL_BINS) $(BUILD)/glm53_744b_gfx950
	@for b in $(ALL_BINS); do \
		python3 ../../../toolchain/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 "$$b" > /dev/null || exit 1; \
		echo "ISA_PASS: $$b"; \
	done
	@! readelf -lW $(BUILD)/glm53_744b_gfx950 | grep -q INTERP && echo "STATIC_ELF_OK: $(BUILD)/glm53_744b_gfx950"

clean:
	rm -rf $(BUILD)
