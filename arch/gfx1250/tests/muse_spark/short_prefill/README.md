# Short prefill scheduling for gfx1250 TP4

From the repository root build with
`make -B -C arch/gfx1250/engines/muse_spark ARCH=gfx1250-strict SPX_TP4=1 CB_H1=1`.
Force a rebuild when changing flags. Both runtime options are independent.

* `PLASM_H1=0` (default) keeps slot order. Set to `1` to sort admitted
  prefill requests by remaining rows, then by slot. This only applies to
  configurations with at most 64 slots. Decode still has priority.
* `PLASM_MIXED_CAP` sets the total row budget when decoding, including
  decode rows. Allowed values are 256, 512 and 1024 (default). This only
  limits the remaining prefill space. It never removes scheduled decodes.
* Duplicate or malformed values in an enabled build cause exit status 64.

After four missed builds, an admitted prefill takes priority over younger
prefills. Larger miss counts win. Service or readmission resets the counter.
Each slot gets at most one allocation attempt per build, including a
potentially shortened chunk. There is no wall-clock bound when decoding
exhausts the budget, when pages are unavailable, or for waiting requests.
Admission, eviction, cancellation and preemption semantics are unchanged.

Run `python3 -m pytest arch/gfx1250/tests/muse_spark/short_prefill/test_host.py`
for the host comparison. It links both scheduler builds with the real host
pager and checks ordering, pressure, ageing, metadata, slot reuse and parsing.

Before enabling on a device, compare per-request tokens and cache behavior
for equal prompts and seeds under mixed load, preemption and cancellation.
Report time to first token, inter-token gaps and the longest wait separately,
including long prompts competing with repeated short arrivals.
