.DEFAULT_GOAL := all
ROOT := ../../../..
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/arch/gfx1250/runtime/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/
BUILD := build
NASM_INC += -I$(BUILD)/
# Same build switch and executable path in both modes, as in muse_spark.
SPX_TP4 ?= 0
BF16_ACT ?= $(SPX_TP4)
# Use the chunk stream by default on BF16 SPX builds with its prerequisites.
SPX_BF16 := $(if $(filter 11,$(SPX_TP4)$(BF16_ACT)),1,0)
GROUPED_MOE ?= $(SPX_BF16)
CHUNK_GQA ?= $(SPX_BF16)
CHUNK_PREFILL ?= $(if $(filter 111,$(SPX_BF16)$(CHUNK_GQA)$(GROUPED_MOE)),1,0)
CHUNK_ROWS ?= 64
ifeq ($(filter 64 256 1024,$(CHUNK_ROWS)),)
$(error CHUNK_ROWS must be 64, 256 or 1024)
endif
DSPARK ?= 0
EXTRA_NASM_FLAGS :=
ifeq ($(CHUNK_PREFILL),1)
ifneq ($(SPX_TP4)$(BF16_ACT)$(CHUNK_GQA)$(GROUPED_MOE),1111)
$(error CHUNK_PREFILL=1 requires SPX_TP4=1 BF16_ACT=1 CHUNK_GQA=1 GROUPED_MOE=1)
endif
EXTRA_NASM_FLAGS += -DMM_CHUNK_PREFILL -DMM_CHUNK_ROWS=$(CHUNK_ROWS)
CHUNK_HOST := $(BUILD)/chunk_stream.o
else ifneq ($(CHUNK_PREFILL),0)
$(error CHUNK_PREFILL must be 0 or 1)
endif
ifeq ($(DSPARK),1)
ifneq ($(SPX_TP4)$(BF16_ACT),11)
$(error DSPARK=1 requires SPX_TP4=1 and BF16_ACT=1)
endif
EXTRA_NASM_FLAGS += -DMM_DSPARK
else ifneq ($(DSPARK),0)
$(error DSPARK must be 0 or 1)
endif
ifeq ($(CHUNK_GQA),1)
ifneq ($(SPX_TP4)$(BF16_ACT),11)
$(error CHUNK_GQA=1 requires SPX_TP4=1 and BF16_ACT=1)
endif
EXTRA_NASM_FLAGS += -DMM_CHUNK_GQA
else ifneq ($(CHUNK_GQA),0)
$(error CHUNK_GQA must be 0 or 1)
endif
ifeq ($(GROUPED_MOE),1)
ifneq ($(SPX_TP4)$(BF16_ACT),11)
$(error GROUPED_MOE=1 requires SPX_TP4=1 and BF16_ACT=1)
endif
EXTRA_NASM_FLAGS += -DMM_GROUPED_MOE
else ifneq ($(GROUPED_MOE),0)
$(error GROUPED_MOE must be 0 or 1)
endif
ifeq ($(BF16_ACT),1)
EXTRA_NASM_FLAGS += -DMM_BF16_ACT
else ifneq ($(BF16_ACT),0)
$(error BF16_ACT must be 0 or 1)
endif
ifeq ($(SPX_TP4),1)
EXTRA_NASM_FLAGS += -DMM_SPX_TP4
else ifneq ($(SPX_TP4),0)
$(error SPX_TP4 must be 0 or 1)
endif
TP_EXPERTS ?= 0
ifeq ($(TP_EXPERTS),1)
ifneq ($(GROUPED_MOE),1)
$(error TP_EXPERTS=1 needs GROUPED_MOE=1)
endif
TP_EXPERT_FLAGS := -DMM_TP_EXPERTS
EXTRA_NASM_FLAGS += $(TP_EXPERT_FLAGS)
else ifneq ($(TP_EXPERTS),0)
$(error TP_EXPERTS must be 0 or 1)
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

