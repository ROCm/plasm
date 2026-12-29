# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Plasm top-level build. Nothing here needs a GPU.
#
#   make verify     build the architecture targets below and run their selected ISA and ELF checks.
#                   See docs/VERIFICATION.md for the separate builds and device requirements.
#   make test-cpu   the tests that run on the CPU (includes the kernel hot-swap host code, Linux and
#                   bare metal, against a device model: docs/HOTSWAP.md)
#   make check-formal   Lean proofs and CPU replay (docs/VERIFICATION.md)
#   make gfx1151    gfx1151 port: translate the gfx1201 kernels, build the native gfx1151 kernels and the qwen4
#                   serve engine with chunked prefill (arch/gfx1151/README.md; ROCm LLVM >= 20; some kernels do
#                   not round-trip with newer LLVM)
#   make gfx1100    RDNA3 port (gfx1100, gfx1101, gfx1102): translate the gfx1201 kernels and build the
#                   qwen4 engine
#   make gfx1103    RDNA3 APU port (gfx1103, Radeon 760M/780M class): same as gfx1100, assembled
#                   and verified for gfx1103, runtime and sizing for a 12-CU APU with GTT memory
#   make clean
#
# Needs NASM >= 3.0 (baremetal), GNU binutils, gcc >= 14 (baremetal: -march=znver5), python3 with
# numpy, and ROCm LLVM (llvm-mc, llvm-objdump, ld.lld) in $(LLVM) for gfx950, gfx1100, gfx1103, gfx1151 and
# gfx1250. The gfx1250 verifier also needs a decoder newer than ROCm 7.2.
# Pass OBJDUMP=/path/to/llvm-objdump from LLVM 23.1.8 or 24.

.DEFAULT_GOAL := all
LLVM ?= /opt/rocm/llvm/bin
export LLVM
# some gfx950 builds call llvm-mc / llvm-objdump by name
export PATH := $(PATH):$(LLVM)
OBJDUMP := $(LLVM)/llvm-objdump

# Extended verification also needs LLVM_NEXT and DSV41_MODEL. Each group
# builds a fresh copy of tracked files. The ordinary assembly build is independent.
.PHONY: verify-matrix verify-dsv41-host
verify-matrix:
	python3 -I -B toolchain/verify/matrix.py

verify-dsv41-host:
	python3 -I -B toolchain/verify/matrix.py --group dsv41

G1201 := arch/gfx1201
G1030 := arch/gfx1030
G1250 := arch/gfx1250
G1151 := arch/gfx1151
G1100 := arch/gfx1100
G1103 := arch/gfx1103
G950  := arch/gfx950
G942  := arch/gfx942
G90A  := arch/gfx90a

TARGET ?=
ifneq ($(TARGET),)
G1250_ARCH := $(TARGET)
else
G1250_ARCH := $(if $(ARCH),$(ARCH),gfx1250)
endif

.PHONY: all verify verify-gfx950 verify-gfx942 verify-gfx90a verify-gfx1201 verify-gfx1030 verify-gfx1250 verify-gfx1250-strict verify-gfx1151 verify-gfx1100 verify-gfx1103 \
        verify-serving verify-baremetal test-cpu test-cpu-pytest gfx1151 gfx1151-kernels gfx1100 gfx1103 clean

all: verify

verify: verify-gfx950 verify-gfx942 verify-gfx90a verify-gfx1201 verify-gfx1030 verify-gfx1250 verify-gfx1151 verify-gfx1100 verify-gfx1103 verify-serving verify-baremetal

verify-gfx950:
	$(MAKE) -C $(G950)/tests/smoke all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/dense all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4 all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.gdn all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.dflash all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.misc all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.gemv gemv gemv-verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.moe moe moe-verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.pf all OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/bench all
	$(MAKE) -C $(G950)/tests/ktest all
	$(MAKE) -C $(G950)/tests/ktest/selftest all
	$(MAKE) -C $(G950)/engines/glm53_744b all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/glm53_flash all bins verify-isa OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/kimi_k3 all kernels verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/minimax_m31 all verify OBJDUMP=$(OBJDUMP)
	python3 -I toolchain/verify/x86_stack.py $(G950)/bench/build/dispatch_bench.o $(G950)/tests/ktest/build/ktest.o \
		$(G950)/engines/kimi_k3/build/kimi_k3_host.o $(G950)/engines/minimax_m31/build/minimax_host_gfx950.o

