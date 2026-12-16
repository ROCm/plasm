# Muse router tie regression

Run `python3 -m pytest test_router_cpu.py` for CPU coverage of the score
vectors, the original and canonical lane masks, and result validation.
The model simulates five descending XOR exchanges with strict greater-than
comparisons. The tie cases have an unambiguous top-eight set.

The TP4 continuous batching server uses separate fused routing kernels.
The eight legacy router images below need isolated testing. A normal
server accuracy run does not exercise them.

## Optional single-device hardware comparison

Provide a source tree at e91e171 and a second tree with the router fixes
from #32 (2419d6263). Build the fixed engine in its own directory with
`make ARCH=gfx1250-strict SPX_TP4=1 CB_PROFILE=0 all`. Run
`python3 build_unit.py CONTROL_ROOT FIXED_ROOT OUTPUT_DIR` from here.
Use a new output directory. The build checks both sets of image hashes,
the fixed engine images and the runtime object. It never opens a device.

On an available test device, unset `PLASM_KPROF`. Run
`OUTPUT_DIR/router_unit --hardware-case N` once per case, in order.
Require PASS and exit status zero before each subsequent case.
Stop on a mismatch. After a failed wait the process deliberately stays
idle without releasing a potentially active queue.

| Case | Kernel | Groups | Threads | LDS bytes |
| --- | --- | ---: | ---: | ---: |
| 1 | k_moe_router_muse | 1 | 32 | 0 |
| 2 | k_moe_router_muse_remap | 1 | 32 | 0 |
| 3 | k_reduce_router_dedup_b16 | 1 | 256 | 1024 |
| 4 | k_reduce_router_dedup_b8 | 1 | 256 | 512 |
| 5 | k_reduce_router_dedup_b8_remap | 1 | 256 | 512 |
| 6 | k_reduce_router_dedup_pipe_b8 | 1 | 256 | 512 |
| 7 | k_reduce_router_dedup_preexp_33wg_b8 | 5 | 256 | 512 |
| 8 | k_reduce_router_dedup_preexp_33wg_dev_b8 | 5 | 256 | 512 |

The harness uses one token and the rank-zero layout with 32 local experts.
Where supported it checks contiguous and identity-remapped ownership.
Distinct scores must give identical results on both images. The original
image must exhibit the lost-expert signature on a biased three-way tie.
The fixed image must pass the same vector and two further ties, including
a cross-rank set. Weights use the unbiased scores of all eight winners.
The tests only check the routing path. Cases 7 and 8 use four local
producer groups with ready, disjoint inboxes and one routing group.
There is no inter-device communication or external producer dependency.
