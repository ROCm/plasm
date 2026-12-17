# arch/gfx950/: rules

The root `AGENTS.md` and `arch/AGENTS.md` also apply.

## Scope

gfx950 is CDNA4 (MI350X, MI355X). This folder holds:

- `runtime/`: `kfd.asm`, the zero-libc AQL driver for `/dev/kfd`, with `kfd_consts.inc` and `model_paths.inc`.
- `engines/`: `qwen4`, `dense`, `glm53_744b`, `glm53_flash`, `kimi_k3`, `minimax_m31`. The `qwen4` kernels are ports
  of the same-named gfx1201 kernels in `arch/gfx1201/engines/qwen4/kernels/`.
- `tests/`: `smoke/`, `ktest/` (the GPU kernel test runner and its `selftest/`) and `qwen4/<group>/` (kernel tests).
- `bench/`: dispatch and synthetic benchmarks.

gfx950 tests outside this folder: `tests/rocjitsu/test_gfx950_kernels.py` and `tests/kimi_k3/` (CPU emulator).

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| ISA and wave size | GFX9.5, wave64 only. EXEC and VCC are 64-bit SGPR pairs (VCC is `s[106:107]`). The wave id in a workgroup is `tid >> 6`. | `toolchain/isa/cdna4_gfx950.inc` |
| Encoders | `%include "cdna4_gfx950.inc"` (`C4_*` macros). Engine extras: `engines/qwen4/kernels/c4_extra_<group>.inc`. | `toolchain/isa/` |
| Wait counters | One `s_waitcnt` word. `vmcnt` counts loads and stores. SMEM and LDS share `lgkmcnt`, and SMEM can return out of order. | `cdna4_gfx950.inc`, `engines/qwen4/PORTING.md` |
| Hazards | No hardware interlock. Macros: `C4_HAZ_TRANS`, `C4_HAZ_VALU_SGPR`, `C4_HAZ_VALU_SGPR_VMEM`, `C4_HAZ_VALU_SGPR_LANESEL`, `C4_HAZ_DPP`, `C4_HAZ_EXEC_DPP`, `C4_HAZ_READLANE`, `C4_HAZ_STORE_DATA`, `C4_HAZ_DOT`. The reduction macros (`C4_ROW16_RED`, `C4_RED_PL16`, `C4_RED_PL32`, `C4_HALF32_RED`, `C4_WAVE64_RED` and their `_SUM`/`_MAX` forms) contain their own waits. | `cdna4_gfx950.inc` |
| MFMA hazards | Not in the shared encoder. `C4_HAZ_MFMA` (18 wait states), `C4_HAZ_MFMA_F8` (32) and `PF_HAZ_MFMA` live in `engines/qwen4/kernels/` (`c4_extra_attn.inc`, `c4_extra_idx.inc`, `c4_extra_moe.inc`, `pf_extra.inc`). Only `qwen4` uses MFMA. | `engines/qwen4/kernels/` |
| GLOBAL immediate offset | 13-bit signed: -4096 to 4095. The encoder masks the field, so a larger offset assembles to a wrong address with no error. | `C4_GLOBAL` in `cdna4_gfx950.inc` |
| SMEM immediate offset | 21-bit, masked the same way. SMEM ignores the low 2 address bits, so the address must be dword aligned. Unaligned GLOBAL dword loads work. | `C4_SMEM_LOAD`, `PORTING.md` |
| Register alignment | SGPR pairs start at an even SGPR. 64- and 128-bit VGPR tuples in memory ops start at an even VGPR. The disassembler accepts odd tuples; only an llvm-mc re-assembly finds them. | `PORTING.md` |
| DPP | GFX9 has no `row_xmask` and no `row_share`. A DPP read from an inactive lane returns the reading lane's own old value. | `PORTING.md` |
| LDS | 64 KiB per workgroup is the safe limit in use. The CU has 160 KiB. | `PORTING.md` |
| Workgroup id | `s2`, the first SGPR after the kernarg pointer `s[0:1]`. The descriptor enables it with `rsrc2_extra` = `0x80`. There is no `ttmp9` id. | `cdna4_gfx950.inc`, `tests/smoke/k_smoke.asm` |
| Kernel file layout | `CDNA4_KERNEL_DESC 256, kernarg_bytes, lds_bytes, vgprs, sgprs, 0x80[, agprs]`, then `times (256 - 64) db 0`. Code starts at +0x100. `sgprs` sets the SGPR blocks (gfx12 ignores it; gfx950 does not). `vgprs` rounded up to 4, plus `agprs`, must be at most 512. | `cdna4_gfx950.inc` |
| Launch | `kfd_enqueue(desc, kernarg, grid_x, block_x, lds_bytes, barrier)`. `grid_x` is the total number of work-items. `lds_bytes` goes into the AQL packet unchanged; the runtime does not read the descriptor LDS value. | `runtime/kfd.asm` |
| Queue and partition | AQL queue, not direct PM4. In SPX mode the CP splits one dispatch across 8 XCCs, and each XCC has its own L2. No gfx950 Makefile has a partition flag. | `runtime/kfd.asm` |
| GPU selection | The runtime takes the first KFD node with `gfx_target_version` 90500. `PLASM_KFD_NODE=<N>` picks node N. `PLASM_RENDER_NODE=<path>` sets the render node. | `runtime/kfd.asm` |
| Verifier | `python3 toolchain/verify/rdna.py --arch gfx950 --objdump <llvm-objdump> --skip-desc 256 <bin>` must report `0 invalid instructions`. `rdna.py` forwards to `amdgpu.py`. | `engines/qwen4/Makefile` |
| Encoder check | `python3 toolchain/verify/cdna4_verify.py` compares every encoder test line with `llvm-mc -mcpu=gfx950`. It needs `llvm-mc` on `PATH` or `LLVM_BIN=<dir>`. | `toolchain/verify/cdna4_verify.py` |
| ktest | A test script builds a job file on the CPU. `tests/ktest/ktest_remote.sh <job dir>` runs `build/ktest` locally, or on `KTEST_HOST` over ssh. `KTEST_RUNNER` prefixes the `ktest` command. | `tests/ktest/ktest.py`, `ktest_remote.sh` |

