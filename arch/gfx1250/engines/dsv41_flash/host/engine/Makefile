# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# DSv4.1 step executor (E3-X). `test` and `dry` are CPU only (fake kfd); `gpu` is for the GPU window.
CC ?= cc
PLAN = ../plan
E24A_INC = ../../e24a
MOE_INC = ../../kernels
FLASH_DIR = ../..
BLOBS = ../../hc/hc_build ../gemm_build ../opus_build ../c64_build \
        ../../build \
        ../../e24a/build \
        ../../e24b/build \
        ../../build/index ../../build/head
FIX = ../smoke/cases/l0_attn.bin
# negative tests: the hc blob dir without the push builds (nopush) or without the tg16 push build (notg16)
NOHC = $(filter-out ../../hc/hc_build,$(BLOBS))
LUT = ../loader/engram_lut.u32
E24B = ../../e24b
# text/dsv41_text.{c,h}: step/meta2 (SHA256 dad349c552f3 / 8d5f25af3cdb)
TEXT_SRC = text/dsv41_text.c $(FLASH_DIR)/dsv41_advance.c $(FLASH_DIR)/dsv41_attention_rows.c $(E24B)/dsv41_engram_host.c
CFLAGS = -O2 -std=c11 -Wall -Wextra -Werror -I$(PLAN) -I$(E24A_INC) -I$(MOE_INC) -I$(FLASH_DIR)
ENGINE = dsv41_engine.c dsv41_engine.h $(PLAN)/plan_all.o
OBJS = $(PLAN)/plan_all.o

