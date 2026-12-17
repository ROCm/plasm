# arch/gfx1030/: rules

The root `AGENTS.md` and `arch/AGENTS.md` also apply.

## Scope

gfx1030 is RDNA2 (Navi 21). The tree is a port of `arch/gfx1201/`: most kernel files are the gfx1201 file at the
same path with the encoder include changed. This folder holds:

- `runtime/`: `kfd.asm`, the zero-libc direct PM4 driver for `/dev/kfd`, with `kfd_consts.inc` and `model_paths.inc`.
- `engines/`: `qwen4`, `qwen4-dflash2` (with the AVX-512 `cpu_drafter/`), `qwen4-exl3`, `dense`.
- `tests/`: `smoke/` (GPU smoke test).

gfx1030 code outside this folder: `toolchain/isa/rdna2_gfx1030.inc` and `toolchain/isa/tests/rdna2_gfx1030_tests.asm`.
The test file includes `engines/qwen4-exl3/kernels/exl3_isa.inc` from this folder.

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| ISA and wave size | RDNA2 (GFX10.3). Wave32: the descriptor sets the Wave32 bit. | `toolchain/isa/rdna2_gfx1030.inc` |
| Encoders | `%include "rdna2_gfx1030.inc"`. It keeps the gfx1201 names (`R4_*`, `RDNA4_KERNEL_DESC`) with GFX10.3 encodings. `qwen4-exl3` extras: `engines/qwen4-exl3/kernels/exl3_isa.inc`. | `toolchain/isa/rdna2_gfx1030.inc` |
| Workgroup id | `S_TTMP9` is defined as `2`: the id is in `s2`, after the kernarg pointer `s[0:1]`. `RDNA4_KERNEL_DESC` always sets TGID_X_EN. The gfx1201 entry `R4_S_MOV_B32 2, S_TTMP9` becomes `s_mov_b32 s2, s2`. | `rdna2_gfx1030.inc` |
| Wait counters | `vmcnt` for loads, `vscnt` for stores (`s_waitcnt_vscnt`), and `lgkmcnt`, which SMEM and LDS share. `R4_S_WAIT_KMCNT N` waits for `lgkmcnt(0)` for every N. The wait macros range-check the count with `%error`. | `rdna2_gfx1030.inc` |
| GLOBAL offset | 12-bit signed (-2048 to 2047). For a larger constant offset the macro adds a multiple of 2048 to the 32-bit vaddr before the access and subtracts it after, unless the load overwrites vaddr. vaddr plus that part must stay in [0, 2^32). `%error` for a 64-bit vaddr (`saddr` = `S_NULL`) and for a store whose vaddr overlaps its data. | `rdna2_gfx1030.inc` |
| SMEM and DS offsets | SMEM: 21-bit signed, range-checked with `%error`. `R4_S_LOAD_B96` is a 64-bit and a 32-bit load into an even destination. DS: 16-bit, masked with no error. | `rdna2_gfx1030.inc` |
| VOPD | `R4_V_DUAL_*` assembles as two VOP2 ops. `%error` if the two destinations overlap or the pair has a dependency cycle. | `rdna2_gfx1030.inc` |
| Not on gfx1030 | WMMA (`R4_V_WMMA_I32_16X16X16_I8` stops with `%error`, so the EXL3 INT8 targets do not build), `s_load_b96`, `v_dual_*` and the split `s_wait_*` counters. The encoders have no FP8 macros. dot4 has two forms: i8 x i8 and u8 x u8 (`R4_V_DOT4_I32_IU8`). | `rdna2_gfx1030.inc`, `engines/qwen4-exl3/kernels/exl3_isa.inc`, root `Makefile` |
| Kernel file layout | `RDNA4_KERNEL_DESC 256, kernarg_bytes, lds_bytes, vgprs, sgprs, 0x80`, then `times (256 - 64) db 0`. Code starts at +0x100. VGPRs are counted in blocks of 8; `sgprs` is ignored. IEEE_MODE is 0. | `rdna2_gfx1030.inc` |
| Launch | `kfd_enqueue(desc, kernarg, grid_x, block_x, lds_bytes, barrier)` writes `DISPATCH_DIRECT` with `grid_x / block_x` workgroups, so `grid_x` is the total number of work-items. LDS is the larger of `lds_bytes` and the descriptor value, in 512-byte blocks. | `runtime/kfd.asm` |
| GPU selection | The runtime takes the first KFD node (0 to 15) with `gfx_target_version` exactly 100300. `PLASM_KFD_NODE=<N>` picks node N. `PLASM_RENDER_NODE=<path>` sets the render node. | `runtime/kfd.asm` |
| Kernel slots | `qwen4` copies each kernel `.bin` to a `KSLOT_*` offset (`qwen4_consts.inc`; spacing mostly 0x1000). Its `LOAD_K` has no size check. | `engines/qwen4/main.asm`, `engines/qwen4/qwen4_consts.inc` |
| Kernel copies | `engines/qwen4-dflash2/q4_kernels/` holds copies of `engines/qwen4/kernels/`; most files are identical. `qwen4-exl3` builds from the dflash2 copies. | Makefiles |
| Verifier | `python3 toolchain/verify/amdgpu.py --arch gfx1030 --skip-desc 256 <bin>` must report `0 invalid instructions`. It also fails a kernel without entry offset 256, RSRC3 = 0, IEEE_MODE 0, TGID_X_EN, 2 user SGPRs and the Wave32 bit, or with an undecodable word or one of the instructions above. The gfx1030 Makefiles pass no `--objdump`, so it always runs `/opt/rocm/llvm/bin/llvm-objdump`. | engine Makefiles, `toolchain/verify/amdgpu.py` |
| Encoder check | `python3 toolchain/verify/cdna4_verify.py --mcpu gfx1030` compares each line of `rdna2_gfx1030_tests.asm` (`;=` bytes, `;~` descriptors, `;!` expected errors) with `llvm-mc -mcpu=gfx1030 -mattr=+wavefrontsize32`. `tests/smoke` runs it in `make verify`. | `toolchain/verify/cdna4_verify.py`, `tests/smoke/Makefile` |
| CPU emulator | The rocjitsu harness has no gfx1030 profile. Kernel tests run on the GPU. | `tests/rocjitsu/harness.py` |

## Rules

| ID | Rule |
| --- | --- |
| GFX1030-1 | When you fix a kernel, check the gfx1201 file at the same path (REUSE-3). A fix to a file in `engines/qwen4/kernels/` goes to its copy in `engines/qwen4-dflash2/q4_kernels/` in the same PR, and the other way round. |
| GFX1030-2 | Read the workgroup id (`S_TTMP9`, which is `s2`) before any instruction writes `s2`. |
| GFX1030-3 | Keep GLOBAL offsets in -2048 to 2047 where you can. A larger offset needs a 32-bit vaddr with `saddr` and adds two VALU ops with literals to each access. |
| GFX1030-4 | When a kernel grows, check its `.bin` size against the distance to the next `KSLOT_*`. A kernel that is too big overwrites the next one with no error. |
| GFX1030-5 | After you change `engines/qwen4-exl3/kernels/exl3_isa.inc`, run `cdna4_verify.py --mcpu gfx1030`: the shared encoder test file includes it. |

## Verify

No GPU needed:

```bash
make verify-gfx1030                                   # assemble, verify and link every gfx1030 target
python3 toolchain/verify/cdna4_verify.py --mcpu gfx1030   # encoders vs llvm-mc
```

Needs a gfx1030 GPU:

```bash
make -C arch/gfx1030/tests/smoke run
make -C arch/gfx1030/engines/dense test
```
