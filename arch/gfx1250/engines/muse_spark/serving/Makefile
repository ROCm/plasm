ROOT := ../../../../..
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/arch/gfx1250/runtime/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/
NASM      ?= nasm
TOP_SERVE := $(ROOT)/serving
TARGET ?=
ifneq ($(TARGET),)
ARCH := $(TARGET)
endif
ARCH ?= gfx1250
STRICT_NASM_FLAGS :=
ifeq ($(ARCH),gfx1250-strict)
STRICT_NASM_FLAGS := -DGFX1250_STRICT=1
endif
SPX_TP4   ?= 0
CB_PROFILE ?= 0
EXTRA_NASM :=
ifeq ($(SPX_TP4),1)
EXTRA_NASM += -DMS_SPX_TP4
endif
ifeq ($(CB_PROFILE),1)
EXTRA_NASM += -DCB_PROFILE
endif
NASMFLAGS := -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I. -I$(TOP_SERVE) $(EXTRA_NASM)
KFLAGS    := -f bin -Wall -Werror -w-unknown-warning -I. -I $(ROOT)/toolchain/isa $(STRICT_NASM_FLAGS) $(EXTRA_NASM)

MUSE_OBJS := muse_serve_816b.o muse_batch_816b.o muse_prefill_chunked.o atom_v16_bridge.o
BUILD     := build

P2_BINS   := \
	$(BUILD)/k_paged_kv_scatter_bf16.bin \
	$(BUILD)/k_gqa_paged_wmma_bf16.bin \
	$(BUILD)/k_gqa_paged_wmma_bf16_sp16.bin \
	$(BUILD)/k_gqa_chunked_prefill_wmma_bf16.bin

P3_BINS   := \
	$(P2_BINS) \
	$(BUILD)/k_gqa_mixed_batch_wmma_bf16.bin

P45_BINS  := \
	$(P3_BINS) \
	$(BUILD)/k_lmhead_reduce_softcap_argmax_fsm.bin \
	$(BUILD)/k_prefill_embed.bin \
	$(BUILD)/k_prefill_rs_8gpu.bin \
	$(BUILD)/k_prefill_ag_8gpu.bin \
	$(BUILD)/k_prefill_split_rtr_preexp.bin \
	$(BUILD)/k_prefill_moe_bucket.bin \
	$(BUILD)/k_prefill_moe_gather.bin \
	$(BUILD)/k_prefill_rmsnorm_tiles.bin \
	$(BUILD)/k_prefill_moe_scatter.bin \
	$(BUILD)/k_prefill_moe_gu_mxfp4.bin \
	$(BUILD)/k_prefill_moe_dn_mxfp4.bin \
	$(BUILD)/k_prefill_moe_gu_bf16.bin \
	$(BUILD)/k_prefill_moe_dn_bf16.bin \
	$(BUILD)/k_prefill_res_gate.bin \
	$(BUILD)/k_prefill_qkvg_rope_kv.bin