# gfx90a (MI250 / MI210, CDNA2): arch/gfx90a (ported from arch/gfx950), kernels checked by cdna2_check.py
verify-gfx90a:
	$(MAKE) -C $(G90A)/tests/smoke all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/dense all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/qwen4 all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/qwen4/kernels -f Makefile.gdn all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/qwen4/kernels -f Makefile.dflash all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/qwen4/kernels -f Makefile.misc all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/qwen4/kernels -f Makefile.gemv gemv gemv-verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/qwen4/kernels -f Makefile.moe moe moe-verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/bench all
	$(MAKE) -C $(G90A)/tests/ktest all
	$(MAKE) -C $(G90A)/tests/ktest/selftest all
	$(MAKE) -C $(G90A)/engines/glm53_744b all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/glm53_flash all bins verify-isa OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/kimi_k3 all kernels verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G90A)/engines/minimax_m31 all verify OBJDUMP=$(OBJDUMP)
	python3 -I toolchain/verify/x86_stack.py $(G90A)/bench/build/dispatch_bench.o $(G90A)/tests/ktest/build/ktest.o \
		$(G90A)/engines/kimi_k3/build/kimi_k3_host.o $(G90A)/engines/minimax_m31/build/minimax_host_gfx90a.o
	python3 toolchain/verify/cdna2_check.py --objdump "$(OBJDUMP)" $(G90A)/bench/build $(G90A)/tests/smoke/build $(G90A)/tests/ktest/selftest/build $(G90A)/engines/*/build $(G90A)/engines/qwen4/kernels/build
# gfx942 (MI300X, CDNA3): arch/gfx942 (ported from arch/gfx950), kernels checked by cdna3_check.py
verify-gfx942:
	$(MAKE) -C $(G942)/tests/smoke all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/dense all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/qwen4 all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/qwen4/kernels -f Makefile.gdn all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/qwen4/kernels -f Makefile.dflash all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/qwen4/kernels -f Makefile.misc all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/qwen4/kernels -f Makefile.gemv gemv gemv-verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/qwen4/kernels -f Makefile.moe moe moe-verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/qwen4/kernels -f Makefile.pf all OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/bench all
	$(MAKE) -C $(G942)/tests/ktest all
	$(MAKE) -C $(G942)/tests/ktest/selftest all
	$(MAKE) -C $(G942)/engines/glm53_744b all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/glm53_flash all bins verify-isa OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/kimi_k3 all kernels verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G942)/engines/minimax_m31 all verify OBJDUMP=$(OBJDUMP)
	python3 -I toolchain/verify/x86_stack.py $(G942)/bench/build/dispatch_bench.o $(G942)/tests/ktest/build/ktest.o \
		$(G942)/engines/kimi_k3/build/kimi_k3_host.o $(G942)/engines/minimax_m31/build/minimax_host_gfx942.o
	python3 toolchain/verify/cdna3_check.py --objdump "$(OBJDUMP)" $(G942)/bench/build $(G942)/tests/smoke/build $(G942)/tests/ktest/selftest/build $(G942)/engines/*/build $(G942)/engines/qwen4/kernels/build

verify-gfx1201:
	$(MAKE) -C $(G1201)/tests/smoke all verify
	$(MAKE) -C $(G1201)/engines/dense all verify
	$(MAKE) -C $(G1201)/engines/muse_glimmer verify
	$(MAKE) -C $(G1201)/engines/llama3 all verify
	$(MAKE) -C $(G1201)/engines/qwen4 all verify
	$(MAKE) -C $(G1201)/engines/qwen4 verify-pf-c
	$(MAKE) -C $(G1201)/engines/qwen4 BUILD=build/pf0 PF=0 all cb serve verify-host
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 all verify
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 -f Makefile_e2e all cpu verify
	$(MAKE) -C $(G1201)/engines/qwen4-exl3 -f Makefile_exl3 all cpu int8 int8_cpu int8_b16 int8_b16_cpu verify
	$(MAKE) -C $(G1201)/tests/hotswap all verify managed-copy
	python3 -I toolchain/verify/x86_stack.py $(G1201)/tests/hotswap/build/managed_copy.o $(G1201)/tests/hotswap/build/managed_copy_vram.o

