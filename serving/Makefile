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
PYTHON    ?= python3

CORE_OBJS := http_epoll.o paged_kv.o radix_tree.o scheduler.o
LIB_OBJS  := $(CORE_OBJS) plasm_serve.o
TEST_OBJS := paged_kv.o radix_tree.o
SCHED_TEST_OBJS := paged_kv.o radix_tree.o scheduler.o
TOOL_OBJS := tool_call.o qwen4_tokenizer.o
TOOL_LIB  := libplasm_tool_call.so
SERVE_BIN := plasm_openai_serve
TOOL_TEST := test_tool_call
TARGET    := test_serving_phase1
EVICT_TEST := test_scheduler_evict
PREEMPT_TEST := test_scheduler_preempt
SWA_COMMIT_TEST := test_scheduler_swa_commit

.PHONY: all objs test verify-zero-libc clean

all: $(LIB_OBJS) $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_COMMIT_TEST) $(TOOL_OBJS) $(TOOL_LIB) $(SERVE_BIN) \
     $(TOOL_TEST)

objs: $(LIB_OBJS) $(TOOL_OBJS)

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

# Tool calling + reasoning (tool_call.c) and the GGUF / Qwen4 BPE tokenizer (qwen4_tokenizer.c): libc only.
tool_call.o: tool_call.c tool_call.h
	$(CC) $(CFLAGS) -c $< -o $@

qwen4_tokenizer.o: qwen4_tokenizer.c qwen4_tokenizer.h qwen4_ucls.h tool_call.h
	$(CC) $(CFLAGS) -c $< -o $@

# ctypes library for openai_proxy.py
$(TOOL_LIB): tool_call.c tool_call.h
	$(CC) $(CFLAGS) -fPIC -shared $< -o $@

plasm_openai_serve.o: plasm_openai_serve.c tool_call.h qwen4_tokenizer.h
	$(CC) $(CFLAGS) -c $< -o $@

# Native OpenAI-compatible HTTP/1.1 + SSE front: sockets and epoll go through http_epoll.o (raw syscalls).
$(SERVE_BIN): plasm_openai_serve.o http_epoll.o $(TOOL_OBJS)
	$(CC) $(CFLAGS) $^ -o $@

$(TOOL_TEST): test_tool_call.c $(TOOL_OBJS)
	$(CC) $(CFLAGS) $< $(TOOL_OBJS) -o $@

$(TARGET): test_serving_phase1.c $(TEST_OBJS)
	$(CC) $(CFLAGS) $< $(TEST_OBJS) -o $@

$(EVICT_TEST): test_scheduler_evict.c $(SCHED_TEST_OBJS)
	$(CC) $(CFLAGS) $< $(SCHED_TEST_OBJS) -o $@

$(PREEMPT_TEST): test_scheduler_preempt.c $(SCHED_TEST_OBJS)
	$(CC) $(CFLAGS) $< $(SCHED_TEST_OBJS) -o $@

$(SWA_COMMIT_TEST): test_scheduler_swa_commit.c $(SCHED_TEST_OBJS)
	$(CC) $(CFLAGS) $< $(SCHED_TEST_OBJS) -o $@

test: $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_COMMIT_TEST) $(TOOL_TEST) $(TOOL_LIB) $(SERVE_BIN)
	./$(TARGET)
	./$(EVICT_TEST)
	./$(PREEMPT_TEST)
	./$(SWA_COMMIT_TEST)
	./$(TOOL_TEST)
	$(PYTHON) -I gen_qwen4_ucls.py --check
	$(PYTHON) -I test_tool_call_cpu.py

# Allowed libc imports of the C tool-calling objects: memory, strings, formatting, file mapping (tokenizer).
TOOL_LIBC := (malloc|calloc|realloc|free|abort|mem(chr|cmp|cpy|move|set)|str(cmp|len|ncmp|stc)|snprintf|vsnprintf|fwrite|stderr|qsort|open|open64|close|fstat|fstat64|stat|stat64|mmap|mmap64|munmap|opendir|readdir|readdir64|closedir|strstr|__[a-z_0-9]*_chk|__stack_chk_fail|__errno_location)
# The native front must not reach the network through libc: sockets and epoll are http_epoll.o's raw syscalls.
SERVE_NO_LIBC := (socket|bind|listen|accept|accept4|connect|epoll_create|epoll_create1|epoll_ctl|epoll_wait|epoll_pwait|send|sendto|sendmsg|recv|recvfrom|recvmsg|read|write|setsockopt|getsockname|poll|select)

verify-zero-libc: $(CORE_OBJS) $(TOOL_OBJS) plasm_openai_serve.o
	@for f in $(CORE_OBJS); do \
		ext=$$(nm -u "$$f" | awk '{print $$2}' | grep -Ev '^(kv_|radix_|sched_|plasm_)' || true); \
		if [ -n "$$ext" ]; then \
			echo "ERROR: $$f has unexpected external symbols: $$ext"; \
			exit 1; \
		fi; \
	done
	@echo "ZERO_LIBC_OK: $(CORE_OBJS)"
	@for f in $(TOOL_OBJS); do \
		ext=$$(nm -u "$$f" | awk '{print $$2}' | grep -Ev '^($(TOOL_LIBC)|plasm_.*)$$' || true); \
		if [ -n "$$ext" ]; then \
			echo "ERROR: $$f imports more than the allowed libc subset: $$ext"; \
			exit 1; \
		fi; \
	done
	@ext=$$(nm -u plasm_openai_serve.o | awk '{print $$2}' | grep -Ex '$(SERVE_NO_LIBC)' || true); \
	if [ -n "$$ext" ]; then \
		echo "ERROR: plasm_openai_serve.o calls libc network / IO entry points: $$ext"; \
		exit 1; \
	fi
	@echo "LIBC_SUBSET_OK: $(TOOL_OBJS) plasm_openai_serve.o (network IO via http_epoll.o)"

clean:
	rm -f $(LIB_OBJS) $(TARGET) $(EVICT_TEST) $(PREEMPT_TEST) $(SWA_COMMIT_TEST) $(TOOL_OBJS) $(TOOL_LIB) \
		$(SERVE_BIN) plasm_openai_serve.o $(TOOL_TEST)