CB_BINS   := \
	$(BUILD)/k_cb_embed_lookup.bin \
	$(BUILD)/k_cb_split_router_preexp.bin \
	$(BUILD)/k_cb_split_rtr_preexp_bf16.bin \
	$(BUILD)/k_cb_qkvg_rope_paged_kv.bin \
	$(BUILD)/k_cb_moe_tile_build.bin \
	$(BUILD)/k_cb_moe_gather.bin \
	$(BUILD)/k_cb_moe_unpermute_accum.bin \
	$(BUILD)/k_cb_moe_gu_mxfp4.bin \
	$(BUILD)/k_cb_moe_scatter_bf16.bin \
	$(BUILD)/k_cb_rs_bf16_8gpu.bin \
	$(BUILD)/k_cb_ag_bf16_8gpu.bin \
	$(BUILD)/k_cb_ag_attn_tail_bf16.bin \
	$(BUILD)/k_cb_ag_postffn_tail_bf16.bin \
	$(BUILD)/k_cb_ag_preexp_norm_q4.bin \
	$(BUILD)/k_cb_gemm_bf16_m32_n128_tdm.bin \
	$(BUILD)/k_cb_reduce_splitk.bin \
	$(BUILD)/k_cb_moe_bucket_fast.bin \
	$(BUILD)/k_cb_lamp_push_rs_bf16.bin \
	$(BUILD)/k_cb_lamp_rs_push_ag_bf16.bin \
	$(BUILD)/k_cb_lamp_push_ag_bf16.bin \
	$(BUILD)/k_cb_lamp_ag_bf16_8gpu.bin \
	$(BUILD)/k_cb_lamp_ag_attn_tail_bf16.bin \
	$(BUILD)/k_cb_lamp_ag_preexp_norm_q4.bin \
	$(BUILD)/k_cb_lamp_ag_postffn_tail_bf16.bin \
	$(BUILD)/k_cb_moe_gu_mxfp4_persist.bin \
	$(BUILD)/k_cb_moe_dn_mxfp4_persist.bin \
	$(BUILD)/k_cb_moe_gather_persist.bin \
	$(BUILD)/k_cb_rmsnorm_tiles_persist.bin \
	$(BUILD)/k_cb_df_taps_pack.bin \
	$(BUILD)/k_cb_df_dyn_conv.bin \
	$(BUILD)/k_cb_df_qkv_rope_ring.bin \
	$(BUILD)/k_cb_df_gqa_128.bin \
	$(BUILD)/k_cb_gemm_bf16_m64_n128_tdm.bin \
	$(BUILD)/k_cb_gemm_fp8_m64_n128_tdm.bin \
	$(BUILD)/k_cb_df_top1_fp8.bin \
	$(BUILD)/k_cb_df_top1_reduce.bin \
	$(BUILD)/k_cb_lmhead_screen_rescore_argmax.bin \
	$(BUILD)/k_cb_lamp_ag_8k_f32.bin \
	$(BUILD)/k_cb_df_gqa_128_b8.bin \
	$(BUILD)/k_cb_df_gqa_128_wmma.bin \
	$(BUILD)/k_cb_df_swiglu_fp8.bin \
	$(BUILD)/k_cb_moe_norm_scatter_bf16.bin \
	$(BUILD)/k_cb_gqa_mixed_splitkv_bf16.bin \
	$(BUILD)/k_cb_gqa_splitkv_merge_bf16.bin \
	$(BUILD)/k_cb_gemm_bf16_m64_n64_ab.bin \
	$(BUILD)/k_cb_gemm_bf16_m64_n64_ab_rs.bin \
	$(BUILD)/k_cb_gemm_bf16_big_ab.bin \
	$(BUILD)/k_cb_gemm_bf16_big_ab_rs.bin \
	$(BUILD)/k_cb_gemm_bf16_m64_n64_tdm.bin \
	$(BUILD)/k_cb_gemm_fp8_m64_n64_ab.bin \
	$(BUILD)/k_cb_gemm_fp8_m64_n64_tdm.bin \
	$(BUILD)/k_cb_moe_bucket_m32.bin \
	$(BUILD)/k_cb_moe_gu_mxfp4_m32_persist.bin \
	$(BUILD)/k_cb_moe_dn_mxfp4_m32_persist.bin \
	$(BUILD)/k_cb_moe_bucket_m64.bin \
	$(BUILD)/k_cb_moe_gu_mxfp4_m64_persist.bin \
	$(BUILD)/k_cb_moe_dn_mxfp4_h64_persist.bin \
	$(BUILD)/k_cb_df_dyn_conv_res_rmsnorm_fp8.bin \
	$(BUILD)/k_cb_df_gqa_128_wmma_splitkv.bin \
	$(BUILD)/k_cb_df_gqa_splitkv_merge_fp8.bin \
	$(BUILD)/k_cb_split_rtr_preexp_push_ag_bf16.bin \
	$(BUILD)/k_cb_moe_norm_scatter_push_rs_bf16.bin \
	$(BUILD)/k_cb_reduce_splitk_push_ag_bf16.bin \
	$(BUILD)/k_cb_split_rtr_router_push_ag_bf16.bin \
	$(BUILD)/k_cb_qkvg_rope_paged_kv_fp8.bin \
	$(BUILD)/k_cb_gqa_mixed_splitkv_fp8.bin \
	$(BUILD)/k_cb_gqa_extend_fp8.bin \
	$(BUILD)/k_cb_gqa_extend_pk4_fp8.bin \
	$(BUILD)/k_cb_gqa_splitkv_merge_par_bf16.bin \
	$(BUILD)/k_cb_gqa_decode_shkv_fp8.bin \
	$(BUILD)/k_cb_lamp_bcast8k_bf16.bin \
	$(BUILD)/k_cb_lamp_ar1hop_attn_tail_bf16.bin \
	$(BUILD)/k_cb_lamp_ar1hop_8k_f32.bin \
	$(BUILD)/k_cb_df_top1_fp8.bin \
	$(BUILD)/k_cb_df_top1_reduce.bin \
	$(BUILD)/k_cb_gemm_bf16_m64_n64_ab.bin \
	$(BUILD)/k_cb_gemm_bf16_m64_n64_ab_rs.bin \
	$(BUILD)/k_cb_gemm_fp8_m64_n64_ab.bin \
	$(BUILD)/k_cb_gemm_bf16_m16_n64_ab.bin \
	$(BUILD)/k_cb_gemm_fp8_m16_n64_ab.bin \
	$(BUILD)/k_cb_gemm_bf16_m16_n64_ab_sk.bin \
	$(BUILD)/k_cb_gemm_fp8_m16_n64_ab_sk.bin \
	$(BUILD)/k_cb_reduce_splitk_bcast8k_bf16.bin \
	$(BUILD)/k_cb_lamp_ar1hop_attn_tail_4wg_tp4.bin \
	$(BUILD)/k_cb_lamp_ag_postffn_tail_4wg_tp4.bin \
	$(BUILD)/k_cb_moe_norm_scatter_ar1hop_4k_bf16.bin \
	$(BUILD)/k_cb_lamp_ar1hop_8k_f32_fused_tp4.bin \
	$(BUILD)/k_cb_split_ag_preexp_norm_q4_tp4.bin \
	$(BUILD)/k_cb_router_bucket_fused_tp4.bin

