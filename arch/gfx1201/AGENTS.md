# arch/gfx1201/: rules

The root `AGENTS.md` and `arch/AGENTS.md` also apply.

## Scope

gfx1201 is RDNA4 (Navi 48: Radeon AI PRO R9700, RX 9070 XT). This folder holds:

- `runtime/`: `kfd.asm`, the zero-libc direct PM4 driver for `/dev/kfd`, with `kfd_consts.inc` and `model_paths.inc`.
- `engines/`: `qwen4`, `qwen4-dflash2` (with the AVX-512 `cpu_drafter/`), `qwen4-exl3`, `dense`, `llama3`,
  `muse_glimmer`.
- `tests/`: `smoke/` (GPU smoke test) and `tok/` (tokenizer parity, CPU only).
- `bench/dflash-fp4/`: HIP, OpenCL, C++ and Python evaluation tools. No Makefile builds them.

Other code builds, copies or ports these sources:

- `baremetal/`: EFI images with the `qwen4`, `qwen4-dflash2` and `qwen4-exl3` kernels.
- `arch/gfx1151/` and `arch/gfx1100/`: translated kernels and the `qwen4` engine. gfx1151 also builds the
  `qwen4-dflash2` and `muse_glimmer` engines.
- `arch/gfx1030/`: a copy of `runtime/`, `tests/smoke/` and the `qwen4`, `qwen4-dflash2`, `qwen4-exl3` and `dense`
  engines for RDNA2.
