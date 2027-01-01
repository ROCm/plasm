# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# DSv4.1 serving core (plasm scheduler + text + step executor). `test` is CPU only (fake kfd).
CC ?= cc
NASM ?= nasm
PLASM = ../../../../../..
SERV = $(PLASM)/serving
NASM_INC = -I$(PLASM)/toolchain/isa/ -I$(PLASM)/tools/prof/ -I$(SERV)/
NASMFLAGS = -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -DKV_SWA_WINDOW_DEFAULT=128 -DKV_SWA_MAX_PAGES_DEFAULT=8 -DSCHED_MAX_REQS=512 -DSCHED_REQ_FRONTIER
PLAN = ../plan
ENG = ../engine
E24A_INC = ../../e24a
E24B = ../../e24b
MOE_INC = ../../kernels
FLASH_DIR = ../..
CFLAGS = -O2 -std=c11 -Wall -Wextra -Werror -I$(PLAN) -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR)
LUT = ../loader/engram_lut.u32
BLOBS = ../../hc/hc_build ../gemm_build ../opus_build ../c64_build \
        ../../build \
        ../../e24a/build \
        ../../e24b/build \
        ../../build/index ../../build/head
SCHED_OBJS = paged_kv_w128.o radix_tree_w128.o scheduler_w128.o kv_offload_w128.o kv_host_tier_w128.o

test: test_serve test_http test_http_asan test_offload conf_test/cs_cli conf_test/cs_cli_wide
	python3 -I conf_test/test_conf_sched.py conf_test/cs_cli
	python3 -I conf_test/test_conf_sched.py conf_test/cs_cli_wide 170
	python3 -I conf_test/fit_sts.py --selftest
	./test_serve $(LUT) $(BLOBS)
	./test_offload $(LUT) $(BLOBS)
	! OFFLOAD_MUTATE=1 timeout 120 ./test_offload $(LUT) $(BLOBS) > offload_mutate.log 2>&1
	grep -q "FAIL" offload_mutate.log && echo "mutation no idle kick: caught PASS"
	./test_http $(LUT) $(BLOBS)
	DSV41_HTTP_READ_BUDGET=2097152 ./test_http $(LUT) $(BLOBS)
	DSV41_HTTP_READ_BUDGET=1 ./test_http $(LUT) $(BLOBS)
	ASAN_OPTIONS=detect_leaks=1 ./test_http_asan $(LUT) $(BLOBS)
	! SERVE_MUTATE=1 ./test_serve $(LUT) $(BLOBS) > mutate.log 2>&1
	grep -q "request 3" mutate.log && echo "mutation model wrong once for request 3: caught PASS"

%_w128.o: $(SERV)/%.asm $(SERV)/serving_consts.inc $(SERV)/scheduler_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

$(ENG)/text_objs.o:
	$(MAKE) -C $(ENG) text_objs.o

$(PLAN)/plan_all.o:
	$(MAKE) -C $(PLAN) plan_all.o

test_serve: test_serve.c dsv41_serve.c dsv41_offload.c dsv41_serve.h $(SCHED_OBJS) $(ENG)/text_objs.o $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(PLAN)/plan_all.o
	$(CC) $(CFLAGS) -no-pie -o $@ test_serve.c dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(ENG)/fake_kfd.c \
	    $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) -lm -lpthread

test_early_end: test_early_end.c test_serve.c dsv41_serve.c dsv41_offload.c dsv41_serve.h $(SCHED_OBJS) $(ENG)/text_objs.o $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(PLAN)/plan_all.o
	$(CC) $(CFLAGS) -no-pie -o $@ test_early_end.c dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(ENG)/fake_kfd.c \
	    $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) -lm -lpthread

early-end-test: test_early_end p2/test_early_end
	./test_early_end $(LUT) $(EE_BLOBS)
	./p2/test_early_end $(LUT) $(EE_BLOBS)
	for m in warm0 warm16 dist; do ! EE_MUTATE=$$m ./test_early_end $(LUT) $(EE_BLOBS) > early_end_$$m.log 2>&1 && grep -q "FAIL" early_end_$$m.log || exit 1; echo "mutation $$m: caught PASS"; done
