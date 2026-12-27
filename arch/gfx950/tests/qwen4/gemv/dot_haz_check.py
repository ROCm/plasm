#!/usr/bin/env python3
# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""Run the gfx950 DFlash dot haz check on kernels with a 256-byte descriptor."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[5] / "toolchain" / "verify"))
from cdna_roundtrip import check_dots

if __name__ == "__main__":
    check_dots("gfx950")
