# Copyright (C) 2026 Advanced Micro Devices, Inc.
# SPDX-License-Identifier: MIT
"""Batch the five TP4 commit layers, preserving the existing GEMM and ring math.

Emit only build artifacts. Each workgroup uses its layer's original kernarg
record. At M<=64 the largest dispatch has 5*4*8*16 = 2560 workgroups.
"""

import sys
from pathlib import Path


def batch(path, out, stride):
    text = Path(path).read_text()
    desc = f"GFX1250_KERNEL_DESC 256, {stride},"
    entry = "    R4_S_MOV_B32         2, S_TTMP9"
    assert text.count(desc) == text.count(entry) == 1
    text = text.replace(desc, f"GFX1250_KERNEL_DESC 256, {5 * stride},")
    body = f"""    ; original workgroup = id // 5, layer = id % 5
    ; floor(id * ceil(2^18 / 5) / 2^18) is exact for 0 <= id < 65536.
    R4_S_MOV_B32_LIT     3, 0xcccd
    R4_S_MUL_I32         2, S_TTMP9, 3
    R4_S_LSHR_B32        2, 2, R_IMM(18)
    R4_S_MUL_I32         3, 2, R_IMM(5)
    R4_S_SUB_CO_U32      3, S_TTMP9, 3
    R4_S_MOV_B32_LIT     4, {stride}
    R4_S_MUL_I32         3, 3, 4
    R4_S_ADD_CO_U32      0, 0, 3
    R4_S_ADD_CO_CI_U32   1, 1, R_IMM(0)
"""
    start = text.index(entry)
    text = text[:start] + body + text[text.index("\n", start) + 1 :]
    if stride == 80:
        # Mode 0 only, two K and two V heads per token.
        start = text.index("    ; Exact 13-bit binary long division")
        stop = text.index("    R4_S_CMP_LT_U32      24, 18", start)
        text = (
            text[:start]
            + """    R4_S_LSHR_B32        24, 2, R_IMM(2)
    R4_S_AND_B32         25, 2, R_IMM(3)
"""
            + text[stop:]
        )
    Path(out).write_text(text)


if __name__ == "__main__":
    batch(sys.argv[1], sys.argv[2], int(sys.argv[3]))
