# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
# Kernels whose exact image the engine checks. The normal build assembles the listings in kernels/pinned, so every compiler
# version gives the same bytes. PINNED=0 compiles the sources instead. After a reviewed change copy $(BUILD)/NAME.asm to
# kernels/pinned and refresh the byte count and FNV-1a in host/engine/dsv41_engine.c.
PINNED ?= 1
ifneq ($(PINNED),0)
$(patsubst kernels/pinned/%.asm,$(BUILD)/%.bin,$(wildcard kernels/pinned/*.asm)): $(BUILD)/%.bin: kernels/pinned/%.asm | $(BUILD)
	$(NASM) -f bin $< -o $@
endif
