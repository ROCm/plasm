ROOT := ../../../..
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/arch/gfx1250/runtime/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/
BUILD := build
NASM_INC += -I$(BUILD)/
# Same build switch and executable path in both modes, as in muse_spark.
SPX_TP4 ?= 0
EXTRA_NASM_FLAGS :=
ifeq ($(SPX_TP4),1)
EXTRA_NASM_FLAGS += -DMM_SPX_TP4
else ifneq ($(SPX_TP4),0)
$(error SPX_TP4 must be 0 or 1)
endif
TARGET ?=
ifneq ($(TARGET),)
ARCH := $(TARGET)
endif
ARCH ?= gfx1250
STRICT_NASM_FLAGS :=
ifeq ($(ARCH),gfx1250-strict)
STRICT_NASM_FLAGS := -DGFX1250_STRICT=1
endif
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
	k_gqa_merge \
	k_swigluoai \
	k_router_topk4 \
	k_allreduce_8gpu_res \
	k_argmax_f32 \
	k_mlp_gu_swigluoai_mxfp8 \
	k_moe_gu_swigluoai_mxfp4 \
	k_moe_dn_accum_mxfp4 \
	k_lamport_ar_8gpu_res

KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS))
CHECK_BINS := $(addprefix $(BUILD)/k_math_rate_,4.bin 8.bin 16.bin 32.bin) \
	$(BUILD)/k_read_bw.bin $(addprefix $(BUILD)/k_verify_,6144x6144.bin 6144x3072.bin 1536x6144.bin 6144x768.bin)

.PHONY: all verify clean

all: $(BUILD)/minimax_m31_kfd

$(BUILD):
	mkdir -p $@

# Make does not track changes in NASM flags. Keep the sharding, launch ABI
# and embedded reduction kernel in sync when switching modes without clean.
MODE_DEPS := $(BUILD)/minimax_main.o $(BUILD)/safetensors_minimax.o $(BUILD)/k_allreduce_8gpu_res.bin
MODE_DEPS += $(BUILD)/k_lamport_ar_8gpu_res.bin $(BUILD)/k_moe_gu_swigluoai_mxfp4.bin \
             $(BUILD)/k_moe_dn_accum_mxfp4.bin
$(MODE_DEPS): $(BUILD)/.spx_tp4 minimax_parallel.inc
$(MODE_DEPS): private NASM_INC += $(EXTRA_NASM_FLAGS)

.PHONY: FORCE
$(BUILD)/.spx_tp4: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(SPX_TP4)" ]; then echo "$(SPX_TP4)" > $@; fi

$(BUILD)/k_gemv_mxfp4.bin $(BUILD)/k_gemv_mxfp8.bin \
$(BUILD)/k_moe_gu_swigluoai_mxfp4.bin $(BUILD)/k_moe_dn_accum_mxfp4.bin: kernels/mx_dot.inc

$(BUILD)/%.bin: kernels/%.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -Wall -Werror -I $(ROOT)/toolchain/isa -f bin $< -o $@

$(BUILD)/kfd_mgpu.o: $(ROOT)/arch/gfx1250/runtime/kfd_mgpu.asm $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/safetensors_minimax.o: safetensors_minimax.asm minimax_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I. -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/minimax_main.o: minimax_main.asm minimax_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I. -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/http_epoll.o: $(ROOT)/serving/http_epoll.asm | $(BUILD)
	nasm -Wall -Werror -f elf64 $< -o $@

$(BUILD)/serve_c1.o: serve_c1.c $(ROOT)/serving/plasm_serve.h | $(BUILD)
	$(CC) -I$(ROOT)/serving -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -c $< -o $@

$(BUILD)/minimax_m31_kfd: $(BUILD)/serve_c1.o $(BUILD)/http_epoll.o $(BUILD)/minimax_main.o $(BUILD)/safetensors_minimax.o $(BUILD)/kfd_mgpu.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(KERNEL_BINS) $(CHECK_BINS) $(BUILD)/minimax_m31_kfd
	@for k in $(KERNEL_BINS) $(CHECK_BINS); do \
		python3 $(ROOT)/toolchain/verify/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $$k > $$k.verify || { cat $$k.verify; exit 1; }; \
		tail -n 1 $$k.verify; \
	done
	! readelf -lW $(BUILD)/minimax_m31_kfd | grep -q INTERP
	@echo "STATIC_ELF_OK: $(BUILD)/minimax_m31_kfd"

clean:
	rm -rf $(BUILD)

.PHONY: checks
checks: $(BUILD)/check_gqa $(BUILD)/reference.so $(BUILD)/bench_gemv $(BUILD)/bench_verify $(CHECK_BINS)

$(BUILD)/reference.so: reference.c | $(BUILD)
	$(CC) -O3 -Wall -Wextra -march=native -fopenmp -fPIC -shared $< -lm -o $@

$(BUILD)/bench_gemv: bench_gemv.c reference.c $(BUILD)/kfd_mgpu.o | $(BUILD)
	$(CC) -O3 -Wall -Wextra -march=native -fopenmp -no-pie $^ -lm -o $@

$(BUILD)/k_verify_%.bin: kernels/k_verify_mxfp4.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -Wall -Werror -DN=$(word 1,$(subst x, ,$*)) -DK=$(word 2,$(subst x, ,$*)) -f bin $< -o $@

$(BUILD)/bench_verify: bench_verify.c $(BUILD)/kfd_mgpu.o | $(BUILD)
	$(CC) -O3 -Wall -Wextra -no-pie $^ -lm -o $@

$(BUILD)/check_gqa: check_gqa.c $(BUILD)/kfd_mgpu.o | $(BUILD)
	$(CC) -O3 -Wall -Wextra -no-pie $^ -lm -o $@

$(BUILD)/k_math_rate_%.bin: kernels/k_math_rate.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -DWIDTH=$* -f bin $< -o $@
