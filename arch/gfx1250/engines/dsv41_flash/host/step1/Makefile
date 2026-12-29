# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# One-launch decode step (DSV41_STEP1): kernels, object set, CPU checks. The server targets are in ../serve/Makefile.
#   make          the ten code objects and build/step1.sha256, the file for DSV41_STEP1_SET
#   make tp8      the eight-rank objects, check-tp8, build/tp8.registry and build/tp8.set
#   make check    properties of the objects and the normalized hashes of their loaded bytes
#   make test     check + unit tests of the bridge and the synthetic acceptance (CPU only)
#   make dry-test the dry server with a stand-in GPU (needs the blobs of ../ and the checkpoint headers)
CC       ?= cc
LLVM_BIN ?= /opt/rocm/llvm/bin
# ROCm 7.2's assembler does not know all 16-bit instructions of the target: H32_MC names a newer llvm-mc, as in ../../Index.mk.
H32_MC   ?= $(LLVM_BIN)/llvm-mc
ASM = $(H32_MC) -triple=amdgcn-amd-amdhsa -mcpu=gfx1250 --amdhsa-code-object-version=6 -filetype=obj
LINK = $(LLVM_BIN)/clang -target amdgcn-amd-amdhsa -mcpu=gfx1250 -mcode-object-version=6 -fno-rtlib-add-rpath
RANKS = 0 1 2 3
OBJS = $(foreach r,$(RANKS),build/r$(r)_target.co build/r$(r)_draft.co) build/wt_copy.co build/hi_copy.co
FLASH = ../..
INC = -I. -I../serve -I../plan -I../engine -I../offload -I$(FLASH)/e24a -I$(FLASH)/e24b -I$(FLASH)/kernels -I$(FLASH)/loader -I$(FLASH)
CFLAGS = -O2 -std=gnu11 -Wall -Wextra -Werror -D_DEFAULT_SOURCE -DDSV41_WITH_STEP1 $(INC)

all: build/step1.sha256
build:
	mkdir -p $@
build/r%_target.co: kernels/k_dsv41_step1_target.s | build
	$(ASM) --defsym RANK=$* $< -o $(@:.co=.o)
	$(LINK) $(@:.co=.o) -o $@
build/r%_draft.co: kernels/k_dsv41_step1_draft.s | build
	$(ASM) --defsym RANK=$* $< -o $(@:.co=.o)
	$(LINK) $(@:.co=.o) -o $@
build/%_copy.co: kernels/k_dsv41_step1_%_copy.s | build
	$(ASM) $< -o $(@:.co=.o)
	$(LINK) $(@:.co=.o) -o $@
# role, SHA-256, path beside this file; the copy at the hand-over is optional and has its own switches (step1_main.h)
build/step1.sha256: $(OBJS)
	for f in $(notdir $(basename $(filter-out %/hi_copy.co,$(OBJS)))); do echo "$$f $$(sha256sum build/$$f.co | cut -d' ' -f1) $$f.co"; done > $@

check: $(OBJS)
	python3 -I check_step1.py loaded.sha256 $(OBJS)

build/test_step1_bridge: test_step1_bridge.c step1_serve_bridge.c step1_handoff.c step1_wt_kernel.c step1_hi_kernel.c $(wildcard *.h) | build
	$(CC) $(CFLAGS) -o $@ $(filter %.c,$^) -lm
build/test_step1_bridge_tp8: test_step1_bridge.c step1_serve_bridge.c step1_handoff.c step1_wt_kernel.c step1_hi_kernel.c $(wildcard *.h) | build
	$(CC) $(CFLAGS) -DSTEP1_TP=8 -o $@ $(filter %.c,$^) -lm
build/test_step1_synth: test_step1_synth.c ../serve/dsv41_serve.c step1_serve_bridge.c step1_hi_kernel.c $(wildcard *.h) ../serve/dsv41_serve.h | build
	$(CC) $(CFLAGS) -ffunction-sections -fdata-sections -Wl,--gc-sections -o $@ $(filter %.c,$^) -lm
GPU4_SRC = step1_gpu4_elf.c step1_wt_kfd.c step1_wt_kernel.c step1_hi_kfd.c step1_hi_kernel.c step1_mem.c step1_serve_bridge.c step1_handoff.c
build/test_stop_host_guards: test_stop_host_guards.c step1_gpu4.c $(GPU4_SRC) $(wildcard *.h) | build
	$(CC) $(CFLAGS) -DSTEP1_TP=8 -fopenmp -Wno-unused-function -ffunction-sections -fdata-sections -Wl,--gc-sections -o $@ $< $(GPU4_SRC) -lm -lpthread
test: check build/test_step1_bridge build/test_step1_bridge_tp8 build/test_step1_synth build/test_stop_host_guards
	./build/test_step1_bridge
	./build/test_step1_bridge_tp8
	./build/test_step1_synth
	./build/test_stop_host_guards

dry-test: build/step1.sha256
	$(MAKE) -C ../serve dsv41_server_dry_step1
	bash ./dry_test.sh

.PHONY: all check test dry-test

TP8_RANKS = 0 1 2 3 4 5 6 7
TP8_OBJS = $(foreach r,$(TP8_RANKS),build/tp8_r$(r)_target.co build/tp8_r$(r)_draft.co) build/wt_copy.co build/hi_copy.co

build/tp8_r%_target.co: kernels/k_dsv41_step1_tp8_target.s | build
	$(ASM) --defsym RANK=$* $< -o $(@:.co=.o)
	$(LINK) $(@:.co=.o) -o $@
build/tp8_r%_draft.co: kernels/k_dsv41_step1_tp8_draft.s | build
	$(ASM) --defsym RANK=$* $< -o $(@:.co=.o)
	$(LINK) $(@:.co=.o) -o $@
check-tp8: $(TP8_OBJS)
	python3 -I check_step1.py loaded_tp8.sha256 $(TP8_OBJS)
.PHONY: check-tp8

# Check normalized loads before recording the file hashes for the server.
# Both trays take the same set and registry. See step1_tp8_set.h.
tp8: check-tp8
	@set -eu; cd build; \
	{ echo 'target_weights tile16'; echo 'draft_weights tile16'; \
	  for r in $(TP8_RANKS); do for part in target draft; do \
	    role=r$${r}_$$part; file=tp8_$$role.co; h=$$(sha256sum "$$file"); \
	    echo "$$role $${h%% *} $$file"; \
	  done; done; \
	  for role in wt_copy hi_copy; do h=$$(sha256sum "$$role.co"); echo "$$role $${h%% *} $$role.co"; done; \
	} > tp8.set.tmp; \
	awk '/^r[0-7]_/ {split($$1,a,"_"); print $$2,a[2],substr(a[1],2),$$3}' tp8.set.tmp > tp8.registry.tmp; \
	h=$$(sha256sum tp8.registry.tmp); echo "registry $${h%% *} tp8.registry" >> tp8.set.tmp; \
	mv tp8.registry.tmp tp8.registry; mv tp8.set.tmp tp8.set
.PHONY: tp8
