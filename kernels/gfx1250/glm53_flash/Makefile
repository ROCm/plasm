BUILD := build
ARCH ?= gfx1250

GLM_KERNELS := \
	k_glm_rmsnorm_bf16w \
	k_glm_hc_sinkhorn \
	k_glm_hc_collapse \
	k_glm_hc_expand_mix \
	k_glm_gemv_bf16 \
	k_glm_gemv_fp8 \
	k_glm_conv1d_silu \
	k_glm_kda_step \
	k_glm_mla_q_absorb \
	k_glm_mla_attn \
	k_glm_mla_v_expand \
	k_glm_swiglu_clamp \
	k_glm_router_288 \
	k_glm_moe_mxfp4_gu_swiglu \
	k_glm_moe_mxfp4_dn_accum \
	k_glm_lamport_ar_2gpu \
	k_glm_argmax \
	k_glm_fill_u32

ALL_BINS := $(patsubst %,$(BUILD)/%.bin,$(GLM_KERNELS))

.PHONY: all bins verify-isa clean

all: $(ALL_BINS) $(BUILD)/glm53_flash_kfd

bins: $(ALL_BINS)

$(BUILD):
	mkdir -p $@

$(BUILD)/k_glm_%.bin: kernels/k_glm_%.asm ../../../toolchain/gfx1250_strict.inc ../../../toolchain/rdna4_gfx12.inc | $(BUILD)
	nasm -Wall -Werror -I ../../../toolchain -f bin $< -o $@

$(BUILD)/kfd_mgpu.o: ../kfd_mgpu.asm ../kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -f elf64 $< -o $@

$(BUILD)/safetensors_glm53.o: safetensors_glm53.asm glm53_consts.inc ../kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I. -f elf64 $< -o $@

$(BUILD)/glm53_main.o: glm53_main.asm glm53_consts.inc ../kfd_consts.inc $(ALL_BINS) | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I.. -I. -f elf64 $< -o $@

$(BUILD)/glm53_flash_kfd: $(BUILD)/glm53_main.o $(BUILD)/safetensors_glm53.o $(BUILD)/kfd_mgpu.o
	ld -static -nostdlib -o $@ $^
	@! readelf -lW $@ | grep -q INTERP && echo "STATIC_ELF_OK: $@"

verify-isa: $(ALL_BINS)
	@OBJDUMP=$${LLVM_OBJDUMP:-$$(command -v llvm-objdump || echo /opt/rocm/llvm/bin/llvm-objdump)}; \
	PASS=0; TOTAL=0; \
	for b in $(ALL_BINS); do \
		TOTAL=$$((TOTAL+1)); \
		python3 ../../../toolchain/amdgpu.py "$$b" --arch $(ARCH) --skip-desc 256 --objdump "$$OBJDUMP" >/dev/null || exit 1; \
		PASS=$$((PASS+1)); \
	done; \
	echo "ISA_VERIFY_OK: $$PASS/$$TOTAL PASS (0 invalid on $(ARCH))"

clean:
	rm -rf $(BUILD)
