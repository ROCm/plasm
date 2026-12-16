# Build-only targets for per-wave timestamp trace tools (never runs GPU).
# Build ../../engines/muse_spark/build/kfd_mgpu.o first before building wtrace_clock_check.
CC ?= gcc
LLVM_BIN ?= /opt/rocm/llvm/bin
CFLAGS := -std=c11 -O2 -fno-pie -no-pie -Wall -Wextra -Werror -Wl,-z,noexecstack
KFD_OBJ := ../../engines/muse_spark/build/kfd_mgpu.o

.PHONY: all stubs clean
all: stubs wtrace_clock_check
stubs: entry.bin exit.bin

%.bin: %.s
	$(LLVM_BIN)/llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx1250 -filetype=obj $< -o $*.o
	$(LLVM_BIN)/llvm-objcopy -O binary --only-section=.text $*.o $@
	rm -f $*.o

wtrace_clock_check: wtrace_clock_check.c ../../runtime/kfd_vram_flags.h $(KFD_OBJ)
	$(CC) $(CFLAGS) wtrace_clock_check.c $(KFD_OBJ) -o $@

clean:
	rm -f wtrace_clock_check entry.bin exit.bin entry.o exit.o
