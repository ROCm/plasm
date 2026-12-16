# TP4 eight-token FP8 decode attention

This experiment replaces the full-attention split writer on pure decode steps.
Every request must have one contiguous eight-row tile. The largest tile start
must be at least 8,192. The original split count must be a power of two from
2 through 64. Prefill, narrow tiles, sliding attention, BF16 KV and the
one-split epilogue keep their original paths.

The kernel uses eight waves and 33,792 bytes of LDS per workgroup. The
waves share the split across four key ranges. Their local softmax reductions
change floating-point operation order, so exact output equality needs checking.
The merge packet, partial buffer layout and group count stay the same.

The build option is off by default. Use a clean engine build with
`ARCH=gfx1250-strict SPX_TP4=1 CB_S4=1` to include the extra image.
Use the matching serving kernel directory. In this build `PLASM_S4=0`
(default) and `PLASM_S4=2` select the original writer. `PLASM_S4=1`
allows the replacement. Duplicate or malformed values exit with status 64.

The CPU test uses the production host assembly with queue stubs and compares
the writer and merge arguments against the original path. It covers one to
64 requests, partial tiles, mixed batches and position boundaries.
Run `python3 -m pytest test_host.py` from this directory.

Before merging, compare split partials, softmax statistics and final BF16
output against the original writer on gfx1250, including uneven context
lengths and empty splits. Compare both emitted token IDs and latency with
the control under the same split policy.