ifeq ($(SPX_TP4),1)
KERNELS += k_index_score k_index_topk
endif
ifeq ($(DSPARK),1)
KERNELS += k_aux_capture_bf16
endif
KERNEL_BINS := $(patsubst %,$(BUILD)/%.bin,$(KERNELS))
ifeq ($(DSPARK),1)
DSPARK_SPLIT_BINS := $(addprefix $(BUILD)/k_gemm_mxfp8_dspark_,linear.bin gate.bin batch.bin)
DSPARK_DRAFT_BINS := $(addprefix $(BUILD)/,k_dspark_fc_bf16.bin k_dspark_rope_ring.bin k_dspark_attn_4096.bin k_dspark_attn_merge.bin k_dspark_markov_conf.bin k_rmsnorm_gemma_tile64.bin) $(DSPARK_SPLIT_BINS)
KERNEL_BINS += $(DSPARK_DRAFT_BINS)
PREFILL_KERNELS := $(filter-out k_gemv_mxfp4 k_swigluoai k_allreduce_8gpu_res,$(KERNELS))
else
PREFILL_KERNELS := $(filter-out k_gemv_mxfp4 k_gemv_bf16 k_swigluoai k_allreduce_8gpu_res k_argmax_f32,$(KERNELS))
endif
ifeq ($(SPX_BF16),1)
INDEX_FAST_BINS := $(addprefix $(BUILD)/,k_index_score.bin k_index_score_prefill.bin k_index_topk.bin k_index_topk_prefill.bin)
PREFILL_BINS := $(patsubst %,$(BUILD)/%_prefill.bin,$(filter-out k_index_score k_index_topk k_gemv_bf16 k_argmax_f32,$(PREFILL_KERNELS)))
KERNEL_BINS += $(PREFILL_BINS) $(BUILD)/k_index_score_prefill.bin $(BUILD)/k_index_topk_prefill.bin
ifeq ($(DSPARK),1)
KERNEL_BINS += $(BUILD)/k_gemv_bf16_prefill.bin
endif
else
PREFILL_BINS := $(patsubst %,$(BUILD)/%_prefill.bin,$(PREFILL_KERNELS))
ifeq ($(SPX_TP4),1)
KERNEL_BINS += $(PREFILL_BINS)
endif
endif
ifeq ($(SPX_TP4),1)
ifeq ($(CHUNK_GQA),1)
GQA_BINS := $(BUILD)/k_gqa_chunk.bin $(BUILD)/k_gqa_heads.bin $(BUILD)/k_gqa_merge_chunk.bin
$(GQA_BINS): kernels/chunk_attention.inc
KERNEL_BINS += $(GQA_BINS)
endif
ifeq ($(GROUPED_MOE),1)
$(BUILD)/check_moe_basis: check_moe_basis.c $(BUILD)/kfd_mgpu.o $(BUILD)/k_moe_w4a16_dn.bin
	$(CC) -O2 -Wall -Wextra -Werror -DDOWN_BINARY='"$(BUILD)/k_moe_w4a16_dn.bin"' -no-pie -Wl,-z,noexecstack -o $@ $< $(BUILD)/kfd_mgpu.o
KERNEL_BINS += $(addprefix $(BUILD)/,k_moe_group8.bin k_moe_group1.bin k_moe_fold.bin k_moe_w4a16.bin k_moe_w4a16_dn.bin)
$(BUILD)/k_moe_group1.bin: kernels/k_moe_group8.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DSINGLE_ROW -Wall -Werror -f bin $< -o $@
$(BUILD)/k_moe_w4a16_dn.bin: kernels/k_moe_w4a16.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DDOWN -Wall -Werror -f bin $< -o $@
endif
endif
CHUNK_MOE_BINS := $(addprefix $(BUILD)/large/,k_moe_group_chunk.bin k_moe_fold.bin k_moe_w4a16.bin k_moe_w4a16_dn.bin)
ifeq ($(CHUNK_PREFILL),1)
CHUNK_KERNELS := k_embed_bf16 k_rmsnorm_gemma k_gemv_f32 k_qk_norm_rope_kv k_router_topk4 k_lamport_ar_8gpu_res
ifeq ($(DSPARK),1)
CHUNK_KERNELS += k_aux_capture_bf16
endif
CHUNK_BINS := $(addsuffix _batch.bin,$(addprefix $(BUILD)/,$(CHUNK_KERNELS)))
SPLIT_BINS := $(addprefix $(BUILD)/k_gemm_mxfp8_,linear.bin gate.bin linear_prefill.bin gate_prefill.bin linear_batch.bin gate_batch.bin)
$(SPLIT_BINS): kernels/k_gemm_mxfp8_split.asm kernels/mx_dot.inc $(BUILD)/.chunk_rows $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) $(if $(findstring gate,$@),-DSWIGLU) $(if $(findstring _prefill,$@),-DMM_PREFILL) $(if $(findstring _batch,$@),-DMM_BATCH) -Wall -Werror -f bin $< -o $@
CHUNK_WMMA := $(SPLIT_BINS) $(addprefix $(BUILD)/,k_index_score_wmma.bin k_index_topk_chunk.bin)
$(CHUNK_WMMA): kernels/chunk_attention.inc
KERNEL_BINS := $(sort $(KERNEL_BINS) $(CHUNK_BINS) $(CHUNK_WMMA))
endif
$(CHUNK_BINS): $(BUILD)/%_batch.bin: kernels/%.asm kernels/mx_dot.inc $(BUILD)/.chunk_rows | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_PREFILL -DMM_BATCH -Wall -Werror -f bin $< -o $@
$(BUILD)/%_tile64.bin: kernels/%.asm kernels/mx_dot.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_PREFILL -DMM_TILE64 -Wall -Werror -f bin $< -o $@
CHECK_BINS := $(addprefix $(BUILD)/k_math_rate_,4.bin 8.bin 16.bin 32.bin) \
	$(BUILD)/k_read_bw.bin $(addprefix $(BUILD)/k_verify_,6144x6144.bin 6144x3072.bin 1536x6144.bin 6144x768.bin)

.PHONY: all verify clean

all: $(BUILD)/minimax_m31_kfd

$(BUILD):
	mkdir -p $@