ifeq ($(SPX_TP4),1)
CB_BINS += \
	$(BUILD)/k_cb_moe_gu_mxfp4_persist_tk512.bin \
	$(BUILD)/k_cb_moe_dn_mxfp4_persist_tk512.bin \
	$(BUILD)/k_v16_qkvg_rope_paged_kv_fp8_atom.bin \
	$(BUILD)/k_v16_plasm16_to_atom256_swa_repack.bin \
	$(BUILD)/pa_fp8_pertensorFp8_gqa8_blk256_hm_2tg_8w_qlen8_msk1_swa.co
endif

.PHONY: all objs top_objs kernels clean

all: objs kernels

objs: top_objs $(MUSE_OBJS)

top_objs:
	$(MAKE) -C $(TOP_SERVE) http_epoll.o paged_kv.o radix_tree.o scheduler.o

kernels: $(P45_BINS) $(CB_BINS)

$(BUILD):
	mkdir -p $@

muse_serve_816b.o: muse_serve_816b.asm muse_batch_consts.inc $(TOP_SERVE)/serving_consts.inc $(TOP_SERVE)/scheduler_consts.inc ../muse_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc $(ROOT)/tools/prof/plasm_prof.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

muse_batch_816b.o: muse_batch_816b.asm muse_batch_consts.inc $(TOP_SERVE)/serving_consts.inc $(TOP_SERVE)/scheduler_consts.inc ../muse_consts.inc ../dflash2/dflash2_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc $(ROOT)/tools/prof/plasm_prof.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

