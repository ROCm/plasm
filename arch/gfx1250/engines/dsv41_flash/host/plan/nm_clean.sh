#!/bin/sh
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

# Fail if an object file needs any external symbol not defined by the objects that follow it
# (freestanding check: no libc). Usage: nm_clean.sh OBJ [PROVIDER.o ...]
exec python3 -I "$(dirname "$0")/../../../../../../toolchain/verify/host_elf.py" --freestanding "$@"
