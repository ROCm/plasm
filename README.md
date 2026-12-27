# Plasm (`pl.asm`) — Phase-Locked ASM

**Bare-Metal & `/dev/kfd` AI Inference Engine for AMD Silicon (RDNA4 `gfx1201` + Zen 5)**

Plasm uses native x86-64 and AMD GPU assembly. On RDNA4 (`gfx1201`),
Linux engines submit direct PM4 queues through `/dev/kfd`
(`KFD_QUEUE_TYPE_COMPUTE = 0`). The UEFI images include a separate
bare-metal driver for Navi 48. See the [target table](docs/VERIFICATION.md#targets-and-proof-boundaries)
for queue types and coverage on all nine architectures.

[Formal verification](docs/VERIFICATION.md) covers Lean contracts, selected
assembly checks, finite CPU replay and fail-closed runtime changes. In the
[gfx1201 registry](docs/HOTSWAP.md), raw Linux tests switched known kernels
on a running queue. Managed supervisors select only golden images. The
default controller denies `HM_PROMOTE` and `HM_RECOVER`. Only a separate
test build exercises those decisions with synthetic permits.

[Deferred to follow-up PRs](docs/VERIFICATION.md#scope-and-follow-up-prs)
are production live promotion and recovery with a non-golden supervisor
(D1), end-to-end Qwen4 inference through the managed controller (D2),
Gates 2–4 and protected evaluation and signing (D3), and checkpoint
capture, restoration, service resumption and physical gfx1201 and gfx1250
bare-metal GPU qualification (D4).

The chart and tables below record historical inference measurements.
They do not qualify a fresh build, measure managed replacement or establish
a switching deadline.

![Historical Plasm R9700 performance](docs/plasm_r9700_perf.svg)

---

## Historical benchmarks — AMD Radeon AI PRO R9700 (Navi 48 · `gfx1201` · 32 GiB GDDR6)

| Engine | Mode | Quantization | Speculation | Measured Decode |
| :--- | :--- | :--- | :--- | ---: |
| `BOOTX64_QWEN4_EXL3_INT8.EFI` | **Bare-Metal UEFI (Zero OS)** — 64C Zen 5 SMP L3 VNNI + Pre-Quant INT8 WMMA + Fused 16-Split HC + WMMA 2-bit Head (**`11.99–12.44 ms/step`** · `16.65 GiB` VRAM · **`469.71`** RPW / **`505.31`** thread-safe LRU!) | EXL3-INT8 4.01 bpw | DFlash2 (`B=8`) | **535.54 tok/s** |
| `qwen4_exl3_int8_kfd_cpu` / `qwen4_exl3_int8_kfd` | Linux `/dev/kfd` (Hardware INT8 WMMA + 2-bit Head, `12.87 ms` ver) | EXL3-INT8 4.01 bpw | DFlash2 (`--draft cpu` / `gpu`) | **462.42 / 430.10 tok/s** |
| `BOOTX64_QWEN4_DFLASH2.EFI` | **Bare-Metal UEFI (Zero OS)** — 64C Zen 5 SMP L3 VNNI + Async GDN + Verify IB (`14.61–14.95 ms/step` · `387.01` RPW) | GGUF UD-Q4_K_M | DFlash2 (`B=8`) | **445.90 tok/s** |
| `qwen4_dflash2_kfd_cpu` | Linux `/dev/kfd` + AVX-512 CPU Drafter (`15.10 ms/step`) | GGUF UD-Q4_K_M | DFlash2 (`B=8`) | **441.98 tok/s** |
| `qwen4_dflash2_kfd` | Linux `/dev/kfd` (Pure GPU, Zero-libc, `15.78 ms/step`) | GGUF UD-Q4_K_M | DFlash2 (`B=8`) | **418.84 tok/s** |
| `qwen4_exl3_kfd_cpu` / `qwen4_exl3_kfd` | Linux `/dev/kfd` (Split-K/U + 2-bit Head) | EXL3 4.36 bpw | DFlash2 (`--draft cpu` / `gpu`) | **335.95 / 324.87 tok/s** |
| `BOOTX64_QWEN4.EFI` | **Bare-Metal UEFI** (No OS) | GGUF UD-Q4_K_M | MTP=3 (`B=4`) | **214.19 tok/s** |
| `qwen4_kfd` | Linux `/dev/kfd` Direct PM4 (Zero-libc) | GGUF UD-Q4_K_M | MTP=3 (`B=4`) | **213.33 tok/s** |
| `llama.cpp` (`9f66f52`, RADV 26.2) | Linux Vulkan (`-dev Vulkan0 -fa on`, `tg128: 95.85`) | GGUF UD-Q4_K_M | MTP=3 (`draft-mtp`) | **121.5 tok/s** |
| `llama.cpp` (`9f66f52`, ROCm 10.0) | Linux ROCm/HIP (`ROCm0 -fa on`, `tg128: 70.52`) | GGUF UD-Q4_K_M | MTP=3 (`draft-mtp`) | **117.0 tok/s** |

### Quantization Comparison (Target Trunk & DFlash2 Drafter)

| Component | Format | Size | Quality vs BF16 | Latency / Peak tok/s | Notes |
| :--- | :--- | ---: | :--- | ---: | :--- |
| **Target Trunk** | **GGUF `UD-Q4_K_M` → `Q4_0`** | `21.7 GiB` | Full greedy parity | `13.1 ms` B=8 ver · **445.90 tok/s** | Load-time `Q8_0→Q4_0` dense/LM repack; `Q8_0` HC & `Q5_K` MTP preserved |
| **Target Trunk** | **EXL3 `4.36bpw-v3` (QTIP)** | `18.5 GiB` | `0.0206 KL` / `95.91%` top-1 | `17.6 ms` B=8 ver · **335.95 tok/s** | `K=4/5` MoE, `K=8` dense/LM, `Q8_0` HC, `-3.2 GiB` VRAM |
| **Target Trunk** | **EXL3-INT8 `4.01bpw` (`mul24`)** | `16.65 GiB` | `0.0255 KL` / `95.85%` top-1 | `11.4 ms` B=8 ver · **535.54 tok/s** | Hardware INT8 WMMA (`v_wmma_i32_16x16x16_iu8`), pre-quant `FWHT128`, `K=4` MoE/dense, `K=6` QSA/LM, `-5.05 GiB` VRAM |
| **LM Head** | **Lloyd-Max 2-bit `head_screen`** | `135.1 MB` | `100.0%` exact top-256 | `0.47 ms` verify (`1.42×`) | Screens 248K vocab in 2-bit, scores top-256 in exact `Q4_0` / `EXL3 K=8` |
| **DFlash2 Drafter** | **`Q8_0` (`g32`)** | `272 MiB` | `0.99998` wt / `0.9983` e2e cos | `0.56 ms` CPU / `1.80 ms` BM-GPU | Fits 100% in 9995WX 384 MiB L3; 2-bit draft head + BAR2 auto-kick (`15.1–15.4 ms/step`) |
| **DFlash2 Drafter** | **`FP4 (g16, FP16)` → FP8 WMMA** | `160 MiB` | `0.99561` wt cos | `1.33 ms` (`L=64`) / `1.55 ms` (`L=2048`) | `3.54×` faster than SIMT at `L=2048`; `-112 MiB` VRAM, ~10% lower `AL` |
| **DFlash2 Drafter** | **`Q4_0` (`g32`) / `MXFP4` (`g32`)** | `145 MiB` | `0.9952` / `0.9932` wt cos | `0.855` e2e cos (`Q4_0`) | Evaluated & rejected — too lossy on `fc`/`conv` vs `FP4(g16)` & `Q8_0` |

---

## Architecture

![Plasm Architecture](docs/plasm_architecture.svg)

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the full technical breakdown of the RDNA4 toolchain, clean-room UEFI scaffold, PSP/SMU/MEC bare-metal driver, and `/dev/kfd` PM4 engines, and [docs/OPTIMIZATION_PLAYBOOK.md](docs/OPTIMIZATION_PLAYBOOK.md) for the cross-architecture optimization catalog and negative-results reference (`gfx1201`, `gfx1151`, `gfx950`, `gfx1250`, and `host`).

---

## Repository Layout

```text
plasm/
├── Makefile                    # make verify | test-cpu | gfx1151 | gfx1100 | gfx1103 | clean (no GPU needed)
├── formal/                     # Lean 4 contracts for nine GPU targets (coverage in docs/VERIFICATION.md)
├── toolchain/
│   ├── isa/                    # Pure NASM ISA macros (rdna4_gfx12.inc, gfx1250_strict.inc, cdna4_gfx950.inc)
│   └── verify/                 # Disassembler/static verifiers (amdgpu.py, cdna4_verify.py), kernel bundle tool (kbundle.py)
├── arch/                       # GPU runtimes, engines and tests by target
│   ├── gfx90a/                 # CDNA2, Wave64 AQL
│   ├── gfx942/                 # CDNA3, Wave64 AQL
│   ├── gfx950/                 # CDNA4 (MI355X)
│   │   ├── runtime/            # AQL /dev/kfd driver (kfd.asm)
│   │   ├── engines/            # qwen4, dense, glm53_744b, glm53_flash, kimi_k3, minimax_m31
│   │   ├── tests/              # smoke/, ktest/ (GPU kernel test runner), qwen4/ (kernel tests)
│   │   └── bench/              # synthetic benchmarks
│   ├── gfx1030/                # RDNA2, direct PM4
│   ├── gfx1100/                # RDNA3 dGPU (RX 7900 XTX class), direct PM4 and Qwen4 translation from gfx1201
│   ├── gfx1103/                # RDNA3 APU (Radeon 760M / 780M), gfx1100 port with GTT-only memory
│   ├── gfx1201/                # RDNA4 (Radeon AI PRO R9700)
│   │   ├── runtime/            # Raw zero-libc Linux /dev/kfd ioctl & Direct PM4 ring driver (kfd.asm, multi-GPU kfd_mgpu.asm)
│   │   ├── engines/
│   │   │   ├── qwen4/          # Qwen4-35B-A3B and Wave32 kernels
│   │   │   ├── qwen4-dflash2/  # DFlash2 GPU & AVX-512 CPU speculative drafter engines
│   │   │   ├── qwen4-exl3/     # EXL3 QTIP 4-bit trellis engine (8 native RDNA4 kernels)
│   │   │   ├── llama3/         # Llama-3 Q8_0 GGUF engine with tensor parallelism over PCIe
│   │   │   └── dense/          # Dense Qwen3-0.6B /dev/kfd engine
│   │   ├── tests/              # smoke/ (/dev/kfd single- and multi-GPU smoke tests), hotswap/ (raw and golden fixtures), tok/ (tokenizer parity)
│   │   └── bench/dflash-fp4/   # FP4 cosine evaluation tools
│   ├── gfx1250/                # Direct PM4 (zero LDS only), AQL, Ergo, DSV4.1 Flash and other engines
│   └── gfx1151/                # Strix Halo (RDNA 3.5)
│       ├── runtime/            # Raw /dev/kfd + PM4 compute queue driver (kfd.asm)
│       ├── engines/qwen4ctx/   # QSA long-context, chunked-prefill & WMMA GEMM kernels
│       ├── translate/          # gfx1201 -> gfx1151 source-to-source ISA kernel translator
│       ├── tests/              # qwen4ctx/, p1/, p3/, ctx/ CPU and GPU verification
│       └── tools/              # mkblob.py, build_qwen4.sh, serve/ (OpenAI-compatible HTTP server)
├── serving/                    # Arch- & model-agnostic zero-libc serving core (http_epoll, paged_kv, radix_tree, scheduler, OpenAI HTTP/SSE)
├── hotswap/                    # NASM registry, managed controller and fixture supervisors
├── baremetal/
│   ├── efi/                    # Clean-room AMD-only PIC PE32+ UEFI scaffold (entry, pci_acpi, runtime, console, state)
│   ├── drivers/amd_gfx12/      # Cold-boot Navi 48 driver (M0 probe, M1 PSP/SMU, M2 MEC/GPUVM, M3 Qwen3, Qwen4)
│   └── tests/                  # Offline GPUVM unit test & QEMU/VFIO boot harness
├── tests/                      # rocjitsu CPU-emulator kernel tests (gfx950, gfx1250) and model harnesses
├── tools/prof/                 # PLASM_KPROF kernel profiler (plasm_prof.asm) and its report scripts
├── ci/migrate_layout.py        # Moves a branch from the old kernels/<arch>/ layout to arch/<arch>/
└── docs/                       # Architecture, performance charts & Self-Evolution RFC
```

---

## Build & Verify

### Selected builds and CPU tests (no GPU needed)

The nine-architecture build uses NASM 3.01, GNU binutils, GCC 14 or
newer, Python 3 with NumPy and Jinja2, the HSA runtime development files
and ROCm LLVM. The EFI drafter uses `-march=znver5`. The default AMD LLVM
22 decoder cannot decode all gfx1250 instructions. This tested combination
keeps ROCm LLVM at `/opt/rocm/llvm/bin` and uses LLVM 24 for disassembly.
The Linux DFlash2 CPU drafter needs AVX-512 with VNNI and BF16. On hosts
without these features, set `PLASM_CPU_MARCH=znver4` for `make verify` and
`make verify-matrix`. These targets build the drafter without running it.
Run the resulting programs only on compatible CPUs.

```bash
make -j6 verify CC=gcc-14 PLASM_CPU_MARCH=znver4 OBJDUMP=/usr/lib/llvm-24/bin/llvm-objdump
make test-cpu
```

Run the strict gfx1250 build in a separate clean checkout so existing
objects cannot mask a toolchain or target change.

```bash
make -j6 verify-gfx1250-strict CC=gcc-14 LLVM=/usr/lib/llvm-24/bin OBJDUMP=/usr/lib/llvm-24/bin/llvm-objdump
```

See [toolchain details](docs/VERIFICATION.md) for CI versions, optional
Python comparisons and the configurations outside these checks.

### Formal verification

Run `make check-formal` for Lean 4 proofs, CPU comparisons with assembled code
and tests of the proof checks themselves. For a proof-only iteration use
`make prove`. See [Verification](docs/VERIFICATION.md) for setup, coverage by
target, device checks and the assumptions behind the proofs.

### Bare-Metal UEFI (`BOOTX64_QWEN4_DFLASH2.EFI` & `BOOTX64_QWEN4.EFI`)
```bash
cd baremetal
make -j qwen4-dflash2-efi  # Checks 70 kernel inputs and builds BOOTX64_QWEN4_DFLASH2.EFI
make -j qwen4-efi          # Checks 55 kernel inputs and builds BOOTX64_QWEN4.EFI
make test-gpuvm            # Offline 4-level GFX12 GPUVM unit test
```

### Linux `/dev/kfd` Engines
```bash
# Base Qwen4-35B-A3B (static zero-libc ELF)
make -C arch/gfx1201/engines/qwen4 -j verify

# DFlash2 Speculative Decode (GPU + AVX-512 CPU drafter)
make -C arch/gfx1201/engines/qwen4-dflash2 -f Makefile_e2e -j all cpu verify

# EXL3 QTIP 4-bit Trellis Engine
make -C arch/gfx1201/engines/qwen4-exl3 -f Makefile_exl3 -j all cpu verify

# Llama-3 Q8_0 GGUF engine, tensor parallel over 1, 2, 4 or 8 GPUs on PCIe
make -C arch/gfx1201/engines/llama3 -j all verify
```

### AMD Strix Halo (`gfx1151`, RDNA 3.5)
The Qwen4-35B-A3B engine also runs on the Radeon 8060S iGPU, with context up to 1,048,576 tokens, chunked
prefill and an OpenAI-style serve mode. It is a separate, opt-in build; see [arch/gfx1151/README.md](arch/gfx1151/README.md).

### AMD Phoenix (`gfx1103`, RDNA 3 APU — Radeon 760M / 780M)
The Qwen4 engine runs on the RDNA3 iGPU (GC 11.0.3) in Ryzen 7040/8040 systems.
The port shares the gfx11.0 ISA and WMMA instructions with `gfx1100` and sizes
the GTT-only runtime for the 12-CU Radeon 780M. Run `make gfx1103` to build it.
`make verify-gfx1103` checks that native kernels decode identically on
`gfx1100`, `gfx1101`, `gfx1102` and `gfx1103`. Both builds use ROCm LLVM.
The [Docker build image](arch/gfx1103/tools/docker/) lets you build and test
without installing ROCm on the host. See [arch/gfx1103/README.md](arch/gfx1103/README.md).

---

## Proposed `PLL` continual compiler

The [PLL proposal](docs/SELF_EVOLUTION_RFC.md) would use traffic profiles
to select kernels for optimization. The diagram shows the proposed
synthesis, verification and benchmarking loop. Sub-millisecond replacement
is a design target.

The assembly registry publishes immutable GPU kernel bundles. Its format
covers nine targets. The replacement backends are specific to `gfx1201`.
[Linux device trials](docs/VERIFICATION_EVIDENCE.md) cover raw fixture
replacement and managed execution of the resident golden copy. The managed
images deny candidate promotion. The firmware tests use a device model
and separate CPU-only UEFI guests. The ordinary inference engines do
not run this promotion loop.

```mermaid
flowchart TD
    subgraph Loop["Parallel Multi-Agent Synthesis + Shared Message Board"]
        PROF["1. Live Trace Ring & Regime Detector\n(Capture real MoE skew, ctx len, KV fill;\nrank hot KSlots & fusion windows)"]
        BOARD["Shared Message Board (board.jsonl)\n(Tried hypotheses, dead-ends, wins)"]
        LLM["2a. Local Workers (Qwen4-35B-A3B)\n(High-frequency micro-mutations:\ntiling, VOPD, unroll, prefetch)"]
        EXT["2b. Periodic / Plateau External API\n(Optional frontier LLM over HTTPS/vsock\nfor structural fusion & deep ISA rewrites)"]
        COST["Tiered Macro Cost Model\n(--draft cpu|gpu, DFlash2 B, Split-KV,\nMoE tile, Zen 5 CCD / TP-EP)"]
        PROF --> BOARD
        BOARD <--> LLM
        BOARD <--> EXT
        PROF --> COST
    end

    subgraph Emitters["In-Memory Native Emitters (Zero External Toolchain)"]
        U_CPU["uasm_x86\nZen 5 scalar + AVX2 + AVX-512/VNNI\n-> Staging W^X Page"]
        U_GPU["uasm_gfx12\nRDNA4 SALU/VOP/VOPD/DP4A/WMMA\n-> Staging VRAM VA + RSRC1/2"]
    end

    LLM -->|"x86-64 asm"| U_CPU
    LLM -->|"gfx1201 asm"| U_GPU

    subgraph Gate["Proposed evaluation and authorization"]
        G1["Gate 1: Static Verifier\n(Legal ops, VGPR/SGPR/LDS bounds,\ns_wait_* hazards, no privileged ops)"]
        G2["Gate 2: Fault-Contained Dry Run\n(CPU: guard pages + IDT/sigsetjmp\nGPU: scratch VRAM + fence timeout)"]
        G3["Gate 3: Real-Trace Numerical Parity\n(Replay captured MoE/KV traces vs\ngolden_ptr / composite window)"]
        G4["Gate 4: Two-Tier Persistent Bench\n(4a: Fast 1-2 layer screen <5ms\n4b: Full 40-layer replay, >=2% gain)"]
        G1 --> G2 --> G3 --> G4
    end

    U_CPU --> G1
    U_GPU --> G1

    G1 -. "Line/encoding error" .-> BOARD
    G2 -. "Fault RIP / GPU timeout" .-> BOARD
    G3 -. "ULP / NaN mismatch" .-> BOARD
    G4 -. "No speedup" .-> BOARD

    subgraph Registry["Regime-Specialized Kernel Registry (RegimeKey -> KSlot[] + OpStep[])"]
        SLOT["Proposed swap target under 1 ms\nCPU indirect call table\nGPU epoch table and fresh PM4"]
        PERSIST["Persist Winning .asm + Evolution Corpus\n(Disk on Linux / NVMe-FAT32 on UEFI)"]
    end

    COST --> BOARD
    G4 -->|"Reports"| AUTH["Protected supervisor at a safe boundary"]
    AUTH -->|"Authorized"| SLOT
    SLOT --> PERSIST
    SLOT -->|"Updated tok/s & trace telemetry"| PROF
```

---

## License

[MIT](LICENSE)
