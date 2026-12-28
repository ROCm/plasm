# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# The scheduler tests with the 256-byte SchedReq of the DSv4.1 build (-DSCHED_REQ_FRONTIER): the same C tests, only the
# mirror of the struct is grown. Included by Makefile; output in fr_build/.
FR_SED = s/^    uint32_t  _pad\[3\];$$/    uint32_t  _pad[3], swa_frontier, _grow[31];/; s/sizeof(SchedReq) == 128/sizeof(SchedReq) == 256/
FR_T = evict preempt big
fr_build/scheduler.o: scheduler.asm scheduler_consts.inc serving_consts.inc
	mkdir -p fr_build
	$(NASM) $(NASM_INC) $(NASMFLAGS) -DSCHED_REQ_FRONTIER $< -o $@
fr_build/scheduler_512_w128.o: scheduler.asm scheduler_consts.inc serving_consts.inc
	mkdir -p fr_build
	$(NASM) $(NASM_INC) $(NASMFLAGS) -DSCHED_REQ_FRONTIER -DSCHED_MAX_REQS=512 -DKV_SWA_WINDOW_DEFAULT=128 -DKV_SWA_MAX_PAGES_DEFAULT=8 $< -o $@
fr_build/%.c: test_scheduler_%.c
	mkdir -p fr_build
	sed '$(FR_SED)' $< > $@
$(FR_T:%=fr_build/%): fr_build/%: fr_build/%.c fr_build/scheduler.o paged_kv.o radix_tree.o
	$(CC) $(CFLAGS) -I. $^ -o $@
fr_build/big512: fr_build/big.c fr_build/scheduler_512_w128.o paged_kv_w128.o radix_tree_w128.o
	$(CC) $(CFLAGS) -I. -DSCHED_MAX_REQS=512 $^ -o $@
.PHONY: test-frontier
.SECONDARY: $(FR_T:%=fr_build/%.c)
test-frontier: $(FR_T:%=fr_build/%) fr_build/big512
	for t in $(FR_T) big512; do ./fr_build/$$t || exit 1; done
