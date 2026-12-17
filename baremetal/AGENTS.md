# baremetal/: rules

The root `AGENTS.md` also applies.

## Scope

UEFI code that boots a gfx1201 GPU and runs the qwen4 engines with no OS. It holds:

- `efi/`: the PE32+ UEFI application (`entry.asm`, `pe32plus.inc`, `console.inc`, `pci_acpi.inc`, `runtime.inc`,
  `state.inc`, `smp.inc`) and `entry_smp_test.asm` (a separate SMP test image).
- `drivers/amd_gfx12/`: the cold-boot Navi 48 driver (`amd_probe.inc` M0, `amd_m1.inc` PSP and SMU bring-up,
  `amd_m2.inc` MEC and GPUVM, `amd_m3.inc`), the engine drivers (`amd_qwen4*.inc`), `amd_gpuvm.asm`,
  `dflash2_cpu_bm.c` (the CPU drafter), `pack_amdfw.py`, `pci_ids.inc`, `prompt_lookup.inc`, `rdna4_decode_gfx12.inc`.
- `tests/`: `test_amd_gpuvm.py` (offline), `test_prompt_lookup.asm` (CPU) and `boot_vfio_amd.py` (QEMU with a GPU
  passed through by VFIO).
- `Makefile`: builds `BOOTX64.EFI`, `BOOTX64_QWEN4.EFI`, `BOOTX64_QWEN4_DFLASH2.EFI`, `BOOTX64_QWEN4_EXL3_INT8.EFI`
  and `BOOTX64_QWEN4_EXL3_INT8_B16.EFI` in `build/`.

## Facts

| Fact | Value | Where |
| --- | --- | --- |
| Target hardware | Navi 48 (gfx1201) only: PCI ids 0x7551 (Radeon AI PRO R9700) and 0x7550 (RX 9070 XT). PSP and SMU 14.0.3. | `drivers/amd_gfx12/pci_ids.inc`, `amd_m1.inc` |
| Image format | A flat NASM binary with a hand-made PE32+ header: one RWX section, no relocations, RIP-relative code (`default rel`). OVMF can load it above 4 GiB. | `efi/pe32plus.inc`, `efi/entry.asm` |
| Boot flow | Serial console, boot volume, ACPI and PCI scan, load `::/AMDFW.DAT` and `::/MODEL.DAT` (or GGUF shards), `ExitBootServices`, CPU setup, then M0, M1, M2 and the engine, then ACPI S5 shutdown. | `efi/entry.asm` |
| GPU kernels | The Makefile assembles gfx1201 kernels from `arch/gfx1201/engines/qwen4/kernels`, `qwen4-dflash2/{q4_kernels,kernels}` and `qwen4-exl3/{kernels,q4_extra}`, with its own kernel lists per image. It checks each with `amdgpu.py --skip-desc 256`. | `Makefile` |
| Firmware | `pack_amdfw.py` packs the Navi 48 blobs from the host's `/lib/firmware/amdgpu/` into `AMDFW.DAT`. `.gitignore` excludes `AMDFW.DAT`, `MODEL.DAT`, `*.gguf`, `*.efi`, `*.EFI`, `*.img` and `*.iso`. | `drivers/amd_gfx12/pack_amdfw.py`, `.gitignore` |
| CPU drafter | `dflash2_cpu_bm.c` is freestanding: `-ffreestanding -march=znver5`, no stack protector, no unwind tables, linked `-nostdlib` with `dflash2_cpu_bm.ld` and copied to a flat binary. | `Makefile` |
| GPUVM test | `tests/test_amd_gpuvm.py` checks every PDE and PTE bit of `amd_gpuvm.asm` against the Linux `amdgpu_vm.h` and `gmc_v12_0.c` values. No GPU. | `tests/test_amd_gpuvm.py` |
| VFIO harness | `tests/boot_vfio_amd.py` uses `sudo` to unbind the GPU from `amdgpu`, bind it to `vfio-pci` and clear its `reset_method`. It boots QEMU and OVMF with the GPU passed through, then binds the GPU back to `amdgpu`. The device comes from `AMD_PCI_DEV` (default `0000:13:00.0`). | `tests/boot_vfio_amd.py` |
| Register offsets | Comments cite the source of each offset (for example `mp_14_0_2_offset.h`). | `drivers/amd_gfx12/amd_m1.inc` |
| Tools | NASM >= 3.0, gcc >= 14 (for `-march=znver5`), GNU ld and objcopy. The VFIO harness also needs QEMU, OVMF, mtools, `mkfs.vfat` and `xorriso`. | root `Makefile`, `tests/boot_vfio_amd.py` |

## Rules

| ID | Rule |
| --- | --- |
| BM-1 | Never boot a bare-metal image on a real machine and never flash firmware. A human does that. |
| BM-2 | Run `boot_vfio_amd.py` only when the human asks for it, with `AMD_PCI_DEV` set to the device they name. It changes driver bindings of a real GPU with `sudo`, and the default address may be someone else's GPU. |
| BM-3 | Test in this order: `make test-gpuvm` and the CPU tests, then QEMU with VFIO (BM-2), then real hardware (BM-1). Report the last stage that ran. |
| BM-4 | Build `AMDFW.DAT` with `pack_amdfw.py` on the machine that boots. Never commit firmware, model files or built images. |
| BM-5 | Use RIP-relative addressing only. The image has no relocations, so an absolute address assembles with no error but points to the wrong place. |
| BM-6 | `dflash2_cpu_bm.c` runs with no OS. Do not call libc, and keep the freestanding flags of its Makefile rule. |
| BM-7 | A change to a gfx1201 kernel that a bare-metal image uses rebuilds the images: run `make verify-baremetal`. A kernel that a bare-metal engine needs must be in the matching list in `Makefile`. |
| BM-8 | A page-table change in `amd_gpuvm.asm` updates `tests/test_amd_gpuvm.py` in the same PR. A new register offset cites its Linux header in a comment. |

## Verify

No GPU needed:

```bash
make verify-baremetal              # make -C baremetal all qwen4-exl3-int8-b16-efi
make -C baremetal test-gpuvm       # part of make test-cpu
nasm -f elf64 -Wall -Werror -I baremetal baremetal/tests/test_prompt_lookup.asm -o test_pl.o && ld test_pl.o -o test_pl && ./test_pl
```

The last command comes from the header of `test_prompt_lookup.asm`; no Makefile runs it.

Only on the human's request, on the GPU they name (a gfx1201 card passed through to QEMU):

```bash
cd baremetal && AMD_PCI_DEV=<pci address> python3 tests/boot_vfio_amd.py   # build/BOOTX64.EFI: pat, selftest, shutdown
```

The qwen4 images also need `--qwen4-s1` and `--qwen4-s2` (the GGUF shards); DFlash2 needs `--dflash2-w` and
`--dflash2-cb`.