# Make does not track changes in NASM flags. Keep the sharding, launch ABI
# and embedded reduction kernel in sync when switching modes without clean.
MODE_DEPS := $(BUILD)/minimax_main.o $(BUILD)/safetensors_minimax.o $(KERNEL_BINS)
$(KERNEL_BINS) $(CHECK_BINS): $(BUILD)/.strict_isa
$(BUILD)/.strict_isa: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(ARCH)" ]; then echo "$(ARCH)" > $@; fi

$(MODE_DEPS): $(BUILD)/.spx_tp4 $(BUILD)/.bf16_act $(BUILD)/.dspark minimax_parallel.inc
$(MODE_DEPS): private NASM_INC += $(EXTRA_NASM_FLAGS)
$(BUILD)/safetensors_minimax.o: $(BUILD)/.chunk_prefill $(BUILD)/.grouped_moe moe_pack.inc moe_layout.inc
$(BUILD)/minimax_main.o $(BUILD)/attention_main.o: moe_layout.inc
$(BUILD)/k_moe_w4a16.bin $(BUILD)/k_moe_w4a16_dn.bin: moe_layout.inc
$(BUILD)/large/k_moe_w4a16.bin $(BUILD)/large/k_moe_w4a16_dn.bin: moe_layout.inc

$(BUILD)/.tp_experts: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(TP_EXPERTS)" ]; then echo "$(TP_EXPERTS)" > $@; fi
$(MODE_DEPS) $(CHUNK_MOE_BINS) $(BUILD)/chunk_stream.o $(BUILD)/attention_main.o $(BUILD)/serve_t4.o $(BUILD)/t4_engine.o: $(BUILD)/.tp_experts
.PHONY: FORCE
$(BUILD)/.spx_tp4: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(SPX_TP4)" ]; then echo "$(SPX_TP4)" > $@; fi

REPLAY_OBJS := $(addprefix $(BUILD)/,minimax_main.o check_replay.o replay_fixture.o attention_transport.o check_attention.o check_attention_cpu.o)
$(BUILD)/.chunk_rows: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(CHUNK_ROWS)" ]; then echo "$(CHUNK_ROWS)" > $@; fi
$(BUILD)/chunk_stream.o $(BUILD)/minimax_main.o $(BUILD)/check_replay.o: $(BUILD)/.chunk_rows
$(REPLAY_OBJS): $(BUILD)/.tp_experts $(BUILD)/.grouped_moe $(BUILD)/.chunk_gqa $(BUILD)/.chunk_prefill $(BUILD)/.dspark
ifeq ($(CHUNK_PREFILL),1)
$(BUILD)/minimax_main.o: $(CHUNK_MOE_BINS)
endif
$(BUILD)/.chunk_gqa: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(CHUNK_GQA)" ]; then echo "$(CHUNK_GQA)" > $@; fi

$(BUILD)/.chunk_prefill: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(CHUNK_PREFILL)" ]; then echo "$(CHUNK_PREFILL)" > $@; fi

$(BUILD)/.grouped_moe: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(GROUPED_MOE)" ]; then echo "$(GROUPED_MOE)" > $@; fi

$(BUILD)/.bf16_act: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(BF16_ACT)" ]; then echo "$(BF16_ACT)" > $@; fi

$(BUILD)/k_gemv_mxfp4.bin $(BUILD)/k_gemv_mxfp8.bin \
$(BUILD)/k_moe_gu_swigluoai_mxfp4.bin $(BUILD)/k_moe_dn_accum_mxfp4.bin: kernels/mx_dot.inc

$(BUILD)/minimax_main.o $(KERNEL_BINS): prefill_layout.inc
$(KERNEL_BINS): kernels/prefill.inc kernels/activation.inc
$(PREFILL_BINS): $(BUILD)/%_prefill.bin: kernels/%.asm minimax_parallel.inc kernels/mx_dot.inc kernels/prefill.inc prefill_layout.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_PREFILL -Wall -Werror -f bin $< -o $@

ifeq ($(SPX_BF16),1)
$(BUILD)/k_gemv_bf16.bin $(BUILD)/k_gemv_bf16_prefill.bin: kernels/k_head_bf16.asm kernels/chunk_attention.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) $(if $(findstring _prefill.bin,$@),-DMM_PREFILL) -Wall -Werror -f bin $< -o $@

$(BUILD)/k_argmax_f32.bin: kernels/k_argmax_parallel.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -Wall -Werror -f bin $< -o $@

$(BUILD)/k_index_score.bin $(BUILD)/k_index_score_prefill.bin: kernels/k_index_score_wmma.asm kernels/chunk_attention.inc prefill_layout.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_SCORE_GQA_ABI $(if $(findstring _prefill,$@),-DMM_PREFILL) -Wall -Werror -f bin $< -o $@

$(BUILD)/k_index_topk.bin $(BUILD)/k_index_topk_prefill.bin: kernels/k_index_topk_chunk.asm kernels/chunk_attention.inc prefill_layout.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_TOPK_GQA_ABI $(if $(findstring _prefill,$@),-DMM_PREFILL) -Wall -Werror -f bin $< -o $@
endif

$(DSPARK_SPLIT_BINS): kernels/k_gemm_mxfp8_split.asm kernels/mx_dot.inc kernels/chunk_attention.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_PACKED_STRIDE $(if $(findstring gate,$@),-DSWIGLU) $(if $(findstring batch,$@),-DMM_BATCH -DMM_TILE_BITS=6,-DMM_PREFILL) -Wall -Werror -f bin $< -o $@