## Rules

| ID | Rule |
| --- | --- |
| GFX950-1 | Use all 64 lanes. To port a gfx1201 kernel with `block_x = 32`, prefer a K-split: block 64, both halves on the same rows, combine with `C4_RED_PL32` or `C4_WAVE64_RED`. Use two virtual wave32s per wave64 (`C4_HALF32_RED`, row addresses in VGPRs) only when a K-split does not fit. Record the mapping in the engine kernel table. |
| GFX950-2 | Load data that is not dword aligned (for example Q8_0 34-byte and Q6_K 210-byte blocks) with GLOBAL loads, never with `s_load`. |
| GFX950-3 | After an SMEM load, wait with `lgkmcnt(0)`. A nonzero count is not safe because SMEM can return out of order. |
| GFX950-4 | Data that workgroups of one kernel share (atomics, flags, partial sums) uses `sc1` (device scope), because the XCCs have separate L2s. Data from one kernel to the next needs nothing extra: the AQL packet fences flush and invalidate between kernels. |
| GFX950-5 | Pass the full LDS size of the kernel as `lds_bytes` at every launch. |
| GFX950-6 | Judge a ktest run by the `check` step of the test script (it prints `ALL PASS`). `ktest_remote.sh` ignores the exit status of `ktest`. A missing `out.bin` means the run failed. |
| GFX950-7 | Select the GPU with `PLASM_KFD_NODE=<N>`. With `KTEST_HOST`, `ktest_remote.sh` does not pass your environment to the remote host, so set `KTEST_RUNNER="env PLASM_KFD_NODE=<N>"`. |
| GFX950-8 | For timing, build the job with `KTEST_REPS=N` and run with `KTEST_VRAM=1`. Use N > 1 only for a kernel whose output does not feed its own input. |

## Verify

No GPU needed:

```bash
make verify-gfx950                                    # assemble, verify and link every gfx950 target
python3 toolchain/verify/cdna4_verify.py              # shared encoders vs llvm-mc
python3 tests/rocjitsu/run_rocjitsu_test.py --arch gfx950   # CPU emulator; needs the rocjitsu mirage CLI
```

Plain `pytest` on the rocjitsu files skips every test outside a mirage session; use the runner above.
Several verify loops pipe the verifier through `tail -n 1`, so make can exit 0 after a failed kernel. Read
the last line for each kernel: it must say `0 invalid instructions`.

Needs a gfx950 GPU (MI355X). `make verify-gfx950` builds the kernels and `build/ktest` first.

```bash
make -C arch/gfx950/tests/smoke run
python3 arch/gfx950/tests/qwen4/<group>/<test>.py build <job> [case-prefix ...]
arch/gfx950/tests/ktest/ktest_remote.sh arch/gfx950/tests/qwen4/<group>/jobs/<job>
python3 arch/gfx950/tests/qwen4/<group>/<test>.py check <job> [case-prefix ...]
```

The reduction macros have a bit-exact self-test: `make -C arch/gfx950/tests/ktest/selftest`, then
`red_test.py build`, `ktest_remote.sh arch/gfx950/tests/ktest/selftest/jobs/red`, `red_test.py check`.