# gfx1030 (RDNA2): arch/gfx1030 (ported from arch/gfx1201). The EXL3 INT8 variants need WMMA, which RDNA2 lacks.
verify-gfx1030:
	$(MAKE) -C $(G1030)/tests/smoke all verify
	$(MAKE) -C $(G1030)/engines/dense all verify
	$(MAKE) -C $(G1030)/engines/qwen4 all verify
	$(MAKE) -C $(G1030)/engines/qwen4-dflash2 all verify
	$(MAKE) -C $(G1030)/engines/qwen4-dflash2 -f Makefile_e2e all cpu verify
	$(MAKE) -C $(G1030)/engines/qwen4-exl3 -f Makefile_exl3 all cpu verify

# muse_spark links the top-level serving objects: build them first, not in parallel with verify-serving
verify-gfx1250: verify-serving
	$(MAKE) -C $(G1250)/tests/smoke all verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/muse_spark all verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/muse_spark/dflash2 all verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/muse_spark/serving all ARCH=$(G1250_ARCH)
	$(MAKE) -C $(G1250)/engines/ergo all ARCH=$(G1250_ARCH)
	$(MAKE) -C $(G1250)/engines/ergo/serve verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/ergo/serve/dspark verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(if $(filter gfx1250,$(G1250_ARCH)),$(MAKE) -C $(G1250)/engines/ergo/tep4 all verify OBJDUMP=$(OBJDUMP))
	$(MAKE) -C $(G1250)/engines/glm53_744b all verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/glm53_flash all bins verify-isa ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/kimi_k3 all kernels verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/minimax_m31 all verify ARCH=$(G1250_ARCH) OBJDUMP=$(OBJDUMP)
	python3 -I toolchain/verify/x86_stack.py $(G1250)/engines/ergo/build/ergo_main.o $(G1250)/engines/glm53_flash/build/glm53_main.o

verify-gfx1250-strict:
	$(MAKE) verify-gfx1250 TARGET=gfx1250-strict OBJDUMP=$(OBJDUMP)

G1151_LISTS := $(G1151)/translate/lists/qwen4_mtp3.txt $(G1151)/translate/lists/qwen4_other.txt

# gfx1151 native kernels (CPU only): QSA (F32 for unit tests + F16 KV for engine), MTP-draft screen, chunked prefill, pf_gemm, decode, Q4_0 / BF16 / Q8 GEMVs
gfx1151-kernels:
	bash $(G1151)/engines/qwen4ctx/build_qsa.sh
	QSA_KV_F16=1 OUT=$(CURDIR)/$(G1151)/engines/qwen4ctx/build-f16 bash $(G1151)/engines/qwen4ctx/build_qsa.sh
	bash $(G1151)/engines/qwen4ctx/build_lmh.sh
	bash $(G1151)/engines/qwen4ctx/build_prefill.sh
	bash $(G1151)/engines/qwen4ctx/pf_gemm/build_pf.sh
	bash $(G1151)/engines/qwen4ctx/build_dec.sh
	bash $(G1151)/engines/qwen4ctx/build_q4gemv.sh
	TEST=1 bash $(G1151)/engines/qwen4ctx/gemv/build_gemv.sh

# CPU-only checks: every native kernel and GPU test builds, every engine configuration links (placeholder
# translated blobs), and the QSA CPU tests pass (arch/gfx1151/tests/qwen4ctx/test_*_cpu.py). Not run here: the
# pf_gemm CPU emulator suite (arch/gfx1151/engines/qwen4ctx/pf_gemm/tests/run_cpu_checks.sh: tens of CPU-minutes
# per pass, and its self-test needs llama.cpp's ggml sources) and the GPU tests (arch/gfx1151/tests/ctx/gates.sh pr)
verify-gfx1151: gfx1151-kernels
	bash $(G1151)/tests/qwen4ctx/build_gpu_tests.sh
	bash $(G1151)/tests/muse_glimmer/build_mg_tests.sh
	bash $(G1151)/tests/p1/build.sh
	python3 -I toolchain/verify/x86_stack.py $(G1151)/tests/p1/build/p1_smoke.o
	bash $(G1151)/tests/qwen4ctx/link_check.sh
	cd $(G1151)/tests/qwen4ctx && for t in test_*_cpu.py; do python3 -I $$t || exit 1; done

verify-gfx1100:
	bash $(G1100)/engines/qwen4ctx/build_qsa.sh
	QSA_KV_F16=1 bash $(G1100)/engines/qwen4ctx/build_qsa.sh
	bash $(G1100)/engines/qwen4ctx/build_prefill.sh
	bash $(G1100)/engines/qwen4ctx/pf_gemm/build_pf.sh
	bash $(G1100)/tests/qwen4ctx/build_gpu_tests.sh
	bash $(G1100)/tests/p1/build.sh
	python3 -I toolchain/verify/x86_stack.py $(G1100)/tests/p1/build/p1_smoke.o

