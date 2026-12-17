# arch/gfx90a/: rules

The root `AGENTS.md` and `arch/AGENTS.md` also apply.

## Scope

gfx90a is CDNA2 (MI250, MI210). The tree is a port of `arch/gfx950/`: most files have a copy at the same path under
`arch/gfx950/` and `arch/gfx942/`. This folder holds:

- `runtime/`: `kfd.asm`, the zero-libc AQL driver for `/dev/kfd`, with `kfd_consts.inc` and `model_paths.inc`.
- `engines/`: `qwen4`, `dense`, `glm53_744b`, `glm53_flash`, `kimi_k3`, `minimax_m31`. `engines/qwen4/PORTING.md`
  is the porting contract of the `qwen4` kernels.
- `tests/`: `smoke/`, `ktest/` (the GPU kernel test runner and its `selftest/`) and `qwen4/<group>/` (kernel tests).
- `bench/`: dispatch and synthetic benchmarks.

gfx90a code outside this folder: `toolchain/isa/cdna2_gfx90a.inc`, `toolchain/isa/tests/cdna2_gfx90a_tests.asm`,
`toolchain/verify/cdna2_check.py` and `toolchain/verify/cdna2_hazards.py`.

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| ISA and wave size | CDNA2 (GFX9.0.10), wave64 only. EXEC and VCC are 64-bit SGPR pairs. The wave id in a workgroup is `tid >> 6`. | `toolchain/isa/cdna2_gfx90a.inc`, `runtime/kfd.asm`, `engines/qwen4/PORTING.md` |
| GPU layout | Each GCD is a separate KFD agent with one XCC: two agents per MI250, one per MI210. Each agent has one L2 and write-through L1s. | `runtime/kfd.asm`, `cdna2_gfx90a.inc` |
| Encoders | `%include "cdna2_gfx90a.inc"`. It keeps the gfx950 names (`C4_*`, `CDNA4_KERNEL_DESC`) with gfx90a encodings. A macro that gfx90a lacks stops with `%error`; where a replacement exists, the error names it (for example `C4_MFMA_F32_16X16X32_BF16_X`, `C4_MFMA_I32_16X16X32_I8_X`, `C4_PERMLANE16_SWAP_X`, `C4_DOT2C_F32_BF16_X`). Engine extras: `engines/qwen4/kernels/c4_extra_<group>.inc`, each with a `_tests.asm` file. | `toolchain/isa/cdna2_gfx90a.inc`, `engines/qwen4/kernels/` |
| Not on gfx90a | FP8 and BF8 (every FP8 macro stops with `%error`), XF32 MFMA, `v_mov_b64`, `v_lshl_add_u64`, `ds_pk_add_*`, `global_load_lds_*`, `global_atomic_pk_add_bf16` and the XCC_ID register. BF16 MFMA uses only the `_1k` encodings. `cdna2_check.py` fails a kernel that contains one of them. | `cdna2_gfx90a.inc`, `toolchain/verify/cdna2_check.py` |
| qwen4 build limits | `FP8`, `C4`, `C4_EXPSTAT` or `PF_C1` set to nonzero stops the Makefile with an error, and `MAX_SEQ` must be 2048. There is no `kernels/Makefile.pf`. | `engines/qwen4/Makefile` |
| Cache bits | `CPOL_SC0` or `CPOL_SC1` encodes `glc`; `CPOL_NT` encodes `slc`. The `scc` bit is never encoded, and `cdna2_check.py` fails a memory op that has it. `CPOL_SYS` alone is not a system fence. Fences: `C4_AGENT_RELEASE`, `C4_AGENT_ACQUIRE`, `C4_SYSTEM_RELEASE`, `C4_SYSTEM_ACQUIRE`. | `cdna2_gfx90a.inc`, `cdna2_check.py` |
| Wait counters | One `s_waitcnt` word. `vmcnt` counts loads and stores. SMEM and LDS share `lgkmcnt`, and SMEM can return out of order. | `cdna2_gfx90a.inc`, `engines/qwen4/PORTING.md` |
| Hazards | No hardware interlock. The shared `C4_HAZ_*` and reduction macros are the gfx950 set, plus `C4_HAZ_MFMA16` for the split MFMA macros (engine: `C4_HAZ_MFMA4`). MFMA (4x4 / 16x16 / 32x32): 5 / 11 / 19 states before a read of D or a VALU write of D, 2 states after a VALU writes an input, 4 after a VALU writes EXEC. `cdna2_hazards.py <bins>` prints likely hazards as warnings; `make verify` does not run it. | `cdna2_gfx90a.inc`, `engines/qwen4/kernels/c4_extra_attn.inc`, `cdna2_hazards.py` |
| `s_nop` | `cdna2_check.py` fails `s_nop` with a count above 7. Some gfx950 kernels use `C4_S_NOP 15`. | `cdna2_check.py`, `arch/gfx950/engines/qwen4/kernels/k_ffn_fp8_b4.asm` |
| Immediate offsets | GLOBAL: 13-bit signed (-4096 to 4095). SMEM: 21-bit, and the address must be dword aligned. DS: 16-bit. The encoders mask the field with no error. | `cdna2_gfx90a.inc`, `engines/qwen4/PORTING.md` |
| LDS | At most 64 KiB (65536 bytes) per workgroup. `CDNA4_KERNEL_DESC` stops with `%error`, `cdna2_check.py` fails the kernel and `kfd_enqueue` exits the process with status 5. | `cdna2_gfx90a.inc`, `cdna2_check.py`, `runtime/kfd.asm` |
| Registers | `cdna2_check.py` fails a kernel that uses a VGPR, AGPR or SGPR above its descriptor counts. 64- and 128-bit VGPR tuples in memory ops start at an even VGPR; only `tests/qwen4/gemv/reasm_check.py` (llvm-mc re-assembly) finds an odd one. | `cdna2_check.py`, `engines/qwen4/PORTING.md` |
| Workgroup id | `s2`, the first SGPR after the kernarg pointer `s[0:1]`. The descriptor enables it with `rsrc2_extra` = `0x80`. | `cdna2_gfx90a.inc` |
| Kernel file layout | `CDNA4_KERNEL_DESC 256, kernarg_bytes, lds_bytes, vgprs, sgprs, 0x80[, agprs]`, then `times (256 - 64) db 0`. Code starts at +0x100. `cdna2_check.py` fails a kernel with nonzero bytes in the padding. | `cdna2_gfx90a.inc`, `cdna2_check.py` |
| Launch | `kfd_enqueue(desc, kernarg, grid_x, block_x, lds_bytes, barrier)`. `grid_x` is the total number of work-items. `lds_bytes` is the AQL group segment size. | `runtime/kfd.asm` |
| GPU selection | The runtime takes the first readable KFD node with `gfx_target_version` 90010 whose render node opens. `PLASM_KFD_NODE=<N>` picks node N. `PLASM_RENDER_NODE=<path>` sets the render node. | `runtime/kfd.asm` |
| Verifier | The Makefiles run `python3 toolchain/verify/amdgpu.py --arch gfx90a --objdump <llvm-objdump> --skip-desc 256 <bin>` (some through `rdna.py`). `make verify-gfx90a` then runs `cdna2_check.py` on every build folder: it also checks the descriptor, LDS, register counts and the instructions above. | engine Makefiles, root `Makefile` |
| Encoder check | `python3 toolchain/verify/cdna4_verify.py --mcpu gfx90a --inc toolchain/isa/cdna2_gfx90a.inc` checks every line of `cdna4_gfx950_tests.asm` that is not marked `; gfx950-only`. `--tests toolchain/isa/tests/cdna2_gfx90a_tests.asm` adds the gfx90a lines. `make verify` runs both, but not the engine `_tests.asm` files. | `tests/smoke/Makefile`, `toolchain/verify/cdna4_verify.py` |
| Build coverage | `make verify-gfx90a` builds the default `qwen4` engine. It does not assemble the kernels that only `DF2=1`, `N_SEQ` or `kernels/Makefile.dflash` build. | root `Makefile`, `engines/qwen4/Makefile` |
| ktest | `ktest_remote.sh` exits nonzero when `ktest` fails or `out.bin` is missing or empty. `KTEST_RUNNER` is split on spaces, with no shell syntax. With `KTEST_HOST` it runs in `~/${KTEST_DIR:-plasm-gfx90a}/ktest/<job>` and does not pass your environment. `KTEST_STREAM=1` sends tar archives over ssh when the runner does not share the home folder of `KTEST_HOST`. | `tests/ktest/ktest_remote.sh` |
| CPU emulator | The rocjitsu harness has no gfx90a profile. Kernel tests run on the GPU. | `tests/rocjitsu/harness.py` |