EE_BLOBS = ../big_build $(BLOBS)
# the same for the wide build (the c64 server)
p2/test_early_end: test_early_end.c test_serve.c dsv41_serve.c dsv41_offload.c dsv41_serve.h $(SCHED_OBJS) $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c p2/host_objs.o
	$(CC) $(CFLAGS) -DDSV41_DRAFT_MAX=170 -DDSV41_DRAFT_VERIFY_M=1024 -no-pie -o $@ test_early_end.c dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(ENG)/fake_kfd.c \
	    p2/host_objs.o $(SCHED_OBJS) -lm -lpthread
# scheduler test in both layouts of SchedReq (256 bytes with the frontier, 128 without), and the mixed fusion test
scheduler_stock_w128.o: $(SERV)/scheduler.asm $(SERV)/serving_consts.inc $(SERV)/scheduler_consts.inc
	$(NASM) $(NASM_INC) $(filter-out -DSCHED_REQ_FRONTIER,$(NASMFLAGS)) $< -o $@
test_sched_steps: $(SERV)/test_sched_steps.c $(SCHED_OBJS)
	$(CC) -O2 -std=c11 -Wall -Wextra -DSCHED_REQ_FRONTIER -no-pie -o $@ $< paged_kv_w128.o radix_tree_w128.o scheduler_w128.o
test_sched_steps_stock: $(SERV)/test_sched_steps.c scheduler_stock_w128.o $(SCHED_OBJS)
	$(CC) -O2 -std=c11 -Wall -Wextra -no-pie -o $@ $< paged_kv_w128.o radix_tree_w128.o scheduler_stock_w128.o
p2/test_fuse_rows: test_fuse_rows.c dsv41_serve.c dsv41_offload.c dsv41_serve.h $(SCHED_OBJS) $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c p2/host_objs.o
	$(CC) -O2 -std=c11 -Wall -Wextra -I. -I$(PLAN) -I$(ENG) -I$(ENG)/text -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR) -DDSV41_DRAFT_MAX=170 -DDSV41_DRAFT_VERIFY_M=1024 -no-pie -o $@ test_fuse_rows.c dsv41_serve.c dsv41_offload.c \
	    $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(ENG)/fake_kfd.c p2/host_objs.o $(SCHED_OBJS) -lm -lpthread
steps-test: test_sched_steps test_sched_steps_stock p2/test_fuse_rows
	./test_sched_steps
	./test_sched_steps_stock
	./p2/test_fuse_rows $(LUT) $(EE_BLOBS)
# prompt cache nodes for pools above 524,288 pages
test_radix_frontier: test_radix_frontier.c dsv41_serve.c dsv41_offload.c dsv41_serve.h $(SCHED_OBJS) $(ENG)/text_objs.o $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(PLAN)/plan_all.o
	$(CC) $(CFLAGS) -no-pie -o $@ $< dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_kvmem.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(ENG)/fake_kfd.c \
	    $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) -lm -lpthread
radix-test: test_radix_frontier
	./test_radix_frontier
.PHONY: early-end-test steps-test radix-test

http_epoll.o: $(SERV)/http_epoll.asm
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

test_offload: test_offload.c test_serve.c dsv41_serve.c dsv41_serve.h dsv41_offload.c dsv41_offload.h $(SCHED_OBJS) $(ENG)/text_objs.o $(PLAN)/plan_all.o
	$(CC) $(CFLAGS) -no-pie -o $@ test_offload.c dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c \
	    $(ENG)/fake_kfd.c $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) -lm -lpthread

test_http: $(ENG)/fake_kfd.c $(ENG)/fake_kfd.h test_http.c test_serve.c dsv41_http.c dsv41_http.h dsv41_serve.c dsv41_offload.c dsv41_serve.h $(SCHED_OBJS) http_epoll.o $(ENG)/text_objs.o $(PLAN)/plan_all.o
	$(CC) $(CFLAGS) -D_DEFAULT_SOURCE -no-pie -Wl,--wrap=dsv41_serve_iteration -o $@ test_http.c dsv41_http.c dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c \
	    $(ENG)/fake_kfd.c $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) http_epoll.o -lm -lpthread

# A log smaller than one run catches accumulation across polls.
test_http_asan: $(ENG)/fake_kfd.c $(ENG)/fake_kfd.h test_http.c test_serve.c dsv41_http.c dsv41_http.h dsv41_serve.c dsv41_offload.c dsv41_serve.h $(SCHED_OBJS) http_epoll.o $(ENG)/text_objs.o $(PLAN)/plan_all.o
	$(CC) $(CFLAGS) -D_DEFAULT_SOURCE -DFAKE_MAX_ENQ=16384 -no-pie -fsanitize=address,undefined -fno-omit-frame-pointer -Wl,--wrap=dsv41_serve_iteration -o $@ test_http.c dsv41_http.c dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c \
	    $(ENG)/fake_kfd.c $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) http_epoll.o -lm -lpthread