$(BUILD)/k_gemm_mxfp8_swiglu.bin: kernels/k_gemm_mxfp8_bf16.asm kernels/chunk_attention.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) -Ikernels/ $(STRICT_NASM_FLAGS) -DSWIGLU -Wall -Werror -f bin $< -o $@

$(BUILD)/%.bin: kernels/%.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) -Ikernels/ $(STRICT_NASM_FLAGS) -Wall -Werror -I $(ROOT)/toolchain/isa -f bin $< -o $@

$(BUILD)/kfd_mgpu.o: $(ROOT)/arch/gfx1250/runtime/kfd_mgpu.asm $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/safetensors_minimax.o: safetensors_minimax.asm minimax_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I. -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/minimax_main.o: minimax_main.asm minimax_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc $(KERNEL_BINS) | $(BUILD)
	@set -e; for image in $(KERNEL_BINS); do \
	    bytes=$$(wc -c < "$$image"); \
	    if [ "$$bytes" -gt 4096 ]; then \
	        echo "$$image ($$bytes bytes) exceeds KSLOT_SIZE (4096 bytes)" >&2; exit 1; \
	    fi; \
	done
	nasm $(NASM_INC) -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -I. -I$(ROOT)/arch/gfx1250/runtime -f elf64 $< -o $@

$(BUILD)/http_epoll.o: $(ROOT)/serving/http_epoll.asm | $(BUILD)
	nasm -Wall -Werror -f elf64 $< -o $@

$(BUILD)/serve_c1.o: serve_c1.c dspark_host.h $(ROOT)/serving/plasm_serve.h $(BUILD)/.spx_tp4 $(BUILD)/.dspark | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) -I$(ROOT)/serving -I. -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -c $< -o $@

$(BUILD)/dspark_host.o: dspark_host.c dspark_host.h | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) -I. -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -c $< -o $@

$(BUILD)/dspark_draft.o: dspark_draft.c dspark_host.h mm_common.h rope.h | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) -I. -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -c $< -o $@

$(BUILD)/.dspark: FORCE | $(BUILD)
	@if [ "$$(cat $@ 2>/dev/null)" != "$(DSPARK)" ]; then echo "$(DSPARK)" > $@; fi

REPLAY_CFLAGS := $(TP_EXPERT_FLAGS) -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -mstackrealign
$(BUILD)/replay_timeout.o: replay_timeout.c $(BUILD)/.grouped_moe $(BUILD)/.dspark | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) $(REPLAY_CFLAGS) -c $< -o $@

$(BUILD)/chunk_stream.o: chunk_stream.c chunk_packet.h $(BUILD)/.dspark | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) $(REPLAY_CFLAGS) -c $< -o $@

# Multi-sequence paged kernels (single parameterized source files shared with C1)
T4_BINS := $(addprefix $(BUILD)/t4/, \
	k_embed_bf16_t4.bin k_rmsnorm_gemma_t4.bin \
	k_gemm_mxfp8_linear_t4.bin k_gemm_mxfp8_gate_t4.bin \
	k_gemm_mxfp8_linear8_t4.bin k_gemm_mxfp8_gate8_t4.bin \
	k_gemm_mxfp8_linear_packed_t4.bin k_gemm_mxfp8_gate_packed_t4.bin \
	k_gemv_f32_t4.bin k_router_topk4_t4.bin k_lamport_ar_8gpu_res_t4.bin k_lamport_ar_8gpu_res_unfused_t4.bin \
	k_head_bf16_t4.bin \
	k_qk_norm_rope_kv_t4.bin k_index_score_t4.bin k_index_topk_chunk.bin \
	k_gqa_heads.bin k_gqa_merge_chunk.bin k_aux_capture_t4.bin \
	k_kv_cow_copy.bin \
	k_dspark_fc_bf16_t4.bin k_dspark_attn_4096_t4.bin k_dspark_attn_merge_t4.bin k_dspark_rope_ring_t4.bin k_dspark_markov_conf_t4.bin)

DSPARK_OBJS := $(if $(filter 1,$(DSPARK)),$(BUILD)/dspark_host.o $(BUILD)/dspark_draft.o)
T4_SERV_OBJS := $(if $(filter 1,$(SPX_BF16)),$(BUILD)/serve_t4.o $(BUILD)/t4_engine.o $(BUILD)/t4_batch.o $(BUILD)/t4_paged_kv.o $(BUILD)/t4_radix_tree.o $(BUILD)/t4_scheduler.o $(BUILD)/t4_kblobs.o)
$(BUILD)/t4_engine.o: t4_engine.c t4_engine.h t4_batch.h dspark_host.h mm_common.h rope.h $(BUILD)/.chunk_prefill | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) -I. -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -c $< -o $@
$(BUILD)/serve_t4.o: serve_t4.c t4_engine.h t4_batch.h mm_common.h $(ROOT)/serving/plasm_serve.h $(BUILD)/.spx_tp4 $(BUILD)/.dspark | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) -I$(ROOT)/serving -I. -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -c $< -o $@
T4_MOE8_BINS := $(if $(filter 1,$(TP_EXPERTS)),$(addprefix $(BUILD)/,k_moe_group8.bin k_moe_w4a16.bin k_moe_w4a16_dn.bin k_moe_fold.bin))
$(BUILD)/t4_kblobs.o: t4_kblobs.asm $(T4_BINS) $(CHUNK_MOE_BINS) $(T4_MOE8_BINS) $(BUILD)/k_argmax_f32.bin $(BUILD)/.dspark $(BUILD)/.tp_experts | $(BUILD)
	nasm $(NASM_INC) $(EXTRA_NASM_FLAGS) -Wall -Werror -w-unknown-warning -f elf64 $< -o $@