verify-gfx1103:
	bash $(G1103)/engines/qwen4ctx/build_qsa.sh
	bash $(G1103)/engines/qwen4ctx/build_prefill.sh
	bash $(G1103)/engines/qwen4ctx/pf_gemm/build_pf.sh
	bash $(G1103)/tests/qwen4ctx/build_gpu_tests.sh
	bash $(G1103)/tests/p1/build.sh
	python3 -I toolchain/verify/x86_stack.py $(G1103)/tests/p1/build/p1_smoke.o

verify-serving:
	$(MAKE) -C serving all verify-zero-libc

verify-baremetal:
	$(MAKE) -C baremetal all qwen4-exl3-int8-b16-efi hotswap-efi managed-efi

# Keep the clean proof build off the assembly build paths.
.PHONY: prove prove-hotswap test-replay test-hotswap-replay test-formal-audit check-formal check-formal-reference

# A reviewer can supply an independently approved formal/ directory. Compare
# definitions, proof sources and audit policy before invoking the submitted tools.
check-formal-reference:
	@test -n "$$FORMAL_REFERENCE" || { echo 'Set FORMAL_REFERENCE to the reviewed formal/ directory' >&2; exit 1; }
	diff -ru --no-dereference --exclude=.lake -- "$$FORMAL_REFERENCE" formal

ifneq ($(origin FORMAL_REFERENCE),undefined)
prove-hotswap: check-formal-reference
endif

prove-hotswap:
	python3 -I -B formal/verify.py

prove: prove-hotswap

test-replay: prove
	python3 -I -B serving/test_fast_radix_cpu.py
	python3 -I -B tests/verification/run.py test_abi test_build test_targets test_assembly test_serving test_replay test_hotswap

test-hotswap-replay: prove
	python3 -I -B tests/verification/run.py test_hotswap

test-formal-audit: prove
	python3 -I -B tests/verification/run.py test_audit

check-formal: test-replay test-formal-audit

# Optional functional emulation. Requires the host RocJitsu SDK and NumPy.
.PHONY: check-rocjitsu
check-rocjitsu:
	python3 -B tests/rocjitsu/check_contracts.py

# The last line is the quick form of the gfx1100 pf_gemm emulator suite (its CMAX 128 kernels, python3 and gcc
# only): the check that fails when a kernel and its tests disagree on a buffer layout or on what a workgroup
# id selects. The whole suite (run_cpu_checks.sh without arguments) also needs LLVM, NASM and llama.cpp's ggml
# sources.
test-cpu:
	$(MAKE) -C serving test
	$(MAKE) -C baremetal test-gpuvm
	python3 -I toolchain/verify/tests/test_amdgpu_verify.py
	python3 -I toolchain/verify/tests/test_kbundle.py
	python3 -I toolchain/verify/tests/test_x86_call_clobber.py
	python3 -I hotswap/tests/test_hotswap_core.py
	$(MAKE) -C $(G1201)/tests/hotswap test
	$(MAKE) -C baremetal test-hotswap
	cd $(G1151)/tests/qwen4ctx && for t in test_*_cpu.py; do python3 -I $$t || exit 1; done
	cd $(G1100)/tests/qwen4ctx && for t in test_*_cpu.py; do python3 -I $$t || exit 1; done
	cd $(G1103)/tests/qwen4ctx && for t in test_*_cpu.py; do python3 -I $$t || exit 1; done
	bash $(G1100)/engines/qwen4ctx/pf_gemm/tests/run_cpu_checks.sh quick

# CPU tests that need pytest. Set LLVM_MC to an llvm-mc that knows gfx1250, or the tests that use it are skipped.
test-cpu-pytest:
	python3 -B -m pytest -q -rs -p no:cacheprovider $(wildcard $(G1250)/tests/muse_spark/test_*_cpu.py) \
		$(G1250)/tests/dsv41_flash/test_golden_cpu.py $(wildcard $(G1250)/tests/runtime/test_*_cpu.py) \
		$(wildcard $(G1250)/tests/test_*_cpu.py) serving/test_http_epoll_cpu.py

