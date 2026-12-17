# arch/gfx942/: rules

The root `AGENTS.md` and `arch/AGENTS.md` also apply.

## Scope

gfx942 is CDNA3 (MI300X, MI300A, MI325X). The tree is a port of `arch/gfx950/`: most files have a copy at the same
path under `arch/gfx950/`, often also under `arch/gfx90a/`, and many differ only in the arch name and the encoder
include. This folder holds:

- `runtime/`: `kfd.asm`, the zero-libc AQL driver for `/dev/kfd`, with `kfd_consts.inc` and `model_paths.inc`.
- `engines/`: `qwen4`, `dense`, `glm53_744b`, `glm53_flash`, `kimi_k3`, `minimax_m31`. `engines/qwen4/PORTING.md`
  is the porting contract of the `qwen4` kernels.
- `tests/`: `smoke/`, `ktest/` (the GPU kernel test runner and its `selftest/`) and `qwen4/` (kernel tests, in
  `<group>/` folders and at the top level).
- `bench/`: dispatch and synthetic benchmarks.

gfx942 code outside this folder: `toolchain/isa/cdna3_gfx942.inc`, `toolchain/isa/tests/cdna3_gfx942_tests.asm`,
`toolchain/verify/cdna3_check.py` and `toolchain/verify/cdna3_hazards.py`.

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| ISA and wave size | CDNA3 (GFX9.4.2), wave64 only. EXEC and VCC are 64-bit SGPR pairs. The wave id in a workgroup is `tid >> 6`. | `toolchain/isa/cdna3_gfx942.inc`, `runtime/kfd.asm`, `engines/qwen4/PORTING.md` |
| Encoders | `%include "cdna3_gfx942.inc"`. It keeps the gfx950 names (`C4_*`, `CDNA4_KERNEL_DESC`) with gfx942 encodings. A gfx950-only macro stops with `%error` and names its replacement, for example `C4_MFMA_F32_16X16X32_BF16_X`, `C4_CVT_PK_BF16_F32_X`, `C4_DOT2C_F32_BF16_X`, `C4_PERMLANE16_SWAP_X`. Engine extras: `engines/qwen4/kernels/c4_extra_<group>.inc` and `pf_extra.inc`, each with a `_tests.asm` file. | `toolchain/isa/cdna3_gfx942.inc`, `engines/qwen4/kernels/` |
| FP8 | E4M3FNUZ: `moe_common.inc` clamps to +-240, where its gfx950 copy uses OCP E4M3FN and +-448. The checkpoints store OCP E4M3FN; `gguf_qwen4.asm` converts the routed experts to FNUZ at upload. `C4_MFMA_F32_16X16X128_FP8_X` splits the 16x16x128 FP8 MFMA, which gfx942 lacks. | `cdna3_gfx942.inc`, `engines/qwen4/gguf_qwen4.asm`, `engines/qwen4/fp8/conv/conv.py`, `engines/qwen4/kernels/moe_common.inc` |
| Wait counters | One `s_waitcnt` word. `vmcnt` counts loads and stores. SMEM and LDS share `lgkmcnt`, and SMEM can return out of order. | `cdna3_gfx942.inc`, `engines/qwen4/PORTING.md` |
| Hazards | No hardware interlock. The shared `C4_HAZ_*` and reduction macros are the gfx950 set. MFMA waits are engine macros: `C4_HAZ_MFMA`, `C4_HAZ_MFMA_F8`, `PF_HAZ_MFMA`. `toolchain/verify/cdna3_hazards.py <bins>` prints likely hazards as warnings; `make verify` does not run it. | `cdna3_gfx942.inc`, `engines/qwen4/kernels/`, `cdna3_hazards.py` |
| Immediate offsets | GLOBAL: 13-bit signed (-4096 to 4095). SMEM: 21-bit, and the address must be dword aligned. DS: 16-bit. The encoders mask the field with no error; only `C4_GLOBAL_LOAD_LDS_DWORD` range-checks. | `cdna3_gfx942.inc`, `engines/qwen4/PORTING.md` |
| LDS | At most 64 KiB (65536 bytes) per workgroup. `CDNA4_KERNEL_DESC` stops with `%error`, `cdna3_check.py` fails the kernel, `ktest.py` rejects the job and `kfd_enqueue` exits the process with status 5. | `cdna3_gfx942.inc`, `cdna3_check.py`, `tests/ktest/ktest.py`, `runtime/kfd.asm` |
| Registers | `cdna3_check.py` fails a kernel that uses a VGPR, AGPR or SGPR above its descriptor counts. 64- and 128-bit VGPR tuples in memory ops start at an even VGPR; only `tests/qwen4/gemv/reasm_check.py` (llvm-mc re-assembly) finds an odd one. | `cdna3_check.py`, `engines/qwen4/PORTING.md` |
| Workgroup id | `s2`, the first SGPR after the kernarg pointer `s[0:1]`. The descriptor enables it with `rsrc2_extra` = `0x80`. | `cdna3_gfx942.inc` |
| Kernel file layout | `CDNA4_KERNEL_DESC 256, kernarg_bytes, lds_bytes, vgprs, sgprs, 0x80[, agprs]`, then `times (256 - 64) db 0`. Code starts at +0x100. | `cdna3_gfx942.inc` |
| Launch | `kfd_enqueue(desc, kernarg, grid_x, block_x, lds_bytes, barrier)`. `grid_x` is the total number of work-items. `lds_bytes` is the AQL group segment size. | `runtime/kfd.asm` |
| Queue and partition | AQL queue. In SPX mode the CP splits one dispatch across the 8 XCCs of an MI300X, and each XCC has its own L2. Cache bits: `CPOL_SC0`, `CPOL_SC1`, `CPOL_NT`. | `runtime/kfd.asm`, `cdna3_gfx942.inc`, `engines/qwen4/PORTING.md` |
| GPU selection | The runtime takes the first readable KFD node with `gfx_target_version` 90402 whose render node opens. `PLASM_KFD_NODE=<N>` picks node N. `PLASM_RENDER_NODE=<path>` sets the render node. | `runtime/kfd.asm` |
| Verifier | The Makefiles run `python3 toolchain/verify/amdgpu.py --arch gfx942 --objdump <llvm-objdump> --skip-desc 256 <bin>` (some through `rdna.py`). `make verify-gfx942` then runs `cdna3_check.py` on every build folder: it also checks the descriptor, LDS, register counts and gfx950-only instructions. | engine Makefiles, root `Makefile` |
| Encoder check | `python3 toolchain/verify/cdna4_verify.py --mcpu gfx942 --inc toolchain/isa/cdna3_gfx942.inc` checks every line of `cdna4_gfx950_tests.asm` that is not marked `; gfx950-only`. `--tests toolchain/isa/tests/cdna3_gfx942_tests.asm` adds the gfx942 lines. `make verify` runs both, but not the engine `_tests.asm` files. | `tests/smoke/Makefile`, `toolchain/verify/cdna4_verify.py` |
| Build coverage | `make verify-gfx942` builds the default `qwen4` engine. It does not assemble the kernels that only `FP8=1`, `DF2=1`, `N_SEQ` or `kernels/Makefile.dflash` build. | root `Makefile`, `engines/qwen4/Makefile` |
| ktest | `ktest_remote.sh` exits nonzero when `ktest` fails or `out.bin` is missing or empty. `KTEST_RUNNER` is split on spaces, with no shell syntax. With `KTEST_HOST` it runs in `~/${KTEST_DIR:-plasm-gfx942}/ktest/<job>` and does not pass your environment. | `tests/ktest/ktest_remote.sh` |
| CPU emulator | The rocjitsu harness has no gfx942 profile. Kernel tests run on the GPU. | `tests/rocjitsu/harness.py` |

