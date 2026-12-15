#!/usr/bin/env python3
"""Backward-compatible shim forwarding to toolchain/verify/amdgpu.py."""

import os
import runpy

runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "amdgpu.py"), run_name="__main__")