## Rules

| ID | Rule |
| --- | --- |
| GFX90A-1 | When you fix a file here, check its copies at the same path under `arch/gfx950/` and `arch/gfx942/` (REUSE-3). |
| GFX90A-2 | gfx90a has no FP8. Decode FP8 data in software, as the LDS table in `engines/glm53_744b/kernels/k_glm_gemv_fp8.asm` does. Never remove the FP8 guards in the encoder or in `engines/qwen4/Makefile`. |
| GFX90A-3 | Data that workgroups of one kernel share: `C4_AGENT_RELEASE` before you publish it; wait for the load or atomic, then `C4_AGENT_ACQUIRE`. Host-visible data needs `C4_SYSTEM_RELEASE` and `C4_SYSTEM_ACQUIRE`, not only `CPOL_SYS`. |
| GFX90A-4 | Write a wait of more than 8 states as several `C4_S_NOP` of at most 7. |
| GFX90A-5 | Keep LDS at or below 64 KiB per workgroup. Retile a gfx950 kernel that uses more. |
| GFX90A-6 | After you change a `c4_extra_<group>.inc`, run `cdna4_verify.py --mcpu gfx90a` with `--inc` and `--tests` for that file (Verify). `make verify` does not, and without `--mcpu` the check runs for gfx950. |
| GFX90A-7 | After you change a kernel that only `DF2=1` or `Makefile.dflash` builds, build that configuration and run `cdna2_check.py` on its build folder (Verify). |
| GFX90A-8 | Select the GPU (one GCD) with `PLASM_KFD_NODE=<N>`. With `KTEST_HOST`, set `KTEST_RUNNER="env PLASM_KFD_NODE=<N>"`. |

