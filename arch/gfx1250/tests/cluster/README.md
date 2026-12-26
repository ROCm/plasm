# gfx1250 workgroup clusters, TDM multicast and kernarg preload in plasm

Measured on MI455X (gfx1250, KFD topology 120500) through plasm's raw-KFD runtime, December 2026.

## Kernarg preload

- Descriptor `+0x3A` (`kernarg_preload`): bits [6:0] = dwords to preload, [15:7] = start offset in dwords.
  `compute_pgm_rsrc2` user SGPR count must be `2 + dwords`. The kernarg segment pointer stays in `s[0:1]`, and the
  preloaded dwords start at `s2`.
- The CP's fetch unit (CPF) reads the kernarg segment. **The kernarg memory must be mapped executable**
  (`KFD_ALLOC_KERNARG` = VRAM public + `KFD_MEM_EXECUTABLE`). Otherwise the dispatch takes a CPF permission fault
  at the kernarg address and the queue hangs. That fault is what the 12-20 "plasm does not fill preloaded SGPRs"
  diagnosis actually was. krun's kernarg arena and the Ergo engine's kernarg pool are now executable.

## Clusters

- A dispatch with cluster dims > 1x1x1 is an AMD vendor packet: `hsa_amd_ext_kernel_dispatch_packet_t`
  (`hsa_ext_amd.h`), header type 0, `AmdFormat` 3. Fields: cluster counts at `+0x0C` (u32 x), `+0x10`/`+0x12`
  (u16 y/z), cluster sizes at `+0x14..+0x16` (u8), dependency signal at `+0x30` (0).
  `kfd_mgpu_set_cluster(cx, cy, cz)` emits it, and so does krun's `cluster cx cy cz`. The grid must be a whole
  number of clusters. Every size from 2 to 16 per axis tested worked (1D up to 16x1, 2D up to 4x4).
- In a clustered dispatch, **ttmp9 / ttmp7[15:0] / ttmp7[31:16] hold the cluster id**, not the workgroup id.
  ttmp6 holds the place in the cluster as 4-bit fields:
  [3:0] x, [7:4] y, [11:8] z, [15:12] max x, [19:16] max y, [23:20] max z, [27:24] max flat id.
  Workgroup id x = ttmp9 * (max_x + 1) + x, and the same for y.
- **ttmp6 is only written for clustered dispatches.** A plain dispatch sees whatever an earlier clustered wave
  left there (seen: `0x07013000` from a 4x2 cluster run, in a later process). Kernels must not read ttmp6
  unless they know they were dispatched clustered. Reading it unguarded sent wg ids out of range and the stray
  stores hung the GPU twice.
- Cluster barrier: `s_barrier_signal -3` + `s_barrier_wait -3` (`G1250_S_BARRIER_SIGNAL 0xC3`,
  `G1250_S_BARRIER_WAIT 0xfffd`). Tested with one signalling wave per workgroup: the waits returned only after
  a member that slept about 1.5 ms signalled. Whether a wave may wait without signalling (Triton's lowering does
  that) is untested here.

## TDM multicast

- TDM descriptor group1 dword0 [15:0] = mask of workgroups in the cluster (bit = x + y * cluster_x).
  **Every workgroup in the mask issues the identical load** (same global address, same LDS offset, same mask);
  the fabric fetches once and each workgroup's own `s_wait_tensorcnt` covers its LDS. Same model as Triton's
  `multicastMask` and AITER's gfx1250 f4gemm kernels.
- Before a multicast load into an LDS buffer, a cluster barrier makes sure no workgroup in the mask still reads it.
- Tested exact (k_mc_tdm) for whole-cluster masks (2x1, 4x1, 4x2, 2x2; 8 bits set works even though Triton caps
  masks at popcount 5) and cluster-row masks (4x2, 4x4).

## Files

- `gen_probes.py`, `run_probes.py`: preload, cluster ids, cluster barrier and multicast probes
  (`python3 gen_probes.py build`, assemble with nasm, then
  `PLASM_GPU_BASE=<gpu> python3 run_probes.py --krun <krun> --build build`).
- `arch/gfx1250/engines/ergo/tep4/asm/gen_gemm_pf.py` and `bench_pf.py`: BF16 prefill GEMM with clusters, X/W multicast
  and preload, checked against numpy (all variants exact to rel L2 1e-7).

## Prefill GEMM measurements (8192 x 8192 x 7168 BF16, GPU 3, 12-21)

| build | 256-row tile | 448-row tile |
|---|---:|---:|
| plain | 776 us (1239 TF/s) | 631 us (1525 TF/s) |
| cluster 4x1, no multicast | 782 us | |
| cluster 4x1, X multicast | 802 us | 626 us |
| no TDM (compute + LDS only) | 450 us | 436 us |
| TDM only (no LDS reads, no WMMA) | 579 us; 4x2 X+W multicast 619 us | 461 us; 4x1 X multicast 467 us |

The feed costs 30-40%, but multicast does not shorten even the feed-only build. With 128-byte TDM rows the limit
is in each CU (about 40 B/clk per CU into LDS), not in L2, so merging L2 requests cannot help yet. Next:
256-byte rows (128-deep K steps), then larger tiles. See the commit log for later results.