$(BUILD)/minimax_m31_kfd: $(CHUNK_HOST) $(BUILD)/serve_c1.o $(T4_SERV_OBJS) $(DSPARK_OBJS) $(BUILD)/replay_timeout.o $(BUILD)/http_epoll.o $(BUILD)/minimax_main.o $(BUILD)/safetensors_minimax.o $(BUILD)/kfd_mgpu.o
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

$(BUILD)/check_gqa: check_gqa.c $(BUILD)/kfd_mgpu.o $(BUILD)/.spx_tp4 $(BUILD)/.bf16_act | $(BUILD)
	$(CC) $(EXTRA_NASM_FLAGS) -O3 -Wall -Wextra -no-pie $(filter %.c %.o,$^) -lm -o $@

$(BUILD)/k_math_rate_%.bin: kernels/k_math_rate.asm $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc | $(BUILD)
	nasm $(NASM_INC) -Wall -Werror -DWIDTH=$* -f bin $< -o $@

# Only the runtime packet writers are exported to the CPU replay test.
# Device setup, allocations, synchronization and serving come from check_replay.c.
.PHONY: check-replay
ifeq ($(SPX_TP4),1)
$(BUILD)/packet_writer.o: $(BUILD)/kfd_mgpu.o
	objcopy --globalize-symbol=g_gpus --globalize-symbol=g_n_gpus \
	    --localize-symbol=kfd_mgpu_init --localize-symbol=kfd_mgpu_fini \
	    --localize-symbol=kfd_mgpu_alloc_vram --localize-symbol=kfd_mgpu_alloc_vram_p2p \
	    --localize-symbol=kfd_mgpu_alloc_shared --localize-symbol=kfd_mgpu_ib_alloc \
	    --localize-symbol=kfd_mgpu_sync_all $< $@

$(BUILD)/replay_fixture.o: replay_fixture.c replay_fixture.h | $(BUILD)
	$(CC) $(REPLAY_CFLAGS) -DMM_DSPARK=$(DSPARK) -DMM_GROUPED_MOE=$(GROUPED_MOE) -c $< -o $@

$(BUILD)/check_replay.o: check_replay.c replay_fixture.h chunk_packet.h $(BUILD)/.bf16_act | $(BUILD)
	$(CC) $(REPLAY_CFLAGS) -DMM_BF16_ACT=$(BF16_ACT) -DMM_GROUPED_MOE=$(GROUPED_MOE) -DMM_CHUNK_GQA=$(CHUNK_GQA) -DMM_CHUNK_PREFILL=$(CHUNK_PREFILL) -DMM_CHUNK_ROWS=$(CHUNK_ROWS) -DMM_DSPARK=$(DSPARK) -c $< -o $@

$(BUILD)/check_replay: $(CHUNK_HOST) $(DSPARK_OBJS) $(BUILD)/minimax_main.o $(BUILD)/check_replay.o $(BUILD)/replay_fixture.o $(BUILD)/replay_timeout.o $(BUILD)/packet_writer.o
	ld -static -nostdlib -z noexecstack -o $@ $^

# Build the hardware test explicitly. Only the CPU transport runs in check-replay.
ATTENTION_DEPS := $(CHUNK_HOST) $(DSPARK_OBJS) $(BUILD)/attention_main.o $(BUILD)/replay_fixture.o $(BUILD)/replay_timeout.o
$(BUILD)/attention_main.o: minimax_main.asm $(BUILD)/minimax_main.o
	nasm $(NASM_INC) $(EXTRA_NASM_FLAGS) -DMM_CHECK_ATTENTION -Wall -Werror -w-reloc-rel -w-reloc-abs -w-unknown-warning -f elf64 $< -o $@

$(BUILD)/check_attention.o $(BUILD)/check_attention_cpu.o: check_attention.c replay_fixture.h $(BUILD)/.bf16_act
	$(CC) $(REPLAY_CFLAGS) $(EXTRA_NASM_FLAGS) $(if $(findstring _cpu,$@),-DMM_CPU_ONLY) -c $< -o $@

$(BUILD)/attention_transport.o: check_replay.c replay_fixture.h chunk_packet.h $(BUILD)/.bf16_act | $(BUILD)
	$(CC) $(REPLAY_CFLAGS) -DMM_BF16_ACT=$(BF16_ACT) -DMM_GROUPED_MOE=$(GROUPED_MOE) -DMM_CHUNK_GQA=$(CHUNK_GQA) -DMM_CHUNK_PREFILL=$(CHUNK_PREFILL) -DMM_CHUNK_ROWS=$(CHUNK_ROWS) -DMM_DSPARK=$(DSPARK) -DMM_CHECK_ATTENTION -c $< -o $@

