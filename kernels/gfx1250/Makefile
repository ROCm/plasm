BUILD := build
ARCH ?= gfx1250
OBJDUMP ?= /opt/rocm/llvm/bin/llvm-objdump

.PHONY: all verify run clean

all: $(BUILD)/kfd_smoke $(BUILD)/kfd_mgpu_smoke $(BUILD)/k_wmma_probe.bin

$(BUILD):
	mkdir -p $@

$(BUILD)/k_smoke.bin: k_smoke.asm ../../toolchain/gfx1250_strict.inc ../../toolchain/rdna4_gfx12.inc | $(BUILD)
	nasm -Wall -Werror -I ../../toolchain -f bin $< -o $@

$(BUILD)/k_wmma_probe.bin: k_wmma_probe.asm ../../toolchain/gfx1250_strict.inc ../../toolchain/rdna4_gfx12.inc | $(BUILD)
	nasm -Wall -Werror -I ../../toolchain -f bin $< -o $@

$(BUILD)/kfd.o: kfd.asm kfd_consts.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/kfd_smoke.o: kfd_smoke.asm kfd_consts.inc $(BUILD)/k_smoke.bin | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/kfd_mgpu.o: kfd_mgpu.asm kfd_consts.inc ../common/plasm_prof.asm ../common/plasm_prof.inc | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -f elf64 $< -o $@

$(BUILD)/kfd_mgpu_smoke.o: kfd_smoke.asm kfd_consts.inc $(BUILD)/k_smoke.bin | $(BUILD)
	nasm -Wall -Werror -w-unknown-warning -w-reloc-rel -w-reloc-abs -DMGPU_TEST=1 -f elf64 $< -o $@

$(BUILD)/kfd_mgpu_smoke: $(BUILD)/kfd_mgpu_smoke.o $(BUILD)/kfd_mgpu.o $(BUILD)/kfd.o
	ld -static -nostdlib -z noexecstack -o $@ $^

$(BUILD)/kfd_smoke: $(BUILD)/kfd_smoke.o $(BUILD)/kfd.o
	ld -static -nostdlib -z noexecstack -o $@ $^

verify: $(BUILD)/k_smoke.bin $(BUILD)/k_wmma_probe.bin $(BUILD)/kfd_smoke $(BUILD)/kfd_mgpu_smoke
	python3 ../../toolchain/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $(BUILD)/k_smoke.bin
	python3 ../../toolchain/amdgpu.py --arch $(ARCH) --objdump $(OBJDUMP) --skip-desc 256 $(BUILD)/k_wmma_probe.bin
	! readelf -lW $(BUILD)/kfd_smoke | grep -q INTERP
	! readelf -lW $(BUILD)/kfd_mgpu_smoke | grep -q INTERP
	readelf -lW $(BUILD)/kfd_smoke | grep GNU_STACK

run: $(BUILD)/kfd_smoke
	./$(BUILD)/kfd_smoke

clean:
	rm -rf $(BUILD)