muse_prefill_chunked.o: muse_prefill_chunked.asm ../muse_consts.inc ../dflash2/dflash2_consts.inc $(ROOT)/arch/gfx1250/runtime/kfd_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

atom_v16_bridge.o: atom_v16_bridge.c atom_v16_bridge.h
	$(CC) -O2 -std=c11 -ffreestanding -fno-builtin -fno-strict-aliasing -fno-tree-loop-distribute-patterns -fno-tree-vectorize -fno-tree-slp-vectorize -mstackrealign -mincoming-stack-boundary=3 -fno-stack-protector -mno-red-zone -fno-pic -fno-pie -Wall -Wextra -Werror -c $< -o $@

$(BUILD)/k_prefill_%.bin: kernels/k_prefill_%.asm muse_batch_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_paged_kv_scatter_bf16.bin: kernels/k_paged_kv_scatter_bf16.asm | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_gqa_paged_wmma_bf16.bin: kernels/k_gqa_paged_wmma_bf16.asm | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_gqa_paged_wmma_bf16_sp16.bin: kernels/k_gqa_paged_wmma_bf16.asm | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) -DSPLITS=16 $< -o $@

$(BUILD)/k_gqa_chunked_prefill_wmma_bf16.bin: kernels/k_gqa_chunked_prefill_wmma_bf16.asm | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_gqa_mixed_batch_wmma_bf16.bin: kernels/k_gqa_mixed_batch_wmma_bf16.asm | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_lmhead_reduce_softcap_argmax_fsm.bin: kernels/k_lmhead_reduce_softcap_argmax_fsm.asm | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

# Bit-exact PK4 extend kernel (32-key steps)
$(BUILD)/k_cb_gqa_extend_pk4_fp8.bin: kernels/k_cb_gqa_extend_fp8.asm | $(BUILD)
	$(NASM) $(KFLAGS) -DP7X_NO_K64 $< -o $@

$(BUILD)/k_cb_df_top1_fp8.bin: kernels/k_cb_gemm_fp8_m64_n128_tdm.asm kernels/df_top1_epilogue.inc kernels/df_top1.inc | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) -DDF_TOP1 $< -o $@

$(BUILD)/k_cb_df_top1_reduce.bin: kernels/k_cb_df_top1_reduce.asm kernels/df_top1_reduce.inc kernels/df_top1.inc | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_cb_%.bin: kernels/k_cb_%.asm muse_batch_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_v16_qkvg_rope_paged_kv_fp8_atom.bin: kernels/k_v16_qkvg_rope_paged_kv_fp8_atom.asm | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/k_v16_plasm16_to_atom256_swa_repack.bin: kernels/k_v16_plasm16_to_atom256_swa_repack.asm muse_batch_consts.inc | $(BUILD)
	$(NASM) $(NASM_INC) $(KFLAGS) $< -o $@

$(BUILD)/pa_fp8_pertensorFp8_gqa8_blk256_hm_2tg_8w_qlen8_msk1_swa.co: kernels/aiter/k_pa_fp8_pertensorFp8_gqa8_blk256_hm_2tg_8w_qlen8_msk1_swa.asm | $(BUILD)
	$(NASM) -f bin -Wall -Werror -w-unknown-warning $< -o $@

.PHONY: all objs top_objs kernels test-preempt clean

test-preempt: top_objs
	$(NASM) $(NASM_INC) $(NASMFLAGS) -DMUSE_SERVE_TEST_EXPORTS muse_serve_816b.asm -o muse_serve_816b_test.o
	cc -O2 -no-pie -Wall -Wextra -Werror -std=c11 $(EXTRA_NASM) test_muse_serve_preempt.c muse_serve_816b_test.o $(TOP_SERVE)/scheduler.o $(TOP_SERVE)/radix_tree.o $(TOP_SERVE)/paged_kv.o -o test_muse_serve_preempt
	./test_muse_serve_preempt

clean:
	rm -f $(MUSE_OBJS) muse_serve_816b_test.o test_muse_serve_preempt
	rm -rf $(BUILD)