conf_test/cs_cli: conf_test/cs_cli.c dsv41_conf_sched.h
	$(CC) -O2 -Wall -Wextra -Werror -o $@ conf_test/cs_cli.c -lm

.PHONY: test $(PLAN)/plan_all.o $(ENG)/text_objs.o ../smoke/kfd_mgpu.o

# ---- server: E0 loader + engine + kvmem + serve + http
LDR = ../../loader
SRV_SRC = dsv41_server_main.c dsv41_http.c dsv41_serve.c dsv41_offload.c $(ENG)/dsv41_engine.c $(ENG)/dsv41_engine_text.c $(ENG)/dsv41_kvmem.c \
          ../offload/dsv41_kv_xfer.c ../offload/dsv41_restore_fit.c $(LDR)/dsv41_model_loader.c $(LDR)/gu_pack.c $(LDR)/dn_pack.c
SRV_DEPS = $(SRV_SRC) dsv41_http.h dsv41_serve.h $(LDR)/dsv41_model_loader.h $(LDR)/dense_plane_pack.h $(PLAN)/dsv41_ws_n32k4.h $(ENG)/dsv41_kvmem.h dsv41_weights.o \
           $(SCHED_OBJS) http_epoll.o $(ENG)/text_objs.o $(PLAN)/plan_all.o
SRV_FLAGS = $(CFLAGS) -D_DEFAULT_SOURCE -I. -I$(ENG) -I$(LDR) -I../offload -no-pie

dsv41_weights.o: ../../dsv41_weights.c ../../dsv41_weights.h ../../dsv41_consts.h
	$(CC) -O2 -std=c99 -Wall -Wextra -Werror -I../.. -c -o $@ $<

dsv41_server_dry: $(SRV_DEPS) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o
	$(CC) $(SRV_FLAGS) -DSV_DRY -o $@ $(SRV_SRC) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o -lstdc++ dsv41_weights.o $(ENG)/text_objs.o $(PLAN)/plan_all.o \
	    $(SCHED_OBJS) http_epoll.o -lm -lpthread

dsv41_server: $(SRV_DEPS) ../smoke/kfd_mgpu.o
	$(CC) $(SRV_FLAGS) -o $@ $(SRV_SRC) ../smoke/kfd_mgpu.o dsv41_weights.o $(ENG)/text_objs.o $(PLAN)/plan_all.o \
	    $(SCHED_OBJS) http_epoll.o -lm -lpthread

../smoke/kfd_mgpu.o: ../../../../runtime/kfd_mgpu.asm
	$(MAKE) -C ../smoke kfd_mgpu.o