- `engines/qwen4/kernels/` of `arch/gfx950/`, `arch/gfx942/` and `arch/gfx90a/`: ports of the `qwen4` kernels.
- `serving/`: a C port of the `qwen4` tokenizer.

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| ISA and wave size | RDNA4 (GFX12). Wave32: the descriptor sets the Wave32 bit. | `toolchain/isa/rdna4_gfx12.inc` |
| Encoders | `%include "rdna4_gfx12.inc"` (`R4_*`, `RDNA4_KERNEL_DESC`). Some kernels define local `R4_*` macros that the shared file lacks (wide DS loads, WMMA); `engines/qwen4-exl3/kernels/exl3_isa.inc` holds a set. | `toolchain/isa/`, `engines/qwen4-exl3/kernels/` |
| Wait counters | Split counters: `s_wait_loadcnt`, `s_wait_storecnt`, `s_wait_dscnt`, `s_wait_kmcnt`. | `rdna4_gfx12.inc` |
| Hazards | No hazard macros exist for gfx1201. | `toolchain/isa/` |
| Immediate offsets | GLOBAL and SMEM: 24-bit signed. DS: 16-bit. The encoders mask the field with no error. | `rdna4_gfx12.inc` |
| Workgroup id | Read `ttmp9` at kernel entry: `R4_S_MOV_B32 2, S_TTMP9`. Descriptors set `rsrc2_extra` = `0x80`. | engine kernels |
| Kernel file layout | `RDNA4_KERNEL_DESC 256, kernarg_bytes, lds_bytes, vgprs, sgprs, 0x80`, then `times (256 - 64) db 0`. Code starts at +0x100. VGPRs are counted in blocks of 8; `sgprs` is ignored. | `rdna4_gfx12.inc` |
| Launch | `kfd_enqueue(desc, kernarg, grid_x, block_x, lds_bytes, barrier)` writes `DISPATCH_DIRECT` with `grid_x / block_x` workgroups, so `grid_x` is the total number of work-items. LDS is the larger of `lds_bytes` and the descriptor value, in 512-byte blocks. | `runtime/kfd.asm` |
| GPU selection | The runtime prefers the KFD node with `gfx_target_version` 120001. `PLASM_KFD_NODE=<N>` picks node N. `PLASM_RENDER_NODE=<path>` sets the render node. | `runtime/kfd.asm` |
| Kernel slots | Engines copy each kernel `.bin` to a `KSLOT_*` offset in the code arena (`qwen4_consts.inc`; spacing mostly 0x1000). In `engines/qwen4/main.asm`, `LOAD_K slot, blob[, bytes]` stops the assembly with `%error` when the blob is larger than `bytes` (default 4096). `KSLOT_CHECK`, after the last load, stops it when two blobs load at one offset, when a blob loads outside `KSLOT_CODE_SIZE`, or when a blob is longer than the distance to the next loaded slot (NASM then reports `bk_<blob>_SZ` as inconsistently redefined). It sees only the blobs that `LOAD_K` and `LOAD_QSA` load in the build being assembled, with the options and blob sizes of that build. `LOAD_K` in `qwen4-dflash2` and `qwen4-exl3` has no size check. `COPY_K` in `muse_glimmer` stops on a blob over 16 KiB. | `engines/qwen4/main.asm` (`LOAD_K`, `KSLOT_CHECK`), `engines/qwen4-dflash2/dflash2_main.asm`, `engines/qwen4-exl3/exl3_main.asm`, `engines/muse_glimmer/main.asm` |
| Kernel copies | `engines/qwen4-dflash2/q4_kernels/` holds copies of `engines/qwen4/kernels/`; most files are identical. `qwen4-exl3` builds from the dflash2 copies. | Makefiles |
| Copies and ports in other arches | Each file in `arch/gfx1030/` has a file at the same path here. Most gfx1030 kernels differ only in the encoder include. Host files such as `engines/qwen4/main.asm` are older copies (no `KSLOT_CHECK`). `engines/qwen4/kernels/` of gfx950, gfx942 and gfx90a hold ports of the same-named kernels; many name their gfx1201 source in the header comment. | `arch/gfx1030/`, `arch/gfx950/engines/qwen4/kernels/`, `arch/gfx942/engines/qwen4/kernels/`, `arch/gfx90a/engines/qwen4/kernels/` |
| Other builds of these sources | `baremetal/Makefile` assembles kernels from `qwen4/kernels`, `qwen4-dflash2/{q4_kernels,kernels}` and `qwen4-exl3/{kernels,q4_extra}`. `translate/` of gfx1151 and of gfx1100 translates the kernels in its `lists/*.txt`. `tools/build_qwen4.sh` of gfx1151 and of gfx1100 copies every `.asm` and `.inc` of `qwen4/` and reads the `KERNELS` list of `qwen4/Makefile`. gfx1100 builds the `prefill_qwen4.asm` of this folder; gfx1151 replaces it with `arch/gfx1151/engines/qwen4/prefill_qwen4.asm`. `arch/gfx1151/tools/build_dflash2.sh` and `build_muse_glimmer.sh` build the `qwen4-dflash2` and `muse_glimmer` host sources. `serving/qwen4_tokenizer.c` is a C port of the encoder in `qwen4/tokenizer_qwen4.asm`; `serving/gen_qwen4_ucls.py --check` (in `make test-cpu`) fails when `serving/qwen4_ucls.h` does not match its class table. | `baremetal/Makefile`, `arch/gfx1151/tools/`, `arch/gfx1100/tools/build_qwen4.sh`, `serving/qwen4_tokenizer.h`, `serving/gen_qwen4_ucls.py` |
| Verifier | `python3 toolchain/verify/amdgpu.py --skip-desc 256 <bin>` (`--arch` defaults to gfx1201) must report `0 invalid instructions`. `qwen4` passes `--objdump $(LLVM)/llvm-objdump` when `LLVM` is set, and `muse_glimmer` passes `--objdump $(OBJDUMP)`. The other gfx1201 Makefiles pass no `--objdump`, so they run `/opt/rocm/llvm/bin/llvm-objdump`; `LLVM=` does not change that. | engine Makefiles, `amdgpu.py` |
| CPU emulator | The rocjitsu harness has no gfx1201 profile. Kernel tests run on the GPU. | `tests/rocjitsu/harness.py` |