$(BUILD)/check_attention: $(ATTENTION_DEPS) $(BUILD)/check_attention.o $(BUILD)/kfd_mgpu.o
	ld -static -nostdlib -z noexecstack -o $@ $^

$(BUILD)/check_attention_cpu: $(ATTENTION_DEPS) $(BUILD)/check_attention_cpu.o $(BUILD)/attention_transport.o $(BUILD)/packet_writer.o
	ld -static -nostdlib -z noexecstack -o $@ $^

check-replay: $(BUILD)/check_replay $(BUILD)/check_attention_cpu
	$(BUILD)/check_attention_cpu
	$< --serve 18080
	@$< --serve 18132 --max-prefill-rows 32 >/dev/null
	@$< --serve 18356 --max-prefill-rows 256 >/dev/null
	@$< --serve 18612 --max-prefill-rows 512 >/dev/null
	@$< --serve 19124 --max-prefill-rows 1024 >/dev/null
	@$< --serve 18132 --max-prefill-rows 1 >/dev/null; test $$? = 64
	@$< --serve 18132 --max-prefill-rows 16 >/dev/null; test $$? = 64
	@$< --serve 18132 --max-prefill-rows 257 >/dev/null; test $$? = 64
	@$< --serve 18132 --max-prefill-rows 1025 >/dev/null; test $$? = 64
	@$< --serve 18132 --max-prefill-rows 1040 >/dev/null; test $$? = 64
	@$< --serve 19332 --max-mixed-prefill-rows 32 >/dev/null
	@$< --serve 19364 --max-mixed-prefill-rows 64 >/dev/null
	@$< --serve 19556 --max-mixed-prefill-rows 256 >/dev/null
	@$< --serve 19812 --max-mixed-prefill-rows 512 >/dev/null
	@$< --serve 20324 --max-mixed-prefill-rows 1024 >/dev/null
	@$< --serve 20500 --max-prefill-rows 512 --max-mixed-prefill-rows 64 >/dev/null
	@$< --serve 19332 --max-mixed-prefill-rows 0 >/dev/null; test $$? = 64
	@$< --serve 19332 --max-mixed-prefill-rows 1 >/dev/null; test $$? = 64
	@$< --serve 19332 --max-mixed-prefill-rows 16 >/dev/null; test $$? = 64
	@$< --serve 19332 --max-mixed-prefill-rows 33 >/dev/null; test $$? = 64
	@$< --serve 19332 --max-mixed-prefill-rows 257 >/dev/null; test $$? = 64
	@$< --serve 19332 --max-mixed-prefill-rows 1025 >/dev/null; test $$? = 64
	@$< --serve 19332 --max-mixed-prefill-rows 1040 >/dev/null; test $$? = 64
ifeq ($(GROUPED_MOE),1)
	@$< --serve 18082 > $(BUILD)/prefill_timeout.log; test $$? = 2
	@grep -Eq 'rank=0 .*read=k_moe_group8 packet=[0-9]+ layer=4 ' $(BUILD)/prefill_timeout.log
	@grep -Eq 'rank=1 .*read=k_moe_gu_swigluoai_mxfp4 packet=[0-9]+ layer=4 previous=k_moe_group8' $(BUILD)/prefill_timeout.log
ifeq ($(DSPARK),1)
	@grep -q 'rank=2 .*read=completion-barrier previous=k_aux_capture_bf16' $(BUILD)/prefill_timeout.log
else
	@grep -q 'rank=2 .*read=completion-barrier previous=k_lamport' $(BUILD)/prefill_timeout.log
endif
endif
	@$< --serve 18081 > $(BUILD)/replay_timeout.log; test $$? = 2
	@grep -Eq 'rank=0 read_dispatch_id=8[0-9]{9} .*read=k_index_score packet=[0-9]+ layer=3 ' $(BUILD)/replay_timeout.log
	@grep -Eq 'rank=1 .*read=k_index_topk packet=[0-9]+ layer=3 previous=k_index_score' $(BUILD)/replay_timeout.log
	@grep -q 'rank=2 .*read=completion-barrier previous=k_argmax_f32' $(BUILD)/replay_timeout.log
	@grep -q 'rank=3 .*signal=0 read=past-end previous=completion-barrier' $(BUILD)/replay_timeout.log
	@grep -q 'GPU sync timeout at position 2048' $(BUILD)/replay_timeout.log
	@echo "SPX CPU replay checks passed"
else
check-replay:
	@echo "check-replay requires SPX_TP4=1"; exit 1
endif

# Standalone variable-row expert kernels for emulator and basis checks.
.PHONY: chunk-kernels
chunk-kernels: $(CHUNK_MOE_BINS)
	@for k in $^; do \
		test "$$(wc -c < $$k)" -le 4096 || exit 1; \
		python3 $(ROOT)/toolchain/verify/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $$k > $$k.verify || { cat $$k.verify; exit 1; }; \
		tail -n 1 $$k.verify; \
	done

