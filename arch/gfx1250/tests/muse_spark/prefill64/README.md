# TP4 FP8 prefill attention

The default `PLASM_S3=0` keeps the normal selector. Set `PLASM_S3=1` for
64-row full attention with a separate CK64 pass for the remaining rows.
Set `PLASM_S3=2` to run the original kernel with the same two splits on
eligible batches. Changing the number of splits can change rounding.
Sliding attention and small batches retain their original dispatch.
A clean TP4 build must include the additional serving kernel in all modes.

Run the CPU-only checks from this directory with `python3 -m pytest test_host.py`.
They assemble the production partition, selector and dispatch instructions and
replace queue operations with CPU recorders. No device access is required.

## Standalone hardware unit

The validated reference uses the corrected WMMA dependency spacing from
PR #21. Apply that change before building the hardware comparison. Use
a clean TP4 build with `make ARCH=gfx1250-strict SPX_TP4=1 CB_PROFILE=0 all`
in the engine directory. From this directory run `bash build_unit.sh`.
The build checks the exact kernel hashes and never starts a device.

Only on an available test machine, unset `PLASM_KPROF` and run
`build/prefill64/s3_unit --hardware-case 1` from the engine directory.
Run one case at a time, in order 1, 2, 3a, 3b, 3c, 3d, 4a, 4b. Stop on
any failure or difference. A failed wait holds the process without
tearing down a potentially active queue. The unit compares partial
outputs, softmax statistics and the final BF16 merge. The hardware
comparison covers single-request inputs. The host test covers mixed lists.