## Rules

| ID | Rule |
| --- | --- |
| GFX1201-1 | A fix to a file in `engines/qwen4/kernels/` goes to its copy in `engines/qwen4-dflash2/q4_kernels/` in the same PR, and the other way round. |
| GFX1201-2 | A kernel change can break other arches. If the kernel is in a `translate/lists/*.txt` of `arch/gfx1151/` or `arch/gfx1100/`, run that translation (Verify). Both translators need a hand rewrite for the integer and FP8 WMMA and the FP8 converts (`isa-map.tsv`). If `baremetal/Makefile` lists it, run `make verify-baremetal`. Check the file at the same path under `arch/gfx1030/` and the ports of the same name in `engines/qwen4/kernels/` of gfx950, gfx942 and gfx90a (REUSE-3), and keep the kernarg ABI the same. |
| GFX1201-3 | A new kernel in the `KERNELS` list of `engines/qwen4/Makefile` also needs a gfx1151 and a gfx1100 kernel. Add it to `lists/qwen4_mtp3.txt` or `lists/qwen4_other.txt` of both translators. Otherwise `build_qwen4.sh` stops with "missing gfx1151 kernel" or "missing gfx11.0 kernel". |
| GFX1201-4 | Host code in `engines/qwen4/` is also the gfx1151 and gfx1100 engine, and `engines/qwen4-dflash2/` and `engines/muse_glimmer/` are also gfx1151 engines. Put code for one of those arches behind an option that only its build script passes (for example `GFX1151_DEC`, `LMH_SCREEN`), so that the gfx1201 build does not change. `QSA_CTX`, `PF_CHUNK` and `PF_QSA` do not separate them: the default gfx1201 build sets them too. A change to the encoder in `tokenizer_qwen4.asm` also goes to `serving/qwen4_tokenizer.c`, and its class table to `serving/qwen4_ucls.h` (`python3 -I serving/gen_qwen4_ucls.py`). |
| GFX1201-5 | `KSLOT_CHECK` checks only the slot map of the build being assembled. After a kernel grows, assemble each build that loads it: `make verify-gfx1201`, and `make gfx1151` and `make gfx1100` for a kernel that they translate, since a translated blob can be larger. `link_check.sh` uses 512-byte placeholders for the translated kernels and does not check their sizes. In `qwen4-dflash2` and `qwen4-exl3`, `LOAD_K` has no check: compare the `.bin` size with the distance to the next `KSLOT_*` by hand. |
| GFX1201-6 | Keep `0x80` in `rsrc2_extra` of a kernel that reads `ttmp9`. The gfx1151 translator maps `ttmp9` to `s2` and needs that bit. |

## Verify

No GPU needed:

```bash
make verify-gfx1201              # assemble, verify and link every gfx1201 target except muse_glimmer
make -C arch/gfx1201/engines/muse_glimmer all verify
make verify-baremetal            # EFI images built from gfx1201 kernels
make gfx1151                     # translate the two qwen4 lists, build the gfx1151 qwen4 engine
make gfx1100                     # translate the two qwen4 lists, build the gfx1100 qwen4 engine
python3 -I serving/gen_qwen4_ucls.py --check   # serving tokenizer table matches tokenizer_qwen4.asm
bash arch/gfx1201/tests/tok/run_tests.sh QWEN4_DIR HEAD_GGUF CORPUS_DIR EXPECT_DIR WORK_DIR   # tokenizer
```

`make gfx1151` and `make gfx1100` translate only `lists/qwen4_mtp3.txt` and `lists/qwen4_other.txt`. Several verify
loops pipe the verifier through `tail -n 1`, so make can exit 0 after a failed kernel. Read the last line for each
kernel: it must say `0 invalid instructions`.

Needs a gfx1201 GPU:

```bash
make -C arch/gfx1201/tests/smoke run
make -C arch/gfx1201/engines/dense test
```