$(BUILD)/large/k_moe_w4a16_dn.bin: private PROJ_FLAGS := -DDOWN
$(BUILD)/large/k_moe_w4a16_dn.bin: kernels/k_moe_w4a16.asm
$(filter-out $(BUILD)/large/k_moe_w4a16_dn.bin,$(CHUNK_MOE_BINS)): $(BUILD)/large/%.bin: kernels/%.asm
$(CHUNK_MOE_BINS): kernels/activation.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc $(BUILD)/.strict_isa
	mkdir -p $(@D)
	nasm $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_SPX_TP4 -DMM_BF16_ACT -DMM_CHUNK_MOE $(TP_EXPERT_FLAGS) $(PROJ_FLAGS) -Wall -Werror -f bin $(filter %.asm,$^) -o $@

# Standalone DSpark draft/scoring kernels for ROCjitsu host integration checks.
DSPARK_WIP_BINS := $(addprefix $(BUILD)/dspark_wip/,k_dspark_fc_bf16.bin k_dspark_rope_ring.bin k_dspark_attn_4096.bin k_dspark_markov_conf.bin k_index_score_wmma.bin)
.PHONY: dspark-kernels
dspark-kernels: $(DSPARK_WIP_BINS)
	@for k in $^; do \
		test "$$(wc -c < $$k)" -le 4096 || exit 1; \
		python3 $(ROOT)/toolchain/verify/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $$k > $$k.verify || { cat $$k.verify; exit 1; }; \
		tail -n 1 $$k.verify; \
	done

$(DSPARK_WIP_BINS): $(BUILD)/dspark_wip/%.bin: kernels/%.asm kernels/b17_common.inc kernels/chunk_attention.inc $(ROOT)/toolchain/isa/gfx1250_strict.inc $(ROOT)/toolchain/isa/rdna4_gfx12.inc $(BUILD)/.strict_isa
	mkdir -p $(@D)
	nasm $(NASM_INC) -Ikernels/ $(STRICT_NASM_FLAGS) -Wall -Werror -f bin $< -o $@

# T4 multi-sequence serving CPU tests (shared serving/ scheduler with KV_PAGE_SIZE=128)
T4_SERV_NASM := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/ -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -DKV_PAGE_SIZE=128 -DKV_PAGE_SHIFT=7
$(BUILD)/t4_paged_kv.o: $(ROOT)/serving/paged_kv.asm $(ROOT)/serving/serving_consts.inc | $(BUILD)
	nasm $(T4_SERV_NASM) $< -o $@
$(BUILD)/t4_radix_tree.o: $(ROOT)/serving/radix_tree.asm $(ROOT)/serving/serving_consts.inc | $(BUILD)
	nasm $(T4_SERV_NASM) $< -o $@
$(BUILD)/t4_scheduler.o: $(ROOT)/serving/scheduler.asm $(ROOT)/serving/scheduler_consts.inc $(ROOT)/serving/serving_consts.inc | $(BUILD)
	nasm $(T4_SERV_NASM) $< -o $@
$(BUILD)/t4_batch.o: t4_batch.c t4_batch.h | $(BUILD)
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -ffreestanding -fno-stack-protector -fno-pie -c $< -o $@
$(BUILD)/test_t4_serving_cpu: test_t4_serving_cpu.c $(BUILD)/t4_batch.o $(BUILD)/t4_paged_kv.o $(BUILD)/t4_radix_tree.o $(BUILD)/t4_scheduler.o
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -no-pie $^ -o $@
$(BUILD)/test_t4_engine_replay: test_t4_engine_replay.c $(BUILD)/t4_engine.o $(BUILD)/t4_batch.o $(BUILD)/t4_paged_kv.o $(BUILD)/t4_radix_tree.o $(BUILD)/t4_scheduler.o $(BUILD)/t4_kblobs.o $(BUILD)/.dspark
	$(CC) $(TP_EXPERT_FLAGS) -std=c11 -O2 -Wall -Wextra -Werror -DMM_DSPARK=$(DSPARK) -no-pie $(filter %.c %.o,$^) -lm -o $@
.PHONY: check-t4
check-t4: $(BUILD)/test_t4_serving_cpu $(BUILD)/test_t4_engine_replay
	@for obj in $(BUILD)/t4_batch.o $(BUILD)/t4_engine.o; do \
		ext=$$(nm -u "$$obj" | awk '{print $$2}' | grep -Ev '^(kv_|radix_|sched_|t4_)' || true); \
		if [ -n "$$ext" ]; then echo "ERROR: $$obj has libc symbols: $$ext"; exit 1; fi; \
	done
	$(BUILD)/test_t4_serving_cpu
	$(BUILD)/test_t4_engine_replay

T4_KFLAGS := $(NASM_INC) $(STRICT_NASM_FLAGS) -DMM_SPX_TP4 -DMM_BF16_ACT -DMM_T4_PAGED -Wall -Werror
.PHONY: t4-kernels
t4-kernels: $(T4_BINS) $(BUILD)/k_argmax_f32.bin
	@for k in $^; do \
		test "$$(wc -c < $$k)" -le 4096 || { echo "$$k exceeds 4096 B"; exit 1; }; \
		python3 $(ROOT)/toolchain/verify/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $$k > $$k.verify || { cat $$k.verify; exit 1; }; \
		if grep -E 'Warning: SGPR_[0-9]+: .*align' $$k.verify; then echo "$$k has a misaligned scalar tuple"; exit 1; fi; \
		tail -n 1 $$k.verify; \
	done