## Verify

No GPU needed:

```bash
make verify-gfx90a                                     # assemble, verify and link every gfx90a target
python3 toolchain/verify/cdna4_verify.py --mcpu gfx90a --inc arch/gfx90a/engines/qwen4/kernels/c4_extra_<group>.inc \
    --tests arch/gfx90a/engines/qwen4/kernels/c4_extra_<group>_tests.asm
make -C arch/gfx90a/engines/qwen4/kernels -f Makefile.dflash all verify
make -C arch/gfx90a/engines/qwen4 DF2=1 all
python3 toolchain/verify/cdna2_check.py --objdump /opt/rocm/llvm/bin/llvm-objdump arch/gfx90a/engines/qwen4/build
python3 arch/gfx90a/tests/qwen4/gemv/reasm_check.py <bin> ...   # llvm-mc re-assembly; llvm-mc on PATH
python3 toolchain/verify/cdna2_hazards.py <bin> ...             # hazard warnings, nonfatal
```

Needs a gfx90a GPU (MI250 or MI210). `make verify-gfx90a` builds the kernels and `build/ktest` first.

```bash
make -C arch/gfx90a/tests/smoke run
python3 arch/gfx90a/tests/qwen4/<group>/<test>.py build <job> [case-prefix ...]
arch/gfx90a/tests/ktest/ktest_remote.sh arch/gfx90a/tests/qwen4/<group>/jobs/<job>
python3 arch/gfx90a/tests/qwen4/<group>/<test>.py check <job> [case-prefix ...]
```

The reduction macros have a bit-exact self-test: `make -C arch/gfx90a/tests/ktest/selftest`, then
`red_test.py build`, `ktest_remote.sh arch/gfx90a/tests/ktest/selftest/jobs/red`, `red_test.py check`.
