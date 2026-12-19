ROOT := ..
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/
NASM      ?= nasm
CC        ?= gcc
SPX_TP4   ?= 0
EXTRA_NASM :=
ifeq ($(SPX_TP4),1)
EXTRA_NASM += -DMS_SPX_TP4
ifeq ($(CB_H1),1)
EXTRA_NASM += -DCB_H1
endif
endif
NASMFLAGS := -f elf64 -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -I. $(EXTRA_NASM)
CFLAGS    := -O2 -Wall -Wextra -Werror -std=c11

CORE_OBJS := http_epoll.o paged_kv.o radix_tree.o scheduler.o
LIB_OBJS  := $(CORE_OBJS) plasm_serve.o
TEST_OBJS := paged_kv.o radix_tree.o
SCHED_TEST_OBJS := paged_kv.o radix_tree.o scheduler.o
TARGET    := test_serving_phase1
EVICT_TEST := test_scheduler_evict
PREEMPT_TEST := test_scheduler_preempt
SWA_COMMIT_TEST := test_scheduler_swa_commit
SWA_PRESSURE_TEST := test_scheduler_swa_pressure

.PHONY: all objs test verify-zero-libc clean

all: $(LIB_OBJS) $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_COMMIT_TEST) $(SWA_PRESSURE_TEST)

objs: $(LIB_OBJS)

http_epoll.o: http_epoll.asm
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

paged_kv.o: paged_kv.asm serving_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

radix_tree.o: radix_tree.asm serving_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

scheduler.o: scheduler.asm scheduler_consts.inc serving_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) $< -o $@

plasm_serve.o: plasm_serve.c plasm_serve.h
	$(CC) $(CFLAGS) -c $< -o $@

$(TARGET): test_serving_phase1.c $(TEST_OBJS)
	$(CC) $(CFLAGS) $< $(TEST_OBJS) -o $@

$(EVICT_TEST): test_scheduler_evict.c $(SCHED_TEST_OBJS)
	$(CC) $(CFLAGS) $< $(SCHED_TEST_OBJS) -o $@

$(PREEMPT_TEST): test_scheduler_preempt.c $(SCHED_TEST_OBJS)
	$(CC) $(CFLAGS) $< $(SCHED_TEST_OBJS) -o $@

$(SWA_COMMIT_TEST): test_scheduler_swa_commit.c $(SCHED_TEST_OBJS)
	$(CC) $(CFLAGS) $< $(SCHED_TEST_OBJS) -o $@

paged_kv_w128.o: paged_kv.asm serving_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) -DKV_SWA_WINDOW_DEFAULT=128 -DKV_SWA_MAX_PAGES_DEFAULT=8 $< -o $@

radix_tree_w128.o: radix_tree.asm serving_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) -DKV_SWA_WINDOW_DEFAULT=128 -DKV_SWA_MAX_PAGES_DEFAULT=8 $< -o $@

scheduler_pressure_w128.o: scheduler.asm scheduler_consts.inc serving_consts.inc
	$(NASM) $(NASM_INC) $(NASMFLAGS) -DKV_SWA_WINDOW_DEFAULT=128 -DKV_SWA_MAX_PAGES_DEFAULT=8 $< -o $@

$(SWA_PRESSURE_TEST): test_scheduler_swa_pressure.c paged_kv_w128.o radix_tree_w128.o scheduler_pressure_w128.o
	$(CC) $(CFLAGS) $^ -o $@

test: $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_COMMIT_TEST) $(SWA_PRESSURE_TEST)
	./$(TARGET)
	./$(EVICT_TEST)
	./$(PREEMPT_TEST)
	./$(SWA_COMMIT_TEST)
	./$(SWA_PRESSURE_TEST)

verify-zero-libc: $(CORE_OBJS)
	@for f in $(CORE_OBJS); do \
		ext=$$(nm -u "$$f" | awk '{print $$2}' | grep -Ev '^(kv_|radix_|sched_|plasm_)' || true); \
		if [ -n "$$ext" ]; then \
			echo "ERROR: $$f has unexpected external symbols: $$ext"; \
			exit 1; \
		fi; \
	done
	@echo "ZERO_LIBC_OK: $(CORE_OBJS)"

clean:
	rm -f $(LIB_OBJS) $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_COMMIT_TEST) $(SWA_PRESSURE_TEST) paged_kv_w128.o radix_tree_w128.o scheduler_pressure_w128.o
