# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT

"""pytest setup for the gfx950 GPU tests (make test-gfx950).

Scripts without a test_* function are not run. Known broken, so left without one:
  ktest_attn_v3, ktest_hc_bf16_b8_v4, ktest_m3_fast, ktest_qkv_m2_v2: need .asm files that are not
    in the repo; ktest_df_select_v2, ktest_sample_bv_v2: compare each _v2 kernel with the one it
    replaced, which is gone, and hang; ktest_hc_bf16_b4: hc_bf16_test covers the kernel.
"""

# These import ktest_moe_fp8_b8, which is not in the repo.
collect_ignore = ["qwen4/ktest_ffn_fp8_b4.py", "qwen4/ktest_ffn_fp8_b8.py"]
