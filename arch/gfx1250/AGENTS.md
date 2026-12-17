# arch/gfx1250/: rules

The root `AGENTS.md` and `arch/AGENTS.md` also apply.

## Scope

gfx1250 is MI455X. This folder holds:

- `runtime/`: `kfd_mgpu.asm` (the multi-GPU AQL driver that every engine links), `kfd.asm` (a single-GPU direct PM4
  driver that only `tests/smoke` uses) and `kfd_consts.inc`.
- `engines/`: `muse_spark` (with `dflash2/` and `serving/`), `ergo`, `glm53_744b`, `glm53_flash`, `kimi_k3`,
  `minimax_m31`.
- `tests/`: `smoke/` and `muse_spark/` (CPU tests `test_*_cpu.py`, opt-in four-GPU tests `*_test.py`).
- `tools/`: `k_wmma_probe.asm`.

gfx1250 code outside this folder: `toolchain/isa/gfx1250_strict.inc`, `toolchain/isa/tests/test_gfx1250_wmma.py`,
`tests/rocjitsu/test_gfx1250_kernels.py` and `tests/kimi_k3/`. `muse_spark` and `minimax_m31` link parts of
`serving/` (`serving/AGENTS.md`).

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| ISA and wave size | The repo calls it CDNA5. The encoders reuse the GFX12 (gfx1201) encodings and add gfx1250 ones. Wave32 only: the descriptor sets the Wave32 bit. | `tests/rocjitsu/harness.py`, `toolchain/isa/gfx1250_strict.inc` |
| Encoders | `%include "gfx1250_strict.inc"`, which includes `rdna4_gfx12.inc`. It adds WMMA (`G1250_V_WMMA_F32_16X16X32_BF16`, `G1250_V_WMMA_F32_16X16X64_FP8`, `G1250_V_WMMA_SCALE_F32_16X16X128_FP4`), TDM (`G1250_TENSOR_LOAD_TO_LDS`, `G1250_S_WAIT_TENSORCNT`) and wide DS ops. | `toolchain/isa/gfx1250_strict.inc` |
| Wait counters | GFX12 split counters (`s_wait_loadcnt`, `s_wait_storecnt`, `s_wait_dscnt`, `s_wait_kmcnt`) and `s_wait_tensorcnt` for TDM. The strict verifier rejects the legacy `s_waitcnt`. | `rdna4_gfx12.inc`, `toolchain/verify/amdgpu.py` |
| Hazards | No hazard macros. WMMA gap: a VALU op that uses the registers of a WMMA needs at least 4 other VALU ops after `v_wmma_f32_16x16x32_bf16`, and at least 1 after the fp8 and scaled f8f6f4 forms. `v_nop` counts; `s_nop` and memory ops do not. A WMMA that feeds its D into C of the same accumulator needs no gap. | `toolchain/isa/tests/test_gfx1250_wmma.py` |
| Immediate offsets | GLOBAL and SMEM: 24-bit signed. DS: 16-bit. The encoders mask the field with no error. | `rdna4_gfx12.inc` |
| LDS | At most 320 KiB per workgroup. Only the strict verifier checks it. | `toolchain/verify/amdgpu.py` |
| Workgroup id | Read `ttmp9` at kernel entry: `R4_S_MOV_B32 2, S_TTMP9`. Descriptors set `rsrc2_extra` = `0x80`. | engine kernels |
| Kernel file layout | `GFX1250_KERNEL_DESC 256, kernarg_bytes, lds_bytes, vgprs, sgprs, 0x80` (the `RDNA4_KERNEL_DESC` layout; `sgprs` is ignored), then `times (256 - 64) db 0`. Code starts at +0x100. | `gfx1250_strict.inc`, `tests/smoke/k_smoke.asm` |
| Launch | `kfd_mgpu_enqueue(gpu, desc, kernarg, grid_x, block_x, lds_bytes)`. `grid_x` is the total number of work-items. The packet LDS size is the larger of `lds_bytes` and the descriptor value. | `runtime/kfd_mgpu.asm` |
| GPU selection | `kfd_mgpu_init(n)` opens KFD topology nodes 2, 3, ... in order (up to node 9); node 2 is GPU 0. `kfd.asm` opens node 2 only. No environment variable picks the GPUs. | `runtime/kfd_mgpu.asm`, `runtime/kfd.asm` |
| Partition flag | `SPX_TP4=1`: 4 GPUs in SPX mode, TP4/EP4 (`-DMS_SPX_TP4` in `muse_spark`, its subfolders and `serving/`; `-DMM_SPX_TP4` in `minimax_m31`). `SPX_TP4=0` (default): 8 DPX ranks, TP8/EP8. Other engines have no such flag. The build does not change the hardware partition. | engine Makefiles, `engines/minimax_m31/SPX.md` |
| Flag tracking | `minimax_m31` rebuilds its mode objects when `SPX_TP4` changes (stamp file `build/.spx_tp4`). `muse_spark`, `muse_spark/dflash2`, `muse_spark/serving` and `serving/` do not see a flag change. | Makefiles |
| Strict mode | `ARCH=gfx1250-strict` (or `TARGET=`) defines `GFX1250_STRICT=1`, which no code reads, and runs `amdgpu.py --arch gfx1250-strict`. Only that mode checks LDS <= 320 KiB, entry offset 256, the Wave32 bit, an `s_endpgm` and no legacy `s_waitcnt`. `make verify` uses `--arch gfx1250`. | `Makefile`, `toolchain/verify/amdgpu.py` |
| Persistent kernels | Kernels with `PERSIST_WGS` > 0 set a fixed workgroup count for one CU count (for example 256, 288, 384). | `engines/muse_spark/kernels/` |
| Verifier | `python3 toolchain/verify/amdgpu.py --arch gfx1250 --objdump <llvm-objdump> --skip-desc 256 <bin>` must report `0 invalid instructions`. | engine Makefiles |
| Tools | `llvm-mc` and `llvm-objdump` that know gfx1250. The WMMA test skips without one; point `LLVM_MC` at it. | `tests/muse_spark/test_wmma_hazard_cpu.py` |

