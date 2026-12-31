# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
ROCM ?= /opt/rocm
FLAGS = -std=gnu11 -O2 -fopenmp -Wall -Wextra -Werror -Isrc -Isrc/launch
HIP = -D__HIP_PLATFORM_AMD__=1 -I$(ROCM)/include
LIBS = -L$(ROCM)/lib -Wl,-rpath,$(ROCM)/lib -lamdhip64 -lm -lpthread
COMMON = src/c1_tab.c src/c1_kv4.c
LIVE = $(COMMON) src/c1_weights.c build/launch.o
SESSION = src/session.c src/arm.c
HEADERS = $(wildcard src/*.h src/launch/*.h) Makefile

.PHONY: check-pair all check check-session clean
all: build/c1_run_tp8 build/c1_stamp_1gpu build/session

build:
	mkdir -p $@

build/launch.o: src/launch/step1_launch.c $(HEADERS) | build
	$(CC) $(FLAGS) $(HIP) -c $< -o $@

build/c1_%: src/c1_%.c $(LIVE) $(HEADERS) | build
	$(CC) $(FLAGS) $(HIP) $< $(LIVE) -o $@ $(LIBS)

build/session: $(SESSION) $(LIVE) $(HEADERS) | build
	$(CC) $(FLAGS) $(HIP) -DWIDTH=8 -DAPI=tp8 $(SESSION) $(LIVE) -o $@ $(LIBS)

build/dry: $(SESSION) $(COMMON) src/mock.c $(HEADERS) | build
	$(CC) $(FLAGS) -DWIDTH=8 -DAPI=tp8 -DDRY $(SESSION) $(COMMON) src/mock.c -o $@ -lm -lpthread

check: all build/dry
	python3 -B test.py

check-pair: all build/dry
	python3 -B test.py --pair

check-session: build/dry
	bash test_session.sh

clean:
	rm -rf build
