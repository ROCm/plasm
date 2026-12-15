# Plasm top-level build. Only test-gfx950 needs a GPU.
#
#   make verify     assemble every kernel, run the static ISA verifier (toolchain/verify), link every
#                   engine and check that it is static with a non-executable stack
#   make test-cpu   the tests that run on the CPU
#   make test-gfx950  kernel correctness on an MI355X (after make verify-gfx950)
#   make test-gfx1250 gfx1250 unit tests on a gfx1250 node (after make verify-gfx1250)
#   make test-gfx1151 gfx1151 unit tests on a Strix Halo (the *_cpu tests run anywhere)
#   make test-gfx1201 gfx1201 unit tests on a gfx1201 GPU (the *_cpu tests run anywhere)
#   make shim       gfx1151 port: translate the gfx1201 kernels and build the qwen4 engine
#                   (ROCm LLVM >= 20; some kernels do not round-trip with newer LLVM)
#   make clean
#
# Needs NASM >= 3.0 (baremetal), GNU binutils, gcc >= 14 (baremetal: -march=znver5), python3 with
# numpy, and ROCm LLVM (llvm-mc, llvm-objdump, ld.lld) in $(LLVM) for gfx950, gfx1151 and gfx1250.

LLVM ?= /opt/rocm/llvm/bin
export LLVM
# some gfx950 builds call llvm-mc / llvm-objdump by name
export PATH := $(PATH):$(LLVM)
OBJDUMP := $(LLVM)/llvm-objdump

G1201 := arch/gfx1201
G1250 := arch/gfx1250
G1151 := arch/gfx1151
G950  := arch/gfx950

.PHONY: all verify verify-gfx950 verify-gfx1201 verify-gfx1250 verify-gfx1151 verify-serving verify-baremetal \
        test-cpu test-gfx950 test-gfx1250 test-gfx1151 test-gfx1201 shim clean

all: verify

verify: verify-gfx950 verify-gfx1201 verify-gfx1250 verify-gfx1151 verify-serving verify-baremetal

verify-gfx950:
	$(MAKE) -C $(G950)/tests/smoke all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/dense all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4 all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4 FP8=1
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.gdn all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.misc all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.dflash all verify OBJDUMP=$(OBJDUMP)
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

verify-gfx1201:
	$(MAKE) -C $(G1201)/tests/smoke all verify
	$(MAKE) -C $(G1201)/engines/dense all verify
	$(MAKE) -C $(G1201)/engines/qwen4 all verify
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 all verify
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 -f Makefile_e2e all cpu verify
	$(MAKE) -C $(G1201)/engines/qwen4-exl3 -f Makefile_exl3 all cpu int8 int8_cpu int8_b16 int8_b16_cpu verify

# muse_spark links the top-level serving objects: build them first, not in parallel with verify-serving
verify-gfx1250: verify-serving
	$(MAKE) -C $(G1250)/tests/smoke all verify OBJDUMP=$(LLVM)/llvm-objdump
	$(MAKE) -C $(G1250)/engines/muse_spark all verify OBJDUMP=$(LLVM)/llvm-objdump
	$(MAKE) -C $(G1250)/engines/muse_spark/dflash2 all verify OBJDUMP=$(LLVM)/llvm-objdump
	$(MAKE) -C $(G1250)/engines/muse_spark/serving all
	$(MAKE) -C $(G1250)/engines/ergo all
	$(MAKE) -C $(G1250)/engines/glm53_744b all verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/glm53_flash all bins verify-isa OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/kimi_k3 all kernels verify OBJDUMP=$(OBJDUMP)
	$(MAKE) -C $(G1250)/engines/minimax_m31 all verify OBJDUMP=$(OBJDUMP)

verify-gfx1151:
	bash $(G1151)/engines/qwen4ctx/build_qsa.sh
	bash $(G1151)/engines/qwen4ctx/build_prefill.sh
	bash $(G1151)/engines/qwen4ctx/pf_gemm/build_pf.sh
	bash $(G1151)/tests/qwen4ctx/build_gpu_tests.sh
	bash $(G1151)/shim/p1/build.sh

verify-serving:
	$(MAKE) -C serving all verify-zero-libc

verify-baremetal:
	$(MAKE) -C baremetal all qwen4-exl3-int8-b16-efi

# kernels the GPU tests read that verify-gfx950 does not assemble: other qwen4 variants
# (SAMPLING=1, FP8=1 MTP_K=7, multi-sequence) and the FP8 MoE kernels
G950_TEST_BINS := k_sample k_lmhead_q4_0_b4_r128_smp k_gemv_bf16_b8_q k_ple_fused_b8 k_ple_l1_fused_b8 k_gqa_ns
G950_TEST_KBINS := k_moe_gu_fp8 k_moe_dn_fp8 k_moe_ggu_fp8 k_moe_gdn_fp8

test-gfx950:
	$(MAKE) -C $(G950)/engines/qwen4 $(G950_TEST_BINS:%=build/%.bin)
	$(MAKE) -C $(G950)/engines/qwen4/kernels -f Makefile.gdn $(G950_TEST_KBINS:%=build/%.bin)
	python3 -m pytest $(G950)/tests

test-gfx1250:
	python3 -m pytest $(G1250)/tests

test-gfx1151:
	python3 -m pytest $(G1151)/tests

test-gfx1201:
	python3 -m pytest $(G1201)/tests

test-cpu:
	$(MAKE) -C serving test
	$(MAKE) -C baremetal test-gpuvm
	python3 -m pytest $(wildcard $(G1151)/tests/qwen4ctx/test_*_cpu.py)

shim:
	bash $(G1151)/shim/isa/build_kernels.sh -o $(CURDIR)/$(G1151)/shim/build/isa $(G1151)/shim/isa/lists/*.txt
	bash $(G1151)/shim/engines/build_qwen4.sh

clean:
	for d in tests/smoke engines/dense engines/qwen4 bench tests/ktest tests/ktest/selftest \
	         engines/glm53_744b engines/glm53_flash engines/kimi_k3 engines/minimax_m31; do \
	  $(MAKE) -C $(G950)/$$d clean; done
	for d in glm53_744b glm53_flash kimi_k3 minimax_m31; do $(MAKE) -C $(G1250)/engines/$$d clean; done
	$(MAKE) -C $(G1201)/tests/smoke clean
	$(MAKE) -C $(G1201)/engines/dense clean
	$(MAKE) -C $(G1201)/engines/qwen4 clean
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 clean
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2 -f Makefile_e2e clean
	$(MAKE) -C $(G1201)/engines/qwen4-dflash2/cpu_drafter clean
	$(MAKE) -C $(G1201)/engines/qwen4-exl3 -f Makefile_exl3 clean
	$(MAKE) -C $(G1250)/tests/smoke clean
	$(MAKE) -C $(G1250)/engines/muse_spark clean
	$(MAKE) -C $(G1250)/engines/muse_spark/dflash2 clean
	$(MAKE) -C $(G1250)/engines/muse_spark/serving clean
	$(MAKE) -C $(G1250)/engines/ergo clean
	$(MAKE) -C serving clean
	$(MAKE) -C baremetal clean
	rm -rf $(G1151)/engines/qwen4ctx/build $(G1151)/engines/qwen4ctx/build-prefill \
	       $(G1151)/engines/qwen4ctx/pf_gemm/build $(G1151)/shim/build $(G1151)/shim/p1/build
