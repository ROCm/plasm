# Plasm (`pl.asm`) Architecture

**Plasm (`pl.asm`) — Phase-Locked ASM** is a standalone LLM inference engine written in native x86-64 and AMD RDNA4 (`gfx1201`) Wave32 assembly. Both execution modes use direct PM4 queues. Rates in this guide and the diagram are historical inference measurements. Rebuilt executables and EFI images require separate qualification.

1. **Bare-Metal UEFI (`baremetal/`)**: The `BOOTX64_QWEN4.EFI` path includes cold initialization of Navi 48 without an operating system. An earlier Qwen4-35B-A3B run reported **214.19 tok/s**.
2. **Linux `/dev/kfd` (`arch/gfx1201/`)**: Static zero-`libc` x86-64 ELF binaries speaking raw `ioctl(/dev/kfd)` + direct PM4 queues directly to the GPU, reaching **367.81 tok/s** with DFlash2 speculative decoding.

![Plasm Architecture](plasm_architecture.svg)

---

## 1. RDNA4 Toolchain (`toolchain/`)

- `toolchain/isa/rdna4_gfx12.inc`: Pure NASM instruction-encoding macro library for AMD RDNA4 (`gfx1201`) Wave32 ISA — covering SOP1/SOP2/SOPC/SOPK/SOPP/SMEM, VOP1/VOP2/VOP3/VOPC/VOPD, WMMA, DS (LDS), and FLAT/GLOBAL memory instructions with `s_wait_loadcnt` / `s_wait_dscnt` / `s_wait_kmcnt`.
- `toolchain/verify/amdgpu.py`: Checks selected binary instruction streams against LLVM disassembly and target-specific encoding rules. See [verification limits](VERIFICATION.md#build-and-tool-checks).

## 2. Bare-Metal UEFI Engine (`baremetal/`)

### Clean-Room AMD-Only UEFI Scaffold (`baremetal/efi/`)
- `pe32plus.inc`: Minimal PE32+ `EFI_APPLICATION` header with separate RX `.text` and RW `.bss` sections, RIP-relative addressing and no base relocations. The [host checks](VERIFICATION.md#shared-obligations) cover selected load addresses and mappings.
- `entry.asm`: Opens the boot volume via `LoadedImage` → `SimpleFileSystem`, discovers ACPI + AMD PCIe BARs, streams `AMDFW.DAT` and GGUF shards pre-`ExitBootServices`, takes over the CPU, invokes the AMD M0→M1→M2→Inference pipeline, and requests power-off via ACPI S5.
- `pci_acpi.inc`: OVMF-safe sequential `EFI_PCI_IO_PROTOCOL.GetBarAttributes` BAR0/BAR2/BAR5 discovery and ACPI RSDP/XSDT/FADT/MCFG parsing (`PM_TMR_BLK`, `PM1a_CNT_BLK`, PCIe ECAM).
- `runtime.inc` installs the private GDT and IDT, enables SSE and AVX,
  programs `IA32_PAT` and builds a four-level CPU identity map after
  `ExitBootServices`. The default uses 2 MiB leaves and write-back caching
  for the first 64 GiB. The mapper requests write combining for BAR0 and
  uncached mappings for BAR2, BAR5 and ECAM. The two `HOTSWAP_TEST`
  images split leaves intersecting `.text` into 4 KiB pages to separate
  executable read-only text from writable, non-executable data.
- `console.inc`: COM1 115200 8N1 serial console (`puts`, `say`, `hex`, `putdec64`, `nl`).
- `state.inc`: Clean AMD-only read-only constants and zero-initialized `nobits` BSS.

### AMD RDNA4 Cold-Boot Driver (`baremetal/drivers/amd_gfx12/`)
- `amd_probe.inc` (**M0**): Enables PCIe Bus Master + Memory Space via ECAM, reads `RCC_CONFIG_MEMSIZE`, parses the AMD Binary IP Discovery table at `VRAM_END - 64 KiB`, and populates dynamic MMIO/SMN segment bases.
- `amd_m1.inc` (**M1**): NBIO aperture + HDP flush, PSP 14.0.3 GPCOM ring + `LITE_MES_RECIPE` firmware autoload (`AMDFW.DAT`), SMU 14.0.3 mailbox (`EnableAllSmuFeatures`, `DisallowGfxOff`), and `RLC_RLCS_BOOTLOAD_STATUS` completion.
- `amd_m2.inc` + `amd_gpuvm.asm` (**M2**): GFX12 GPUVM page tables with 2 MiB and 4 KiB leaves, a 256 KiB PM4 compute ring on direct MEC HQD and a Wave32 smoke test. The four Qwen4 variants split the mixed code and data region into 4 KiB leaves.
- `amd_qwen4.inc`: Standard Qwen4-35B-A3B firmware uses 55 kernel build inputs. Its [direct queue schedules](VERIFICATION.md#firmware-state-and-the-prefill-producer) require 1,157 dispatches for prefill, 38 for KV-only updates, 45 for a draft and 1,162 for four-token verification. CPU replay substitutes device completion and outputs.

## 3. Linux `/dev/kfd` Engines (`arch/gfx1201/`)

- `kfd.asm` / `kfd_consts.inc`: Raw Linux syscall + `/dev/kfd` `ioctl` driver with direct PM4 queue ring submission and hardware doorbell ringing.
- `qwen4/`: Qwen4-35B-A3B (40 layers: 30 Gated DeltaNet + 10 Full GQA, 256 MoE experts Top-8, GGUF Q4_K/Q5_K/Q6_K/IQ4_XS) with MTP=3 speculative decoding.
- `qwen4-dflash2/`: 5-layer DFlash2 parallel block drafter (`B=16` target verification) in both pure-GPU (`qwen4_dflash2_kfd`, **347.82 tok/s**) and AVX-512 CPU drafter (`qwen4_dflash2_kfd_cpu`, **367.81 tok/s**) variants.
- `qwen4-exl3/`: EXL3 QTIP 4-bit trellis quantization engine with 8 native RDNA4 kernels (MCG + 16×16 Hadamard dequantization, **122.95 tok/s** first-pass scalar FP16 trellis).

## 4. Proposed continual compiler

[RFC-001](SELF_EVOLUTION_RFC.md) proposes a kernel synthesizer and a
four-stage evaluation process. The [assembly registry](HOTSWAP.md)
uses a single epoch pointer to select immutable GPU launch records.
The [device results](VERIFICATION_EVIDENCE.md) cover Linux test kernels.
Only the raw fixture switches generations. Managed supervisors use
golden images and reject promotion and recovery. The direct inference
queue is separate.

[Follow-up PRs](VERIFICATION.md#scope-and-follow-up-prs) will address
the deferred production promotion and recovery path beyond golden images
(D1), end-to-end managed Qwen4 inference (D2), Gates 2–4 and protected
evaluation and signing (D3), and checkpoint capture, restoration,
service resumption and physical gfx1201 and gfx1250 bare-metal GPU
qualification (D4).