# The server with the one-launch decode step (DSV41_STEP1=1, off by default; ../step1). Every allocation of the runtime goes
# through step1_mem.c, which keeps a filled tail behind each buffer. The weight packer needs AVX-512.
S1 = ../step1
S1_SRC = $(addprefix $(S1)/,step1_main.c step1_serve_bridge.c step1_gpu4.c step1_gpu4_elf.c step1_handoff.c step1_mem.c step1_wt_kernel.c step1_wt_kfd.c step1_hi_kernel.c step1_hi_kfd.c)
S1_FLAGS = $(SRV_FLAGS) -std=gnu11 -DDSV41_WITH_STEP1 -I$(S1) -fopenmp
S1_LINK = -lstdc++ -lm -lpthread -Wl,--wrap=kfd_mgpu_alloc_vram -Wl,--wrap=kfd_mgpu_alloc_vram_p2p -Wl,--wrap=kfd_mgpu_alloc_shared
$(S1)/build/pack_%.o: $(S1)/step1_%.c $(wildcard $(S1)/*.h)
	mkdir -p $(S1)/build
	$(CC) -O2 -std=gnu11 -march=x86-64-v4 -Wall -Wextra -Werror -fopenmp -I$(S1) -c -o $@ $<
S1_PACK = $(S1)/build/pack_pack.o $(S1)/build/pack_pack_tables.o
dsv41_server_step1: $(SRV_DEPS) $(S1_SRC) $(S1_PACK) ../smoke/kfd_mgpu.o
	$(CC) $(S1_FLAGS) -o $@ $(SRV_SRC) $(S1_SRC) $(S1_PACK) ../smoke/kfd_mgpu.o dsv41_weights.o $(ENG)/text_objs.o $(PLAN)/plan_all.o \
	    $(SCHED_OBJS) http_epoll.o $(S1_LINK)
dsv41_server_dry_step1: $(SRV_DEPS) $(S1_SRC) $(S1)/step1_standin.c $(S1_PACK) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o
	$(CC) $(S1_FLAGS) -DSV_DRY -o $@ $(SRV_SRC) $(S1_SRC) $(S1)/step1_standin.c $(S1_PACK) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o \
	    dsv41_weights.o $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) http_epoll.o $(S1_LINK)

# One model on 8 GPUs in two trays, one process a tray (../step1/step1_tp8.h). It starts only with --run-tp8-tray.
S8_SRC = $(S1_SRC) $(addprefix $(S1)/,step1_tp8.c step1_tp8_set.c step1_link.c)
S8_FLAGS = $(S1_FLAGS) -DSTEP1_TP=8
$(S1)/build/pack8_%.o: $(S1)/step1_%.c $(wildcard $(S1)/*.h)
	mkdir -p $(S1)/build
	$(CC) -O2 -std=gnu11 -march=x86-64-v4 -DSTEP1_TP=8 -Wall -Wextra -Werror -fopenmp -I$(S1) -c -o $@ $<
S8_PACK = $(S1)/build/pack8_pack.o $(S1)/build/pack8_pack_tables.o
dsv41_server_tp8: $(SRV_DEPS) $(S8_SRC) $(S1)/step1_fabric.c $(S8_PACK) $(wildcard $(S1)/*.h) ../smoke/kfd_mgpu.o
	$(CC) $(S8_FLAGS) -o $@ $(SRV_SRC) $(S8_SRC) $(S1)/step1_fabric.c $(S8_PACK) ../smoke/kfd_mgpu.o dsv41_weights.o $(ENG)/text_objs.o $(PLAN)/plan_all.o \
	    $(SCHED_OBJS) http_epoll.o $(S1_LINK)
dsv41_server_dry_tp8: $(SRV_DEPS) $(S8_SRC) $(S1)/step1_standin.c $(S1)/step1_fabric_shm.c $(S8_PACK) $(wildcard $(S1)/*.h) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o
	$(CC) $(S8_FLAGS) -DSV_DRY -o $@ $(SRV_SRC) $(S8_SRC) $(S1)/step1_standin.c $(S1)/step1_fabric_shm.c $(S8_PACK) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o \
	    dsv41_weights.o $(ENG)/text_objs.o $(PLAN)/plan_all.o $(SCHED_OBJS) http_epoll.o $(S1_LINK)

# CPU: the dry server on the real checkpoint headers (read only) + 4 concurrent streams (mock device)
DRY_BLOBS = ../big_build:../../hc/hc_build:../gemm_build:../opus_build:../c64_build:../../build:../../e24a/build:../../e24b/build:../../build/index:../../build/head
switch-test: dsv41_server_dry
	./test_switches.sh $(LUT)
server-dry-test: dsv41_server_dry
	./server_dry_test.sh $(DRY_BLOBS) $(LUT)

../offload/seg_copy_cpu.o:
	$(MAKE) -C ../offload seg_copy_cpu.o

# Wide DSpark decode (DSV41_WIDE_DECODE): the whole host path (plan, draft bind, text, engine, serve) built for
# up to 170 verify runs / 1024 verify rows per step. The B > 16 kernels are the _big blobs of ../big_build.
P2 = -DDSV41_DRAFT_MAX=170 -DDSV41_DRAFT_VERIFY_M=1024
P2_FREE = -O2 -std=c11 -Wall -Wextra -Werror -ffreestanding -fno-builtin $(P2) -I$(PLAN) -I$(E24A_INC) -I$(E24B) -I$(MOE_INC) -I$(FLASH_DIR)
P2_SRC = $(PLAN)/dsv41_step_plan.c $(PLAN)/dsv41_kargs.c $(FLASH_DIR)/dsv41_draft_bind.c $(FLASH_DIR)/dsv41_index.c \
         $(FLASH_DIR)/dsv41_index_plan.c $(FLASH_DIR)/dsv41_compression.c \
         $(ENG)/text/dsv41_text.c $(FLASH_DIR)/dsv41_advance.c $(FLASH_DIR)/dsv41_attention_rows.c $(E24B)/dsv41_engram_host.c
p2/host_objs.o: $(P2_SRC) $(wildcard $(PLAN)/*.inc $(PLAN)/*.h $(FLASH_DIR)/*.h) $(ENG)/text/dsv41_text.h
	mkdir -p p2
	for f in $(P2_SRC); do $(CC) $(P2_FREE) -c $$f -o p2/$$(basename $$f .c).o || exit 1; done
	ld -r $(addprefix p2/,$(notdir $(P2_SRC:.c=.o))) -o $@
dsv41_server_dry_p2: $(SRV_DEPS) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o p2/host_objs.o
	$(CC) $(SRV_FLAGS) $(P2) -DSV_DRY -o $@ $(SRV_SRC) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o -lstdc++ dsv41_weights.o p2/host_objs.o \
	    $(SCHED_OBJS) http_epoll.o -lm -lpthread
# the device server with wide decode available; without DSV41_WIDE_DECODE it groups steps like dsv41_server
dsv41_server_p2: $(SRV_DEPS) ../smoke/kfd_mgpu.o p2/host_objs.o
	$(CC) $(SRV_FLAGS) $(P2) -o $@ $(SRV_SRC) ../smoke/kfd_mgpu.o dsv41_weights.o p2/host_objs.o \
	    $(SCHED_OBJS) http_epoll.o -lm -lpthread
# mutants for server_dry_c512.sh: mid-prefill groups back at 16 runs, decode back at 96 rows, fused shared expert
# kept when the draft layers exceed its 96 rows
p2/dsv41_serve_mut16.c: dsv41_serve.c
	mkdir -p p2
	sed 's/k < s->vruns \&\& m + big/k < 16 \&\& m + big/' $< > $@
	grep -q 'k < 16 && m + big' $@
p2/dsv41_serve_cap96.c: dsv41_serve.c
	mkdir -p p2
	sed 's/^    sched_decode_cap = .*/    sched_decode_cap = SV_BUDGET;/' $< > $@
	grep -q 'sched_decode_cap = SV_BUDGET;' $@
p2/dsv41_engine_fuse.c: $(ENG)/dsv41_engine.c
	mkdir -p p2
	sed 's/const int over = .*/const int over = M > PL_MAX_M;/' $< > $@
	grep -q 'over = M > PL_MAX_M;' $@
P2_MUT = $(CC) $(SRV_FLAGS) $(P2) -DSV_DRY -o $@ $(1) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o -lstdc++ dsv41_weights.o p2/host_objs.o \
	    $(SCHED_OBJS) http_epoll.o -lm -lpthread
p2/dry_p2_mut16 p2/dry_p2_cap96: p2/dry_p2_%: p2/dsv41_serve_%.c $(SRV_DEPS) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o p2/host_objs.o
	$(call P2_MUT,$(subst dsv41_serve.c,$<,$(SRV_SRC)))
p2/dry_p2_fuse: p2/dsv41_engine_fuse.c $(SRV_DEPS) $(ENG)/fake_kfd.c ../offload/seg_copy_cpu.o p2/host_objs.o
	$(call P2_MUT,$(subst $(ENG)/dsv41_engine.c,$<,$(SRV_SRC)))
conf_test/cs_cli_wide: conf_test/cs_cli.c dsv41_conf_sched.h
	$(CC) -O2 -Wall -Wextra -Werror -DCS_MAX_R=170 -o $@ conf_test/cs_cli.c -lm
p2/test_wide_plan: $(PLAN)/test_wide_plan.c p2/host_objs.o
	$(CC) $(CFLAGS) $(P2) -o $@ $^ -lm
server-dry-test-p2: dsv41_server_dry_p2 p2/test_wide_plan
	./p2/test_wide_plan
	bash ./server_dry_p2.sh $(DRY_BLOBS) $(LUT)
server-dry-test-c64: dsv41_server_dry_p2
	bash ./server_dry_c64.sh $(DRY_BLOBS) $(LUT)
server-dry-test-c64-exit: dsv41_server_dry_p2
	bash ./server_dry_c64_exit.sh $(DRY_BLOBS) $(LUT)
server-dry-test-c512: dsv41_server_dry dsv41_server_dry_p2 p2/dry_p2_mut16 p2/dry_p2_cap96 p2/dry_p2_fuse
	bash ./server_dry_c512.sh $(DRY_BLOBS) $(LUT)