$(BUILD)/t4/k_embed_bf16_t4.bin: kernels/k_embed_bf16.asm kernels/chunk_attention.inc kernels/prefill.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
$(BUILD)/t4/k_rmsnorm_gemma_t4.bin: kernels/k_rmsnorm_gemma.asm kernels/prefill.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
# The target kernels must use the same weight layout as the model loader.
T4_DENSE := $(addprefix $(BUILD)/t4/,k_gemm_mxfp8_linear_t4.bin k_gemm_mxfp8_gate_t4.bin k_gemm_mxfp8_linear8_t4.bin k_gemm_mxfp8_gate8_t4.bin)
$(T4_DENSE): $(BUILD)/.chunk_prefill
$(T4_DENSE): private T4_KFLAGS += $(if $(filter 1,$(CHUNK_PREFILL)),-DMM_CHUNK_PREFILL)
$(BUILD)/t4/k_gemm_mxfp8_linear_t4.bin: kernels/k_gemm_mxfp8_split.asm kernels/chunk_attention.inc kernels/mx_dot.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_BATCH -f bin $< -o $@
$(BUILD)/t4/k_gemm_mxfp8_gate_t4.bin: kernels/k_gemm_mxfp8_split.asm kernels/chunk_attention.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_BATCH -DSWIGLU -f bin $< -o $@
$(BUILD)/t4/k_gemm_mxfp8_linear8_t4.bin: kernels/k_gemm_mxfp8_split.asm kernels/chunk_attention.inc kernels/mx_dot.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_PREFILL -f bin $< -o $@
$(BUILD)/t4/k_gemm_mxfp8_gate8_t4.bin: kernels/k_gemm_mxfp8_split.asm kernels/chunk_attention.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_PREFILL -DSWIGLU -f bin $< -o $@
$(BUILD)/t4/k_gemm_mxfp8_linear_packed_t4.bin: kernels/k_gemm_mxfp8_split.asm kernels/chunk_attention.inc kernels/mx_dot.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_BATCH -DMM_PACKED_STRIDE -f bin $< -o $@
$(BUILD)/t4/k_gemm_mxfp8_gate_packed_t4.bin: kernels/k_gemm_mxfp8_split.asm kernels/chunk_attention.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_BATCH -DSWIGLU -DMM_PACKED_STRIDE -f bin $< -o $@
$(BUILD)/t4/k_gemv_f32_t4.bin: kernels/k_gemv_f32.asm kernels/chunk_attention.inc kernels/prefill.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_BATCH -f bin $< -o $@
$(BUILD)/t4/k_router_topk4_t4.bin: kernels/k_router_topk4.asm kernels/prefill.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
$(BUILD)/t4/k_lamport_ar_8gpu_res_t4.bin: kernels/k_lamport_ar_8gpu_res.asm kernels/prefill.inc minimax_parallel.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
$(BUILD)/t4/k_lamport_ar_8gpu_res_unfused_t4.bin: kernels/k_lamport_ar_8gpu_res.asm kernels/prefill.inc minimax_parallel.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -DMM_T4_UNFUSED_AR -f bin $< -o $@
$(BUILD)/t4/k_head_bf16_t4.bin: kernels/k_head_bf16.asm kernels/chunk_attention.inc prefill_layout.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
$(BUILD)/t4/k_qk_norm_rope_kv_t4.bin: kernels/k_qk_norm_rope_kv.asm kernels/chunk_attention.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
$(BUILD)/t4/k_index_score_t4.bin: kernels/k_index_score_wmma.asm kernels/chunk_attention.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
$(BUILD)/t4/k_aux_capture_t4.bin: kernels/k_aux_capture_bf16.asm kernels/chunk_attention.inc kernels/activation.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
$(BUILD)/t4/k_dspark_fc_bf16_t4.bin: kernels/k_dspark_fc_bf16.asm kernels/b17_common.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -Ikernels/ -f bin $< -o $@
$(BUILD)/t4/k_dspark_attn_4096_t4.bin: kernels/k_dspark_attn_4096.asm kernels/b17_common.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -Ikernels/ -f bin $< -o $@
$(BUILD)/t4/k_dspark_attn_merge_t4.bin: kernels/k_dspark_attn_merge.asm kernels/b17_common.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -Ikernels/ -f bin $< -o $@
$(BUILD)/t4/k_dspark_rope_ring_t4.bin: kernels/k_dspark_rope_ring.asm kernels/b17_common.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -Ikernels/ -f bin $< -o $@
$(BUILD)/t4/k_dspark_markov_conf_t4.bin: kernels/k_dspark_markov_conf.asm kernels/b17_common.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -Ikernels/ -f bin $< -o $@
$(BUILD)/t4/%.bin: kernels/%.asm kernels/chunk_attention.inc | $(BUILD)
	mkdir -p $(@D)
	nasm $(T4_KFLAGS) -f bin $< -o $@