## Rules

| ID | Rule |
| --- | --- |
| GFX942-1 | When you fix a file here, check its copies at the same path under `arch/gfx950/` and `arch/gfx90a/` (REUSE-3). |
| GFX942-2 | When a gfx950 macro stops with `%error`, use the macro that the error names. Never write the gfx950 instruction as raw `dd` words: `cdna3_check.py` fails gfx950-only opcodes. |
| GFX942-3 | Treat FP8 bytes as E4M3FNUZ: clamp and scale with 240, not 448. Convert OCP E4M3FN data on the host before upload, as `gguf_qwen4.asm` does. |
| GFX942-4 | Keep LDS at or below 64 KiB per workgroup. Retile a gfx950 kernel that uses more. |
| GFX942-5 | Data that workgroups of one kernel share (atomics, flags, partial sums) uses `CPOL_SC1` (device scope), because each XCC has its own L2. |
| GFX942-6 | After you change `c4_extra_<group>.inc` or `pf_extra.inc`, run `cdna4_verify.py --mcpu gfx942` with `--inc` and `--tests` for that file (Verify). `make verify` does not, and without `--mcpu` the check runs for gfx950. |
| GFX942-7 | After you change a kernel that only `FP8=1`, `DF2=1` or `Makefile.dflash` builds, build that configuration and run `cdna3_check.py` on its build folder (Verify). |
| GFX942-8 | Select the GPU with `PLASM_KFD_NODE=<N>`. With `KTEST_HOST`, set `KTEST_RUNNER="env PLASM_KFD_NODE=<N>"`. |

## Verify

No GPU needed:

```bash
make verify-gfx942                                     # assemble, verify and link every gfx942 target
python3 toolchain/verify/cdna4_verify.py --mcpu gfx942 --inc arch/gfx942/engines/qwen4/kernels/c4_extra_<group>.inc \
    --tests arch/gfx942/engines/qwen4/kernels/c4_extra_<group>_tests.asm
make -C arch/gfx942/engines/qwen4 FP8=1 all            # FP8 engine and its kernels
make -C arch/gfx942/engines/qwen4/kernels -f Makefile.dflash all verify
python3 toolchain/verify/cdna3_check.py --objdump /opt/rocm/llvm/bin/llvm-objdump arch/gfx942/engines/qwen4/build
python3 arch/gfx942/tests/qwen4/gemv/reasm_check.py <bin> ...   # llvm-mc re-assembly; llvm-mc on PATH
python3 toolchain/verify/cdna3_hazards.py <bin> ...             # hazard warnings, nonfatal
```

Needs a gfx942 GPU (MI300X). `make verify-gfx942` builds the kernels and `build/ktest` first.

```bash
make -C arch/gfx942/tests/smoke run
python3 arch/gfx942/tests/qwen4/<group>/<test>.py build <job> [case-prefix ...]
arch/gfx942/tests/ktest/ktest_remote.sh arch/gfx942/tests/qwen4/<group>/jobs/<job>
python3 arch/gfx942/tests/qwen4/<group>/<test>.py check <job> [case-prefix ...]
```

The reduction macros have a bit-exact self-test: `make -C arch/gfx942/tests/ktest/selftest`, then
`red_test.py build`, `ktest_remote.sh arch/gfx942/tests/ktest/selftest/jobs/red`, `red_test.py check`.
