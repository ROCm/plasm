# TP4 scheduler pressure regression

This test is intended for the eviction and resume fixes in #24 and #25.
Run it on a tree containing those changes. It can expose older bugs on an
unfixed branch. No production capacity, build target or dispatch changes
are applied by this test directory.

Run `bash cpu.sh` here for the CPU-only loopback regression. It links
the HTTP server, page pools, scheduler and radix cache with synthetic
predictions and no device runtime. It needs an ephemeral loopback port.
The draft stub deliberately accepts three rows at a time.

The control uses the original logical capacity. The pressure copy changes
only the two continuous batching pool initialization counts to 128 pages
and adds trace logging after scheduling. Reservations and allocation sizes
stay at their original values so that admission allows controlled pressure.
Never use the pressure build for other requests.

For an optional hardware run on a test system, build a normal TP4 server
and a second TP4 server in a disposable source copy. In the copy, pipe
`python3 pressure_diff.py` from this directory into `git apply` at the
repository root before building. Use matching settings, no other clients,
and draft disabled. With the normal server ready, run
`python3 client.py control PORT control.json`. After a clean stop, start
the pressure server and run
`python3 client.py pressure PORT result.json --control control.json --log SERVER_STDOUT`.
The log must be the live stdout file of that process. Use fresh output
names. For the draft variant, enable draft and add `--draft` to both
client commands. The client flushes the cache between completed requests.

A 1,536-token prompt leaves 32 pages free. The next 1,024 rows should
evict 32 pages without preemption. After a flush, two distinct 1,016-row
prefills use all 128 pages. One request must be preempted after output
has begun and resume at the prompt length plus the number of committed
generated tokens. The client checks counters, positions, stream length,
usage and token IDs. If outputs differ, inspect the first difference and
the trace. Batch shape and attention split count can change rounding.
