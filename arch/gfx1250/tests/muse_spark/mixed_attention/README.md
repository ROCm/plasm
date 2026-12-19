# Separate split counts for mixed FP8 attention

An eight-row decode tile can have a much longer attention history than
hundreds of new prefill rows in the same batch. A single split count can
leave one long tile on the critical path.

Build the engine from a clean tree with `ARCH=gfx1250-strict SPX_TP4=1 CB_S7=1`.
The build option is disabled by default. In this build the runtime options are

* `PLASM_S7=0` keeps the original dispatch and is the default.
* `PLASM_S7=2` dispatches two ranges with the original common split count.
* `PLASM_S7=1` selects splits independently using the normal TP4 policy.

The host checks for a decode prefix followed by a nonempty prefill suffix.
The largest decode tile start must be at least twice the largest prefill
tile end. Both lists must be contiguous. Only full FP8 attention uses the
two passes. Each pass uses the existing writer and its ordered merge when
needed. The second pass shifts the Q and gate pointers by 8,192 bytes per
decode row and the BF16 output by 4,096 bytes per row. It uses local row
offsets in a private descriptor list. K and V positions stay absolute.
The host restores the original batch dimensions before output projection.

Run `python3 -m pytest test_host.py` here for CPU coverage. The test links
the real forward path against queue stubs. It checks the split counts,
direct epilogue, merge, addresses, metadata, queue and argument limits,
and compares the other dispatches with the original path.

Before merging, check equal-split outputs on gfx1250 against the default
path. Then check independently selected splits against per-range references.
Changing the split count can change rounding. Include mixed decode widths,
partial last tiles and repeated steps, and compare first-token delay,
decode pauses and total throughput.
