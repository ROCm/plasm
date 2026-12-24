# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# DSv4.1-Flash host stack: step planner, kernarg builders, executor, KV offload backend, serving core and
# server (dsv41_server), plus the MXFP8 GEMM, sparse MLA attention and _big kernel variants it launches.
# CPU only except the `gpu` targets of the sub-directories.
#   make blobs  every served blob this tree and its dependencies (MoE, E2-4a/b, index, heads, hc) provide
#   make test   CPU suites (planner, builders, executor, offload, serving core) and dry checks
#   make server dsv41_server (needs blobs at run time: see BLOB_DIRS)
#   make server-step1 the server with the one-launch decode step, and its nine code objects (step1/)
NASM  ?= nasm
export NASM
FLASH := ..
BLOB_DIRS := ../hc/hc_build:big_build:gemm_build:opus_build:$(FLASH)/build:$(FLASH)/e24a/build:$(FLASH)/e24b/build:$(FLASH)/build/index:$(FLASH)/build/head

.PHONY: blobs deps own test server server-step1 lut
blobs: deps own

# kernels from the other dsv41_flash directories (MoE + loader, persistent MoE, E2-4a/b, index, MQA indexer +
# indexer top-k, heads, hc)
deps:
	$(MAKE) -C $(FLASH) kernels NASM_216=$(NASM) NASM_301=$(NASM)
	$(MAKE) -C $(FLASH)/e24a kernels NASM_216=$(NASM)
	$(MAKE) -C $(FLASH)/e24b kernels NASM_216=$(NASM)
	cd $(FLASH) && $(MAKE) -f Index.mk index select select-pack select1 select96 query query-weights index-key NASM=$(NASM)
	cd $(FLASH) && $(MAKE) -f Ksp.mk ksp NASM=$(NASM)
	cd $(FLASH) && $(MAKE) -f MqaIndexer.mk mqa-indexer indexer-topk NASM=$(NASM)
	cd $(FLASH) && $(MAKE) -f Head.mk head seed-head head64 head96 head-wide draft-loop NASM=$(NASM)
	$(MAKE) -C ../hc/hc_test blobs NASM=$(NASM)

# this tree: GEMM and attention from the committed asm, the offload copy kernel, the _big variants
GEMM_ASM := $(wildcard gemm_build/k_*.asm) $(wildcard opus_build/k_*.asm)
own: $(GEMM_ASM:.asm=.bin) gemm_build/k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2_4k.bin
	$(MAKE) -C offload blob NASM=$(NASM)
	NASM=$(NASM) sh big_build/build.sh
# the 2,048-row build: the same code with the row limit 4096 (gemm_src/dsv41_gemm_mxfp8_wob_128x160.cu: a.M > 1024)
gemm_build/k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2_4k.bin: gemm_build/k_dsv41_gemm_mxfp8_wob_m128n160_k256_c4x2.asm
	sed 's/dd 0xbf02ff2e, 0x00000400 /dd 0xbf02ff2e, 0x00001000 /' $< > $(@:.bin=.gen)
	test "$$(diff $< $(@:.bin=.gen) | grep -c '^>')" = 1
	$(NASM) -f bin -Igemm_build/ $(@:.bin=.gen) -o $@
%.bin: %.asm
	$(NASM) -f bin $< -o $@

# Engram n-gram LUT from the checkpoint tokenizer: make lut MODEL=<checkpoint dir>
lut: loader/engram_lut.u32
loader/engram_lut.u32: loader/make_engram_lut.py
	@test -n "$(MODEL)" || { echo "make lut MODEL=<checkpoint dir>"; false; }
	python3 -B loader/make_engram_lut.py "$(MODEL)/tokenizer.json" $@

test:
	$(MAKE) -C plan test
	$(MAKE) -C $(FLASH)/loader test-pack
	cd $(FLASH) && $(MAKE) -f Index.mk plan-check compression-check select-pack-check select-wide-check NASM=$(NASM)
	$(MAKE) -C offload test NASM=$(NASM)
	$(MAKE) -C engine test test-select-pack
	$(MAKE) -C serve test
	$(MAKE) -C step1 test
	$(MAKE) -C ../hc/hc_test libhcseam_cpu.so libarpush_cpu.so
	$(MAKE) -C gemm_test cpu isa-check
	$(MAKE) -C big_build test NASM=$(NASM)

server:
	$(MAKE) -C serve dsv41_server NASM=$(NASM)
server-step1:
	$(MAKE) -C step1
	$(MAKE) -C serve dsv41_server_step1 NASM=$(NASM)