## Rules

| ID | Rule |
| --- | --- |
| GFX1250-1 | When you switch `SPX_TP4`, run `make clean` in `muse_spark`, `muse_spark/dflash2`, `muse_spark/serving` and `serving/` first. Then pass the same value to every `make` call, `verify` included. |
| GFX1250-2 | Use an `SPX_TP4=1` build only on GPUs in SPX mode (4 KFD nodes) and an `SPX_TP4=0` build only in DPX mode (8 nodes). Never change the partition yourself. |
| GFX1250-3 | After you add or change a WMMA kernel, run `test_wmma_hazard_cpu.py`. Fill a short gap with VALU work or `v_nop`, not `s_nop`. A new WMMA form needs its minimum gap in `violations()` of `toolchain/isa/tests/test_gfx1250_wmma.py`; the scanner stops on an unknown form. |
| GFX1250-4 | Wait with `G1250_S_WAIT_TENSORCNT` before you read LDS that `G1250_TENSOR_LOAD_TO_LDS` writes. |
| GFX1250-5 | Launch a persistent kernel with exactly `PERSIST_WGS` workgroups. Check the value again when the CU count or the partition mode changes. |
| GFX1250-6 | Keep kernarg buffers in local VRAM (`KFD_ALLOC_VRAM_PUBLIC`), not in host GTT. |
| GFX1250-7 | Run one KFD process at a time on a set of GPUs. Stop a serving engine with `POST /shutdown` (`muse_spark` and `minimax_m31` have it). |
| GFX1250-8 | After a kernel or descriptor change, run `make verify-gfx1250-strict` as well, and report its result. |

## Verify

No GPU needed:

```bash
make verify-gfx1250                                         # builds serving/ first, then every gfx1250 target
make verify-gfx1250-strict                                  # the same with the strict verifier checks
make -C arch/gfx1250/engines/muse_spark SPX_TP4=1 all verify   # SPX build (after GFX1250-1)
python3 -m pytest arch/gfx1250/tests/muse_spark             # CPU tests; the four-GPU tests skip
LLVM_MC=/opt/rocm/llvm/bin/llvm-mc python3 -m pytest arch/gfx1250/tests/muse_spark/test_wmma_hazard_cpu.py
make -C arch/gfx1250/engines/muse_spark/serving test-preempt
python3 tests/rocjitsu/run_rocjitsu_test.py --arch gfx1250-strict   # CPU emulator, waitcnt checks on
```

Plain `pytest` on the rocjitsu files skips every test outside a mirage session; use the runner above. Many
CPU tests skip when `nasm`, `gcc`, `make` or a gfx1250 `llvm-mc` is missing: count the skips. Several verify
loops pipe the verifier through `tail -n 1`, so make can exit 0 after a failed kernel. Read the last line
for each kernel: it must say `0 invalid instructions`.

Needs gfx1250 GPUs:

```bash
make -C arch/gfx1250/tests/smoke run                        # one GPU (KFD node 2)
PLASM_RUN_GFX1250_TP4=1 python3 -m pytest arch/gfx1250/tests/muse_spark/tp4_kernels_test.py   # 4 GPUs, SPX
```

The other opt-in tests also need `PLASM_MUSE_MODEL_DIR`; their docstrings give the commands.
