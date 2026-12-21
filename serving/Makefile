ROOT := ..
NASM_INC := -I$(ROOT)/toolchain/isa/ -I$(ROOT)/tools/prof/ -I$(ROOT)/serving/
NASM      ?= nasm
CC        ?= gcc
SPX_TP4   ?= 0
EXTRA_NASM :=
ifeq ($(SPX_TP4),1)
EXTRA_NASM += -DMS_SPX_TP4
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
SWA_MATCH_TEST := test_radix_swa_match
STALL_TEST := test_http_write_stall

.PHONY: all objs test verify-zero-libc clean test-tier

# Host-DRAM KV tier (PLASM_KV_HOST_TIER): separate objects in tier_build/ so the
# default (flag-off, Muse) objects above are never affected.
TIER_DIR  := tier_build
TIER_NASM := $(NASMFLAGS) -DPLASM_KV_HOST_TIER
TIER_OBJS := $(TIER_DIR)/paged_kv.o $(TIER_DIR)/radix_tree.o $(TIER_DIR)/scheduler.o

all: $(LIB_OBJS) $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_MATCH_TEST) $(STALL_TEST)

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

$(SWA_MATCH_TEST): test_radix_swa_match.c $(SCHED_TEST_OBJS)
	$(CC) $(CFLAGS) -DWIN=2048u $< $(SCHED_TEST_OBJS) -o $@

$(STALL_TEST): test_http_write_stall.c http_epoll.o
	$(CC) $(CFLAGS) $< http_epoll.o -lpthread -o $@

test: $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_MATCH_TEST) $(STALL_TEST)
	./$(TARGET)
	./$(EVICT_TEST)
	./$(PREEMPT_TEST)
	./$(SWA_MATCH_TEST)
	./$(STALL_TEST)

verify-zero-libc: $(CORE_OBJS)
	@for f in $(CORE_OBJS); do \
		ext=$$(nm -u "$$f" | awk '{print $$2}' | grep -Ev '^(kv_|radix_|sched_|plasm_)' || true); \
		if [ -n "$$ext" ]; then \
			echo "ERROR: $$f has unexpected external symbols: $$ext"; \
			exit 1; \
		fi; \
	done
	@echo "ZERO_LIBC_OK: $(CORE_OBJS)"

$(TIER_DIR):
	mkdir -p $@

$(TIER_OBJS): $(TIER_DIR)/%.o: %.asm serving_consts.inc scheduler_consts.inc | $(TIER_DIR)
	$(NASM) $(NASM_INC) $(TIER_NASM) $< -o $@

$(TIER_DIR)/test_kv_host_tier: test_kv_host_tier.c $(TIER_OBJS)
	$(CC) $(CFLAGS) $< $(TIER_OBJS) -o $@

# Existing suites relinked against the tier objects (tier detached => must pass unchanged).
$(TIER_DIR)/$(TARGET): test_serving_phase1.c $(TIER_DIR)/paged_kv.o $(TIER_DIR)/radix_tree.o
	$(CC) $(CFLAGS) $< $(TIER_DIR)/paged_kv.o $(TIER_DIR)/radix_tree.o -o $@
$(TIER_DIR)/$(EVICT_TEST): test_scheduler_evict.c $(TIER_OBJS)
	$(CC) $(CFLAGS) $< $(TIER_OBJS) -o $@
$(TIER_DIR)/$(PREEMPT_TEST): test_scheduler_preempt.c $(TIER_OBJS)
	$(CC) $(CFLAGS) $< $(TIER_OBJS) -o $@

# Ergo-configured variant (TP4 scheduler sizes, SWA window 512): tier test only.
TIER_E_DIR  := tier_build_ergo
TIER_E_OBJS := $(TIER_E_DIR)/paged_kv.o $(TIER_E_DIR)/radix_tree.o $(TIER_E_DIR)/scheduler.o
$(TIER_E_DIR):
	mkdir -p $@
$(TIER_E_OBJS): $(TIER_E_DIR)/%.o: %.asm serving_consts.inc scheduler_consts.inc | $(TIER_E_DIR)
	$(NASM) $(NASM_INC) $(TIER_NASM) -DMS_SPX_TP4 -DKV_SWA_WINDOW_DEFAULT=512 $< -o $@
$(TIER_E_DIR)/test_kv_host_tier: test_kv_host_tier.c $(TIER_E_OBJS)
	$(CC) $(CFLAGS) -DE_SWA_WIN=512u $< $(TIER_E_OBJS) -o $@

test-tier: $(TIER_E_DIR)/test_kv_host_tier $(TIER_DIR)/test_kv_host_tier $(TIER_DIR)/$(TARGET) $(TIER_DIR)/$(EVICT_TEST) $(TIER_DIR)/$(PREEMPT_TEST)
	./$(TIER_DIR)/test_kv_host_tier
	./$(TIER_E_DIR)/test_kv_host_tier
	./$(TIER_DIR)/$(TARGET)
	./$(TIER_DIR)/$(EVICT_TEST)
	./$(TIER_DIR)/$(PREEMPT_TEST)

clean:
	rm -f $(LIB_OBJS) $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST)
	rm -rf $(TIER_DIR) $(TIER_E_DIR)