test: test_code_copies test_lamport test_engine test_engine_tdm test_engine_tdm5 test_engine_c512 test_engine_c512_oldrt test_c64_winners test_widek_draft test_widek_draft_oldrt test_c64_v3 test_c64_v3_oldrt test_c64_v4 test_c64_v4_oldrt test_engine_l0_dry test_engine_text test_kvmem test_text_window $(FIX) nopush notg16 notg1v2 test_lp_gate noc8 test_engine_oldrt
	$(MAKE) test_engine_tg4c test_engine_wide test_tg4c_oldrt test_router_tdm test_router_private
	./test_c64_winners $(BLOBS)
	rm -rf widek_blobs && mkdir widek_blobs
	./test_widek_draft widek_blobs $(BLOBS)
	rm -rf widek_oldrt_blobs && mkdir widek_oldrt_blobs
	./test_widek_draft_oldrt widek_oldrt_blobs $(BLOBS)
	rm -rf v3_blobs && mkdir v3_blobs
	./test_c64_v3 v3_blobs $(BLOBS)
	rm -rf v3_oldrt_blobs && mkdir v3_oldrt_blobs
	./test_c64_v3_oldrt v3_oldrt_blobs $(BLOBS)
	rm -rf v4_blobs && mkdir v4_blobs
	./test_c64_v4 v4_blobs $(BLOBS)
	rm -rf v4_oldrt_blobs && mkdir v4_oldrt_blobs
	./test_c64_v4_oldrt v4_oldrt_blobs $(BLOBS)
	./test_router_private ok $(BLOBS)
	./test_router_private nofast $(BLOBS)
	set -e; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; cp ../../hc/hc_build/*.bin "$$tmp/"; \
	  file=k_dsv41_router_fast_private.bin; rm "$$tmp/$$file"; \
	  ./test_router_private off "$$tmp" $(NOHC); \
	  ./test_router_private missing "$$tmp" $(NOHC); \
	  cp ../../hc/hc_build/$$file "$$tmp/"; printf 'x' >> "$$tmp/$$file"; ./test_router_private stale "$$tmp" $(NOHC)
	./test_router_tdm ok $(BLOBS)
	./test_router_tdm noplanner $(BLOBS)
	./test_router_tdm noengine $(BLOBS)
	set -e; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; cp ../../hc/hc_build/*.bin "$$tmp/"; \
	for kt in 64 128; do file=k_dsv41_router_v3_kt$$kt.bin; rm "$$tmp/$$file"; \
	  ./test_router_tdm missing "$$tmp" $(NOHC); \
	  cp ../../hc/hc_build/$$file "$$tmp/"; printf 'x' >> "$$tmp/$$file"; ./test_router_tdm stale "$$tmp" $(NOHC); \
	  cp ../../hc/hc_build/$$file "$$tmp/"; done
	./test_engine_tg4c ok ../../hc/hc_build/k_dsv41_hc_seam_tg4c_push.bin $(BLOBS)
	./test_engine_wide ok $(BLOBS)
	./test_engine_tg4c nopush - $(BLOBS)
	./test_tg4c_oldrt oldrt - $(BLOBS)
	./test_engine_wide nopush $(BLOBS)
	set -e; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; cp ../../hc/hc_build/*.bin "$$tmp/"; \
	for v in tg4c tg8w tg16w; do \
	  file=k_dsv41_hc_seam_$${v}_push.bin; rm "$$tmp/$$file"; \
	  if test $$v = tg4c; then prog="./test_engine_tg4c missing -"; else prog="./test_engine_wide missing"; fi; \
	  $$prog "$$tmp" $(NOHC); \
	  cp ../../hc/hc_build/$$file "$$tmp/"; printf 'x' >> "$$tmp/$$file"; $$prog "$$tmp" $(NOHC); \
	  cp ../../hc/hc_build/$$file "$$tmp/"; \
	done
	set -e; for n in 1 3 4 40; do ./test_code_copies $$n $(BLOBS); done
	./test_lamport
	./test_text_window
	./test_engine $(BLOBS)
	DSV41_SEAM_PUSH=1 ./test_engine $(BLOBS) > push.log 2>&1
	grep -x "ENGINE_OK" push.log
	rc=0; DSV41_SEAM_PUSH=1 ./test_engine nopush $(NOHC) > push_missing.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -Fxq "  FAIL seam push blobs not loaded" push_missing.log && echo "push on without the _push blobs: caught PASS"
	DSV41_SEAM_PUSH=1 DSV41_SEAM_TG16=1 ./test_engine $(BLOBS) > tg16.log 2>&1
	grep -x "ENGINE_OK" tg16.log
	rc=0; DSV41_SEAM_PUSH=1 DSV41_SEAM_TG16=1 ./test_engine notg16 $(NOHC) > tg16_missing.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -Fxq "  FAIL seam tg16 blob not loaded" tg16_missing.log && echo "tg16 on without the _tg16_push blob: caught PASS"
	rc=0; DSV41_SEAM_PUSH=0 DSV41_SEAM_TG16=1 ./test_engine $(BLOBS) > tg16_nopush.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -Fxq "  FAIL seam tg16 blob not loaded" tg16_nopush.log && grep -Fxq "  FAIL seam tg16 without push" tg16_nopush.log && echo "tg16 on without push: caught PASS"
	for v in 0 1; do DSV41_SEAM_PUSH=1 DSV41_SEAM_TG1_V2=$$v ./test_engine $(BLOBS) > tg1_v$$v.log 2>&1; grep -x "ENGINE_OK" tg1_v$$v.log && grep -x "SEAM_CLUSTERS_OK" tg1_v$$v.log || exit 1; done
	rc=0; DSV41_SEAM_PUSH=1 DSV41_SEAM_TG1_V2=1 ./test_engine notg1v2 $(NOHC) > tg1v2_missing.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -Fq "init failed: missing seam tg1 v2 blob" tg1v2_missing.log && echo "tg1 v2 on without its blob: caught PASS"
	rc=0; DSV41_SEAM_PUSH=0 DSV41_SEAM_TG1_V2=1 ./test_engine $(BLOBS) > tg1v2_nopush.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -Fq "init failed: seam tg1 v2 needs the push builds" tg1v2_nopush.log && echo "tg1 v2 on without push: caught PASS"
	cp -r notg1v2 swapv2 && cp ../../hc/hc_build/k_dsv41_hc_seam_tg1_push.bin swapv2/k_dsv41_hc_seam_tg1_v2_push.bin
	rc=0; DSV41_SEAM_PUSH=1 DSV41_SEAM_TG1_V2=1 ./test_engine swapv2 $(NOHC) > tg1v2_swap.log 2>&1 || rc=$$?; rm -rf swapv2; test "$$rc" -eq 1
	grep -Fq "init failed: wrong seam tg1 v2 image" tg1v2_swap.log && echo "the old blob under the v2 name: caught PASS"
	./test_lp_gate
	DSV41_GEMM_C8=3 ./test_engine $(BLOBS) > c8.log 2>&1
	grep -x "ENGINE_OK" c8.log && grep "gemm c8 mask" c8.log && grep "gemm c8 overlap" c8.log
	rc=0; DSV41_GEMM_C8=3 ./test_engine noc8 $(filter-out ../gemm_build,$(BLOBS)) > c8_missing.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -Fxq "init failed: missing k_dsv41_gemm_mxfp8_c8.bin" c8_missing.log && echo "c8 on without its blob: caught PASS"
	rc=0; DSV41_GEMM_C8=3 ./test_engine_oldrt $(BLOBS) > c8_oldrt.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -Fxq "init failed: gemm_c8 requires a runtime with cluster packets" c8_oldrt.log && echo "c8 on a runtime without cluster packets: caught PASS"
	DSV41_KV4=1 ./test_kvmem $(BLOBS) > kv4.log 2>&1
	grep -x "KVMEM_OK" kv4.log
	DSV41_EARLY_KICK=7 ./test_engine $(BLOBS) > early_kick.log
	grep -q "^ENGINE_OK" early_kick.log && grep "early kick checked" early_kick.log
	./test_kvmem $(BLOBS)
	./test_engine_text $(LUT) $(BLOBS)
	ENGINE_THREADS=1 ./test_engine_text $(LUT) $(BLOBS)
	ENGINE_READBACK=1 ENGINE_THREADS=1 ./test_engine_text $(LUT) $(BLOBS)
	DSV41_CODE_COPIES=4 ENGINE_READBACK=1 ENGINE_THREADS=1 ./test_engine_text $(LUT) $(BLOBS)
	rc=0; ENGINE_READBACK=1 RB_MUTATE=1 ./test_engine_text $(LUT) $(BLOBS) > rb_mutate.log 2>&1 || rc=$$?; test "$$rc" -eq 1
	grep -q "^ENGINE_TEXT_FAIL (" rb_mutate.log && echo "mutation readback copies not run: caught PASS"
	./test_engine_l0_dry $(FIX) $(BLOBS) --dry
	rm -rf tdm_blobs && mkdir tdm_blobs
	./test_engine_tdm tdm_blobs $(BLOBS)
	rm -rf tdm5_blobs && mkdir tdm5_blobs
	./test_engine_tdm5 tdm5_blobs $(BLOBS)
	rm -rf c512_blobs && mkdir c512_blobs
	./test_engine_c512 c512_blobs $(BLOBS)
	rm -rf c512_oldrt_blobs && mkdir c512_oldrt_blobs
	./test_engine_c512_oldrt c512_oldrt_blobs $(BLOBS)

notg1v2: $(wildcard ../../hc/hc_build/*.bin)
	rm -rf $@ && mkdir $@ && cp ../../hc/hc_build/*.bin $@/ && rm -f $@/*_tg1_v2_push.bin

# the overlap gate: no producer / seam overlap for clusters above M 16 (needs the engine's static functions)
test_engine_tg4c test_engine_wide test_router_tdm test_router_private: %: %.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -o $@ $< fake_kfd.c $(OBJS) -lm -lpthread

test_tg4c_oldrt: test_engine_tg4c.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -DFAKE_NO_CLUSTER -o $@ $< fake_kfd.c $(OBJS) -lm -lpthread

test_lp_gate: test_lp_gate.c fake_kfd.c $(ENGINE)
	$(CC) $(CFLAGS) -o $@ test_lp_gate.c fake_kfd.c $(OBJS) -lm -lpthread

nopush notg16: $(wildcard ../../hc/hc_build/*.bin)
	rm -rf $@ && mkdir $@ && cp ../../hc/hc_build/*.bin $@/
	if [ $@ = nopush ]; then rm -f $@/*_push.bin; else rm -f $@/*_tg16_push.bin; fi

noc8: $(wildcard ../gemm_build/*.bin)
	rm -rf $@ && mkdir $@ && cp ../gemm_build/*.bin $@/ && rm -f $@/k_dsv41_gemm_mxfp8_c8.bin

dry: test_engine_l0_dry $(FIX)
	./test_engine_l0_dry $(FIX) $(BLOBS) --dry

# GPU window only: layer-0 attention through planner + builders + executor on GPU 0
gpu: test_engine_l0
	./test_engine_l0 $(FIX) $(BLOBS)

$(PLAN)/plan_all.o:
	$(MAKE) -C $(PLAN) plan_all.o

../smoke/kfd_mgpu.o: ../../../../runtime/kfd_mgpu.asm
	$(MAKE) -C ../smoke kfd_mgpu.o

test_code_copies: test_code_copies.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -DFAKE_KFD -o $@ test_code_copies.c fake_kfd.c $(OBJS) -lm -lpthread

test_lamport: test_lamport.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -DFAKE_KFD -o $@ test_lamport.c fake_kfd.c $(OBJS) -lm -lpthread

test_engine: test_engine.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -o $@ test_engine.c dsv41_engine.c fake_kfd.c $(OBJS) -lm -lpthread

../gemm_build/k_dsv41_gemm_tdm_wq_b.bin: ../gemm_build/k_dsv41_gemm_tdm_wq_b.asm
	$(MAKE) -C .. gemm_build/k_dsv41_gemm_tdm_wq_b.bin

../gemm_build/k_dsv41_gemm_tdm_wo_b.bin: ../gemm_build/k_dsv41_gemm_tdm_wo_b.asm
	$(MAKE) -C .. gemm_build/k_dsv41_gemm_tdm_wo_b.bin

test_engine_tdm: test_engine_tdm.c fake_kfd.c fake_kfd.h $(ENGINE) $(PLAN)/dsv41_kargs_abi.h ../gemm_build/k_dsv41_gemm_tdm_wq_b.bin ../gemm_build/k_dsv41_gemm_tdm_wo_b.bin
	$(CC) $(CFLAGS) -o $@ test_engine_tdm.c dsv41_engine.c fake_kfd.c $(OBJS) -lm -lpthread

test_engine_tdm5: test_engine_tdm5.c fake_kfd.c fake_kfd.h $(ENGINE) ../gemm_build/k_dsv41_gemm_mxfp8_m32x32_tdm5.bin
	$(CC) $(CFLAGS) -o $@ test_engine_tdm5.c dsv41_engine.c fake_kfd.c $(OBJS) -lm -lpthread

../gemm_build/k_dsv41_gemm_mxfp8_m32x32_tdm5.bin: ../gemm_build/k_dsv41_gemm_mxfp8_m32x32_tdm5.asm
	$(MAKE) -C .. gemm_build/k_dsv41_gemm_mxfp8_m32x32_tdm5.bin

C512_BINS = ../gemm_build/k_dsv41_gemm_mxfp8_c512_m32n64_k256_c4x2.bin \
            ../gemm_build/k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x2.bin \
            ../gemm_build/k_dsv41_gemm_mxfp8_c512_m64n128_k256_c4x1.bin \
            ../gemm_build/k_dsv41_gemm_mxfp8_c512_m128n128_k256_c4x2.bin \
            ../gemm_build/k_dsv41_gemm_mxfp8_bigm_m128n416f.bin \
            ../gemm_build/k_dsv41_gemm_mxfp8_bigm_m256n416f.bin \
            ../gemm_build/k_dsv41_gemm_mxfp8_wk_m64n128_c4x2.bin \
            ../gemm_build/k_dsv41_gemm_mxfp8_bigm_m128n224_b6.bin

$(C512_BINS): ../gemm_build/%.bin: ../gemm_build/%.asm
	$(MAKE) -C .. gemm_build/$*.bin

test_engine_c512: test_engine_c512.c fake_kfd.c fake_kfd.h $(ENGINE) $(C512_BINS)
	$(CC) $(CFLAGS) -o $@ test_engine_c512.c dsv41_engine.c fake_kfd.c $(OBJS) -lm -lpthread

test_engine_c512_oldrt: test_engine_c512.c fake_kfd.c fake_kfd.h $(ENGINE) $(C512_BINS)
	$(CC) $(CFLAGS) -DFAKE_NO_CLUSTER -o $@ test_engine_c512.c dsv41_engine.c fake_kfd.c $(OBJS) -lm -lpthread

test_c64_winners: test_c64_winners.c fake_kfd.c fake_kfd.h $(ENGINE) $(C512_BINS)
	$(CC) $(CFLAGS) -o $@ test_c64_winners.c fake_kfd.c $(OBJS) -lm -lpthread

WIDEK_P2 = -DDSV41_DRAFT_MAX=170 -DDSV41_DRAFT_VERIFY_M=1024
WIDEK_P2_SRC = $(PLAN)/dsv41_step_plan.c $(PLAN)/dsv41_kargs.c $(FLASH_DIR)/dsv41_draft_bind.c \
               $(FLASH_DIR)/dsv41_index.c $(FLASH_DIR)/dsv41_index_plan.c $(FLASH_DIR)/dsv41_compression.c

widek_p2.o: $(WIDEK_P2_SRC) $(wildcard $(PLAN)/*.inc $(PLAN)/*.h $(FLASH_DIR)/*.h)
	mkdir -p widek_p2_obj
	for f in $(WIDEK_P2_SRC); do $(CC) -O2 -std=c11 -Wall -Wextra -Werror -ffreestanding -fno-builtin $(WIDEK_P2) -I$(PLAN) -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR) -c $$f -o widek_p2_obj/$$(basename $$f .c).o || exit 1; done
	ld -r $(addprefix widek_p2_obj/,$(notdir $(WIDEK_P2_SRC:.c=.o))) -o $@

test_widek_draft: test_widek_draft.c fake_kfd.c fake_kfd.h dsv41_engine.c dsv41_engine.h widek_p2.o $(C512_BINS)
	$(CC) $(CFLAGS) $(WIDEK_P2) -o $@ test_widek_draft.c fake_kfd.c widek_p2.o -lm -lpthread

test_widek_draft_oldrt: test_widek_draft.c fake_kfd.c fake_kfd.h dsv41_engine.c dsv41_engine.h widek_p2.o $(C512_BINS)
	$(CC) $(CFLAGS) $(WIDEK_P2) -DFAKE_NO_CLUSTER -o $@ test_widek_draft.c fake_kfd.c widek_p2.o -lm -lpthread

test_c64_v3: test_c64_v3.c fake_kfd.c fake_kfd.h dsv41_engine.c dsv41_engine.h widek_p2.o $(C512_BINS)
	$(CC) $(CFLAGS) $(WIDEK_P2) -o $@ test_c64_v3.c fake_kfd.c widek_p2.o -lm -lpthread

test_c64_v3_oldrt: test_c64_v3.c fake_kfd.c fake_kfd.h dsv41_engine.c dsv41_engine.h widek_p2.o $(C512_BINS)
	$(CC) $(CFLAGS) $(WIDEK_P2) -DFAKE_NO_CLUSTER -o $@ test_c64_v3.c fake_kfd.c widek_p2.o -lm -lpthread

test_c64_v4: test_c64_v4.c fake_kfd.c fake_kfd.h dsv41_engine.c dsv41_engine.h widek_p2.o $(C512_BINS)
	$(CC) $(CFLAGS) $(WIDEK_P2) -o $@ test_c64_v4.c fake_kfd.c widek_p2.o -lm -lpthread

test_c64_v4_oldrt: test_c64_v4.c fake_kfd.c fake_kfd.h dsv41_engine.c dsv41_engine.h widek_p2.o $(C512_BINS)
	$(CC) $(CFLAGS) $(WIDEK_P2) -DFAKE_NO_CLUSTER -o $@ test_c64_v4.c fake_kfd.c widek_p2.o -lm -lpthread

# the same test on a fake runtime from before the cluster packets
test_engine_oldrt: test_engine.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -DFAKE_NO_CLUSTER -o $@ test_engine.c dsv41_engine.c fake_kfd.c $(OBJS) -lm -lpthread

text_objs.o: $(TEXT_SRC) text/dsv41_text.h $(wildcard $(PLAN)/*.h $(PLAN)/*.inc)
	$(CC) -O2 -std=c11 -Wall -Wextra -Werror -ffreestanding -fno-builtin -I$(PLAN) -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR) -c text/dsv41_text.c -o text_t.o
	$(CC) -O2 -std=c11 -Wall -Wextra -Werror -ffreestanding -fno-builtin -I$(PLAN) -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR) -c $(FLASH_DIR)/dsv41_advance.c -o text_a.o
	$(CC) -O2 -std=c11 -Wall -Wextra -Werror -ffreestanding -fno-builtin -I$(PLAN) -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR) -c $(FLASH_DIR)/dsv41_attention_rows.c -o text_r.o
	$(CC) -O2 -std=c11 -Wall -Wextra -Werror -ffreestanding -fno-builtin -I$(PLAN) -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR) -c $(E24B)/dsv41_engram_host.c -o text_e.o
	ld -r text_t.o text_a.o text_r.o text_e.o -o $@

test_engine_text: test_engine_text.c dsv41_engine_text.c dsv41_engine_text.h fake_kfd.c fake_kfd.h text_objs.o $(ENGINE) ../offload/seg_copy_cpu.o
	$(CC) $(CFLAGS) -I$(E24B) -DFAKE_KFD -o $@ test_engine_text.c dsv41_engine_text.c dsv41_engine.c fake_kfd.c text_objs.o ../offload/seg_copy_cpu.o $(OBJS) -lm -lpthread -lstdc++

# differential test of the text SWA window check (hash vs the original scan)
test_text_window: test_text_window.c text/dsv41_text.c text/dsv41_text.h
	$(CC) $(CFLAGS) -I$(E24B) -Itext -o $@ test_text_window.c $(FLASH_DIR)/dsv41_advance.c $(FLASH_DIR)/dsv41_attention_rows.c $(E24B)/dsv41_engram_host.c $(OBJS) -lm

../offload/seg_copy_cpu.o:
	$(MAKE) -C ../offload seg_copy_cpu.o

test_kvmem: test_kvmem.c dsv41_kvmem.c dsv41_kvmem.h ../offload/dsv41_kv_xfer.c fake_kfd.c $(ENGINE)
	$(CC) $(CFLAGS) -I$(E24B) -o $@ test_kvmem.c dsv41_kvmem.c dsv41_engine.c ../offload/dsv41_kv_xfer.c fake_kfd.c $(OBJS) -lm -lpthread

test_engine_l0_dry: test_engine_l0.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -DFAKE_KFD -o $@ test_engine_l0.c dsv41_engine.c fake_kfd.c $(OBJS) -lm -lpthread

test_engine_l0: test_engine_l0.c $(ENGINE) ../smoke/kfd_mgpu.o
	$(CC) $(CFLAGS) -no-pie -o $@ test_engine_l0.c dsv41_engine.c ../smoke/kfd_mgpu.o $(OBJS) -lm -lpthread

test_select_pack: test_select_pack.c fake_kfd.c fake_kfd.h $(ENGINE)
	$(CC) $(CFLAGS) -o $@ test_select_pack.c fake_kfd.c $(OBJS) -lm -lpthread

.PHONY: test-select-pack
test-select-pack: test_select_pack
	$(MAKE) -C ../.. -f Index.mk select select-pack select1
	./test_select_pack

$(FIX):
	$(MAKE) -C ../smoke cases/l0_attn.bin

.PHONY: test dry gpu $(PLAN)/plan_all.o ../smoke/kfd_mgpu.o
