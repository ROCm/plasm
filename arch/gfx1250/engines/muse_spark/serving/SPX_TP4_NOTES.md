# gfx1250 4-Rank SPX (TP4/EP4) Serving Notes

## Build

```sh
# 4-rank SPX (TP4/EP4)
make -C arch/gfx1250/engines/muse_spark -j16 SPX_TP4=1 CB_PROFILE=0

# Default 8-rank (unchanged)
make -C arch/gfx1250/engines/muse_spark -j16 SPX_TP4=0 CB_PROFILE=0
```

## Runtime & Hardware Invariants (gfx1250)

- **Native 4-rank TP4/EP4:** Run 4 physical SPX ranks directly (`SPX_TP4=1`). Do not emulate 8 logical ranks via `SET_CU_MASK`.
- **VRAM kernargs:** Keep kernarg rings in local VRAM (`KFD_ALLOC_VRAM_PUBLIC`), not host GTT.
- **Persistent kernels:** `grid_x` must match compile-time `PERSIST_WGS` (256 CUs/GPU under SPX).
- **Split-K & kernarg bounds:** Ensure `M * N * split_k * 4 <= sk_partials` and avoid kernarg ring overlap before enqueueing to prevent KFD queue faults.
- **WMMA hazards:** Maintain explicit `s_nop` spacing after WMMA instructions prior to LDS/VALU readback.
- **Process isolation:** Avoid concurrent KFD processes on the same GPU; shut down cleanly via `POST /shutdown`.
- **Host C harnesses:** Link against `build/kfd_mgpu.o` with `-no-pie`.

## Kernel Optimizations (SPX_TP4=1)

- **Small-M triple-buffered TDM A+B GEMMs (`k_cb_gemm_{bf16,fp8}_m16_n64_ab.asm`):** 96 VGPRs, 34,560 B LDS, `flags=0/1` (F32/BF16), paired with cold-HBM4 Split-K dispatch (`target_wgs=512, max_sk=8`). Cold rotating-pool microbenchmarks (`M=8`):
  - BF16: `qkvg` 46.3 -> 11.2 us (~10.1 TB/s), `rtr_pexp` 22.5 -> 8.8 us, `o_proj` 17.9 -> 7.3 us, `post_exp` 18.0 -> 6.9 us.
  - FP8 (DFlash2): `df_conv` 17.8 -> 7.1 us, `df_qkv` 18.9 -> 7.8 us, `df_oproj` 17.5 -> 6.1 us, `df_gu` 37.8 -> 12.5 us.
- **Fused single-split FP8 GQA & parallel-burst merge (`k_cb_gqa_mixed_splitkv_fp8.asm`, `k_cb_gqa_splitkv_merge_bf16.asm`):** `n_splits=0` sentinel fuses RMSNorm + sigmoid gate + BF16 write directly, skipping merge (bit-exact, -31 us/layer). Multi-split merge uses 16-way parallel `(m, l)` and `O_part` load bursts (`48 VGPRs`, 0 LDS: 1 vector burst for `<= 16` splits, 4 bursts for 64 splits instead of 64 serial waits).
- **1-hop 4-GPU Lamport AR8k (`k_cb_lamp_{bcast8k_bf16,ar1hop_attn_tail_bf16,ar1hop_8k_f32}.asm`, `k_cb_reduce_splitk_bcast8k_bf16.asm`):** Single-hop 3-peer reduction for `M <= 32`, with Split-K reduction + 8K broadcast fused into one kernel on `o_proj` (`AR8k` stage: 26 -> 18 us/layer at `M=8`, 33 -> 19 us/layer at `M=32`).
- **MoE kernels:** `WAVES_PER_WG=1` (`N_TILE=32`, 26,624 B LDS, 4 WGs/CU, L2-cached scales) + singleton SwiGLU-in-registers in `k_cb_moe_gu_mxfp4_persist.asm` (`M=32`: 45 -> 38 us/layer); `WAVES_PER_WG=2, STAGES=4, WS_PAD=0` (`N_TILE=64`, 45,056 B LDS, 2 WGs/CU) in `k_cb_moe_dn_mxfp4_persist.asm` (`M=8`: 18 -> 15 us/layer, `M=32`: 23 -> 18 us/layer); M16-specialized half-loop for `valid_rows <= 16` in `k_cb_moe_dn_mxfp4_m32_persist.asm`; 1-barrier 256 B LDS reduction in `k_cb_moe_norm_scatter_push_rs_bf16.asm`.
- **DFlash2:** Per-lane bounds-guarded `k_cb_reduce_splitk.asm` (`total_elems % 4 == 0`, enabling Split-K on `N=2576` conv projections), full `M16_N64_AB` dispatch for `M <= 64`, WMMA Split-KV (`n_splits=2..32`, runtime `8` for `c <= 16`), and LM-head row-0 skip (`c_draft * 7`).

## Kernel Verification

```sh
cd arch/gfx1250/engines/muse_spark/serving
gcc -O2 -no-pie test_tp4_kernels.c ../build/kfd_mgpu.o -lm -o build/test_tp4_kernels
./build/test_tp4_kernels
```