gfx1151: gfx1151-kernels
	bash $(G1151)/translate/build_kernels.sh -o $(CURDIR)/$(G1151)/build/isa $(G1151_LISTS)
	SERVE=1 PF=1 MAX_SEQ=32768 bash $(G1151)/tools/build_qwen4.sh

# the qwen4 engine needs the qwen4_mtp3 and qwen4_other kernels (lists/*.txt also holds census-only lists)
gfx1100:
	bash $(G1100)/translate/build_kernels.sh -o $(CURDIR)/$(G1100)/build/isa \
	     $(G1100)/translate/lists/qwen4_mtp3.txt $(G1100)/translate/lists/qwen4_other.txt
	QSA_KV_F16=1 bash $(G1100)/engines/qwen4ctx/build_qsa.sh
	bash $(G1100)/tools/build_qwen4.sh

gfx1103:
	bash $(G1103)/translate/build_kernels.sh -o $(CURDIR)/$(G1103)/build/isa \
	     $(G1103)/translate/lists/qwen4_mtp3.txt $(G1103)/translate/lists/qwen4_other.txt
	bash $(G1103)/engines/qwen4ctx/build_qsa.sh
	bash $(G1103)/tools/build_qwen4.sh

clean:
	rm -rf formal/.lake
	set -e; for d in tests/smoke engines/dense engines/qwen4 bench tests/ktest tests/ktest/selftest \
	         engines/glm53_744b engines/glm53_flash engines/kimi_k3 engines/minimax_m31; do \
	  $(MAKE) -C $(G950)/$$d clean; $(MAKE) -C $(G942)/$$d clean; $(MAKE) -C $(G90A)/$$d clean; done
	set -e; for d in glm53_744b glm53_flash kimi_k3 minimax_m31; do $(MAKE) -C $(G1250)/engines/$$d clean; done
	$(MAKE) -C $(G1201)/tests/smoke clean
	$(MAKE) -C $(G1201)/engines/dense clean
	$(MAKE) -C $(G1201)/engines/llama3 clean
	$(MAKE) -C $(G1201)/engines/qwen4 clean
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 clean
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 -f Makefile_e2e clean
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2/cpu_drafter clean
	$(MAKE) -C $(G1201)/engines/qwen4-exl3 -f Makefile_exl3 clean
	$(MAKE) -C $(G1201)/tests/hotswap clean
	rm -rf hotswap/build
	$(MAKE) -C $(G1030)/tests/smoke clean
	$(MAKE) -C $(G1030)/engines/dense clean
	$(MAKE) -C $(G1030)/engines/qwen4 clean
	$(MAKE) -C $(G1030)/engines/qwen4-dflash2 clean
	$(MAKE) -C $(G1030)/engines/qwen4-dflash2 -f Makefile_e2e clean
	$(MAKE) -C $(G1030)/engines/qwen4-dflash2/cpu_drafter clean
	$(MAKE) -C $(G1030)/engines/qwen4-exl3 -f Makefile_exl3 clean
	$(MAKE) -C $(G1250)/tests/smoke clean
	$(MAKE) -C $(G1250)/engines/muse_spark clean
	$(MAKE) -C $(G1250)/engines/muse_spark/dflash2 clean
	$(MAKE) -C $(G1250)/engines/muse_spark/serving clean
	$(MAKE) -C $(G1250)/engines/ergo clean
	$(MAKE) -C $(G1250)/engines/ergo/serve clean
	$(MAKE) -C $(G1250)/engines/ergo/serve/dspark clean
	$(MAKE) -C serving clean
	$(MAKE) -C baremetal clean
	rm -rf $(G1151)/engines/qwen4ctx/build $(G1151)/engines/qwen4ctx/build-f16 $(G1151)/engines/qwen4ctx/build-prefill \
	       $(G1151)/engines/qwen4ctx/pf_gemm/build $(G1151)/build $(G1151)/tests/p1/build
	rm -rf $(G1100)/engines/qwen4ctx/build $(G1100)/engines/qwen4ctx/build-f16 $(G1100)/engines/qwen4ctx/build-prefill \
	       $(G1100)/engines/qwen4ctx/pf_gemm/build $(G1100)/build $(G1100)/tests/p1/build
	rm -rf $(G1103)/engines/qwen4ctx/build $(G1103)/engines/qwen4ctx/build-f16 $(G1103)/engines/qwen4ctx/build-prefill \
	       $(G1103)/engines/qwen4ctx/pf_gemm/build $(G1103)/build $(G1103)/tests/p1/build
