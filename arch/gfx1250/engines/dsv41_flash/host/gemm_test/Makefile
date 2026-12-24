# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# GPU check of the DSv4.1 small-M MXFP8 GEMM (needs the GPU window to run).
PLASM ?= ../../../../../..
NASM  ?= nasm
CC    ?= cc
RT     = $(PLASM)/arch/gfx1250/runtime
NASM_INC = -I$(RT)/ -I$(PLASM)/arch/gfx1250/tools/ -I$(PLASM)/tools/prof/
BLOBS  = ../gemm_build

all: test_gemm_gpu cases/qkv_a_m6.bin

kfd_mgpu.o: $(RT)/kfd_mgpu.asm
	$(NASM) $(NASM_INC) -f elf64 $< -o $@

test_gemm_gpu: test_gemm_gpu.c gemm_epi_cpu.c ../gemm_src/dsv41_gemm_epi.h kfd_mgpu.o
	$(CC) -O2 -std=c11 -Wall -Wextra -Werror -Wno-unused-function -no-pie -o $@ test_gemm_gpu.c kfd_mgpu.o -lm

# CPU check of the fused epilogues
cpu: libgemmepi_cpu.so
	$(MAKE) -C ../../hc/hc_test libhcseam_cpu.so   # test_gemm_epi imports test_hc_seam, which loads it
	python3 -I test_gemm_epi.py

libgemmepi_cpu.so: gemm_epi_cpu.c ../gemm_src/dsv41_gemm_epi.h
	$(CC) -O2 -std=c11 -Wall -Wextra -Werror -Wno-unused-function -shared -fPIC -o $@ $< -lm

# CPU model of the single-launch MoE kernel against the scalar references of the separate kernels: M E mode [fault] [slow]
HIPCLANG ?= /opt/rocm/llvm/bin/clang++
MOE = ../../kernels
moe_mono_ref.o: $(MOE)/dsv41_moe_dispatch.c
	$(CC) -std=c11 -O3 -march=native -c -I$(MOE) -o $@ $<
moe_mono_cpu: moe_mono_cpu.cpp moe_mono_ref.o ../gemm_src/dsv41_moe_mono_m16.cpp ../gemm_src/dsv41_moe_mono_abi.h ../gemm_src/mm_cpu.h
	$(HIPCLANG) -std=c++20 -O2 -march=native -ffp-contract=off -Wno-pragma-once-outside-header -I../gemm_src -I$(MOE) $< moe_mono_ref.o -lpthread -lm -o $@
moe-mono-cpu: moe_mono_cpu
	set -e; for c in "1 384 0" "2 384 0" "5 384 0" "7 384 0" "12 384 0" "16 384 0" "16 384 1" "6 384 2" "6 384 3" "6 384 4" "16 384 5" "6 384 4 1" "6 384 4 2" "6 384 4 3" "6 384 4 4" "6 384 4 5" "6 384 4 6" "12 384 0 0 1"; do \
	    ./moe_mono_cpu $$c; done

cases/qkv_a_m6.bin: gen_gemm_case.py
	mkdir -p cases && python3 -I gen_gemm_case.py cases --emulate

dry: all
	./test_gemm_gpu $(BLOBS) cases/*.bin --dry
	./test_gemm_gpu ../gemm_build cases/*.bin cases_mgrid/*.bin --mgrid --dry

# GPU window only.
gpu: all
	./test_gemm_gpu $(BLOBS) cases/*.bin --bench 200

# GPU window only, after the bring-up: the row-slab build (M > 96) on all fixtures. cases_mgrid/ holds the
# M > 96 fixtures; test_gemm_gpu refuses them without --mgrid, so `gpu` (old blobs) never launches them.
gpu-mgrid: all
	./test_gemm_gpu ../gemm_build cases/*.bin cases_mgrid/*.bin --mgrid --bench 50

# ISA rule: scaled WMMA scale operands come from VGPRs (an SGPR scaleA corrupts results without a fault).
# GEMM_ASM: the asm to check (default gemm_build: the fixed build = the GPU-verified served blobs).
GEMM_ASM ?= ../gemm_build
isa-check:
	python3 -I ../gemm_src/check_wmma_scale_vgpr.py $(GEMM_ASM)/k_dsv41_gemm_mxfp8_*.asm

clean:
	rm -f test_gemm_gpu kfd_mgpu.o moe_mono_cpu moe_mono_ref.o
.PHONY: all cpu moe-mono-cpu dry gpu gpu-mgrid isa-check clean
