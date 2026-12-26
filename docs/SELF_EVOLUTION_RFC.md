# RFC-001: `PLL` — Plasm's Phase-Locked Loop Continual Compiler (Self-Evolving CPU + GPU Assembly)

- **Status:** Draft / Proposed
- **Target Silicon:** AMD Zen 5 (`x86-64` AVX-512 / VNNI) + AMD RDNA4 (`gfx1201`, Navi 48 — Radeon AI PRO R9700 / RX 9070 XT)
- **Proposed runtimes** include zero-`libc` Linux (`/dev/kfd` and `mmap`) and bare-metal UEFI.

---

**Proposal and implementation status.** The diagrams, interfaces,
latency targets, evaluation stages and rollout below are design proposals.
The current [registry](HOTSWAP.md) has [Linux device observations](VERIFICATION_EVIDENCE.md)
for known raw fixtures and managed golden copies. The firmware tests
use a simulated GPU. A separate CPU-only guest checks boot paths.
The default controller refuses
`HM_PROMOTE` and `HM_RECOVER`. Only a separate conformance build accepts
synthetic permits or restoration claims.

The following work is [deferred to follow-up PRs](VERIFICATION.md#scope-and-follow-up-prs).

- **D1** covers production live promotion and recovery with a supervisor
  able to select non-golden images.
- **D2** covers end-to-end Qwen4 inference through the managed controller.
- **D3** covers Gates 2–4, a protected evaluator and signing authority.
- **D4** covers checkpoint capture and restoration, service resumption and
  physical gfx1201 and gfx1250 bare-metal GPU qualification.

## 1. Motivation

Plasm runs `Qwen4-35B-A3B` directly on AMD silicon—both over Linux `/dev/kfd` direct PM4 queues and bare-metal UEFI—using native `gfx1201` GPU kernels and L3-resident Zen 5 AVX-512 CPU drafters.

However, hand-tuning kernels across changing model architectures, quantization formats (e.g., `Q4_K`, `Q8_0`, `IQ4_XS`, `EXL3` trellis), batch sizes, and coupled CPU+GPU speculative decoding pipelines (`DFlash2`) is bottlenecked by human iteration speed.

This design would use profiles to propose, check and time new CPU and
GPU kernels. A candidate must remain isolated from live data throughout
evaluation. A golden selection alone cannot reverse writes to live state.
A timeout alone cannot establish that a device has stopped accessing memory.

### Design requirements

1. Generate native instructions for the selected CPU or GPU.
2. Keep staging separate from live service until a protected supervisor
   has authorized an exact installation at a safe boundary.
3. Preserve a reviewed golden baseline and sufficient state for recovery.
4. Qualify CPU and GPU containment, failure detection and reset before
   running untrusted trials. Guard pages and scratch pointers alone do
   not isolate arbitrary machine code.
5. Return diagnostics only through the evaluator's approved interface.

---

## 2. Architecture Overview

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

## 3. Double-Buffered Kernel Registry (`KSlot`)

> **Implementation status on `gfx1201`.** The [assembly implementation](HOTSWAP.md)
> defaults to 256 slots. Each immutable bundle combines code, `RSRC1`, `RSRC2`,
> `RSRC3`, LDS and launch shape. One epoch-table pointer publishes the
> selection. Managed initialization requires the assembly loader's
> receipt policy, the pinned rule set and GPU read-only code. The
> original 64-slot sketch below is design history.

The original proposal used a fixed-size registry (`KSlot[64]`, 64-byte
cacheline-aligned entries).

```c
struct KSlot {
    uint64_t active_ptr;     // Live code address (CPU RX page or GPU VRAM VA)
    uint64_t golden_ptr;     // Immutable baseline kernel (parity oracle + fallback)
    uint64_t staging_ptr;    // Scratch executable buffer for candidate code
    uint32_t active_rsrc1;   // GPU COMPUTE_PGM_RSRC1 (VGPRs, SGPRs, priority)
    uint32_t active_rsrc2;   // GPU COMPUTE_PGM_RSRC2 (LDS size, user SGPRs)
    uint64_t best_cycles;    // Best verified median cycles (CPU) or ticks (GPU)
    uint32_t target_kind;    // 0 = CPU_X86_64, 1 = GPU_GFX1201
    uint32_t generation;     // Monotonic commit counter
    uint32_t abi_sig_id;     // Buffer geometry, alignment, and dtype contract
    uint32_t flags;          // Pin/freeze bits, parity tolerance class
};
```

### Proposed CPU dispatch and current GPU registry

- The CPU design would use an indirect call table, write protection and
  instruction serialization. No CPU promotion path is implemented here.
- **GPU (`RDNA4 / gfx1201`)** uses fresh PM4 packets from the selected
  launch records. The Linux backend supports GTT and accessible VRAM.
  The firmware backend uses its reserved VRAM arena. Neither edits a
  queued packet. See the [batch and admission rules](VERIFICATION.md#supervisor-interface-and-trust-boundary)
  for the two managed test images and the limits of the raw interface.

---

## 4. In-Memory Native Assemblers

The proposal calls for two single-pass in-memory assemblers. Current
builds use host tools including NASM and LLVM.

### 4.1 `uasm_x86` (Zen 5 CPU Emitter)
- **Scope:** General-purpose 64-bit ALU/control flow, `AVX2` (`ymm`), `AVX-512F/BW/DQ/VL/VNNI` (`zmm`, `vpdpbusd`, `vfmadd231ps`, `vcvtph2ps`, `vpermb`, masked loads/stores), `prefetcht0`, and local label resolution.
- **Target workloads:** `DFlash2` L3-resident CPU drafter (`dflash2_cpu`), dynamic activation quantizers, MoE routing/dedup helpers, and prefill packing.
- **Diagnostics:** Returns exact `"Line N: <reason>"` strings (invalid register width, out-of-range displacement, unsupported opcode) directly into the agent tool response.

### 4.2 `uasm_gfx12` (RDNA4 `gfx1201` GPU Emitter)
- **Scope:** Would draw on Plasm's `toolchain/isa/rdna4_gfx12.inc` tables—covering `SOP1/2/C/K/P`, `SMEM`, `VOP1/2/3/3P/VOPD` (dual-issue), `VINTERP`, `DS` (LDS), `GLOBAL` / `FLAT` loads & stores, `v_dot4_i32_i8` (DP4A), `v_wmma_*`, and `s_wait_loadcnt` / `s_wait_dscnt` / `s_wait_alu` / `s_barrier_*`.
- **Metadata emission:** Automatically computes `COMPUTE_PGM_RSRC1` (`VGPR` granularity) and `COMPUTE_PGM_RSRC2` (`LDS` blocks, `USER_SGPR` count) from the registers and directives actually used in the candidate source.
- **Bootstrap verification:** During development (Phase A), compare each emitted instruction stream against `llvm-objdump -mcpu=gfx1201` (`0` invalid instructions, bit-exact encoding parity).

---

## 5. Four-Stage Verification & Containment Gate

The following table describes requirements for a future `emit_and_bench`.
The [current GPU static gate](HOTSWAP.md#static-gate-gate-1) covers a
subset of the first row. It cannot establish memory safety, termination or
all instruction dependencies. The [decision model](VERIFICATION.md#registry-and-managed-protocol)
consumes reports. It does not run experiments or authenticate a signer.
A passing duration comparison alone cannot authorize publication.

| Stage | CPU (`Zen 5`) | GPU (`RDNA4 / gfx1201`) | Failure Action |
|---|---|---|---|
| **1. Static Verifier** | Whitelist-only opcodes; forbid `syscall`, `int`, `hlt`, `cli/sti`, `cr*`/`msr`, and indirect branches targeting outside the staging page. Verify callee-saved register balance and `ret` termination. | Whitelist-only `gfx1201` opcodes; enforce `VGPR <= 256`, `SGPR <= 106`, `LDS <= 64 KiB`, valid `s_endpgm`, and conservative `s_wait_*` hazard checks before dependent reads. | Reject immediately; return verifier diagnostic to LLM. |
| **2. Fault-Contained Dry Run** | Execute on a **guard-paged scratch arena** (`PROT_NONE` pages flanking all input/output buffers). Catch `#PF`/`#UD`/`#GP`/`#DE` via IDT trap (UEFI) or `sigaction` + `sigsetjmp` + watchdog alarm (Linux). | Dispatch via PM4/KFD using **scratch-only VRAM buffers** (zero pointers to live weights or KV-cache) with a bounded fence timeout (e.g., `50 ms`). On timeout, stop admission and require independent confirmation of quiescence or reset. | Abort candidate; return faulting RIP/opcode or timeout state to LLM. |
| **3. Numerical Parity** | Execute candidate and `golden_ptr` on deterministic + randomized edge-case tensors (zeros, subnormals, large magnitudes, unaligned tail lengths). Require `max_abs_err <= eps` and `cosine >= 0.99999` (bit-exact for integer/quant ops). | Same comparison on GPU scratch output buffers; reject on any `NaN`, `Inf`, or ULP drift exceeding the slot's tolerance class. | Reject candidate; return worst index, expected vs. actual values, and cosine similarity. |
| **4. Cycle / Timestamp Bench** | Pin thread, warm caches, measure median `RDTSC`/`APERF` over `N` iterations. Require positive medians and `100 * candidate_cycles <= 98 * best_cycles`. | Measure GPU-side `s_memrealtime` / PM4 `WRITE_DATA` hardware timestamps over `N` dispatches. Require a reduction of at least 2% in positive median duration. | Refuse any failure. A passing report still needs independent authorization. |

---

## 6. Evolutionary Kernel Fusion (Multi-Slot Subgraph Rewrites)

Single-kernel tuning often hits a memory-bandwidth wall when adjacent ops bounce intermediate activations through VRAM/L2 and pay repeated PM4/AQL dispatch + barrier overhead. The proposal would extend `KSlot` evolution to **multi-slot kernel fusion**.

### 6.1 Linearized Execution Plan (`OpStep[]`)
The proposed forward pass would use a table of `OpStep` descriptors.

```c
struct OpStep {
    uint16_t slot_id;        // Index into KSlot[64]
    uint16_t span_len;       // 1 = unfused; >1 = replaces [i .. i+span_len-1]
    uint32_t in_buf_mask;    // Live-in buffer bitmask
    uint32_t out_buf_mask;   // Live-out buffer bitmask
    uint32_t scratch_mask;   // Intermediate buffers dead after this step
};
```

### 6.2 Fusion Window Verification & Promotion
A future profiler could flag adjacent windows `[i .. j]` with high intermediate traffic or dispatch overhead (e.g., `RMSNorm + Q8_1 quant + GEMV`, `SwiGLU + MoE Down`, `GQA gate + RoPE + KV write`, `PLE gate + conv + add`, or `EXL3` trellis dequant + FMA).

1. **Composite Golden Oracle:** To verify a fused candidate for `[i .. j]`, Gate 3 executes the original **unfused golden sequence** `golden(i) -> ... -> golden(j)` on the scratch arena and snapshots only the **live-out buffers** (`out_buf_mask`, ignoring dead intermediates in `scratch_mask`).
2. **End-to-End Window Timing:** Gate 4 benchmarks the single fused dispatch against the **total wall time of the unfused sequence including inter-kernel barriers and PM4 launch latency** (via a single start/end `s_memrealtime` or `RDTSC` bracket).
3. **Atomic Plan Swap:** On `commit_fusion(start_step, end_step)`, the controller would atomically replace `OpStep[i..j]` with one fused `OpStep` (rebaking the PM4 stream / CPU call loop) while preserving the original unfused steps in a rollback stack.
4. **Cross-Device Boundary Shifting:** On `DFlash2` (`--draft cpu`), the same window mechanism can test moving small boundary ops (e.g., router top-K, argmax, or small reductions) between Zen 5 and RDNA4 to minimize total step latency.

---

## 7. Continual Compilation Extensions (Inspired by Together Compiler / TKCC)

Together AI's **Together Compiler (`TKCC`)** demonstrated that continual, agent-driven online compilation can outperform hand-tuned baselines and megakernels by up to `1.7x–2.6x` when experimentation throughput and measurement fidelity are co-designed. This RFC proposes five mechanisms for bare-metal AMD silicon.

### 7.1 Proposed traffic replay
Standalone random-input microbenchmarks mislead optimizers on data-dependent primitives (MoE routing skew, PLE N-grams, attention sparsity, and speculative draft acceptance). The proposed evaluator would maintain a **Live Trace Ring** that snapshots real router indices, active expert histograms, prompt lengths, KV-cache fill levels, and `DFlash2` acceptance lengths from live traffic, replaying those exact distributions inside Gates 3 and 4.

### 7.2 Two-Tier Persistent Evaluation (Fast Screen → Full-Model Fidelity)
To balance experimentation throughput against full-system L2/L3 cache and VRAM contention fidelity, Gate 4 is split into two persistent tiers with zero process restarts:
- **Gate 4a (Fast 1–2 Layer Screen, `< 5 ms`):** Executes the candidate on captured single-layer activations to screen out non-improving mutations. The time budget is a design target.
- **Gate 4b (Full 40-Layer Replay):** Only winners from Gate 4a are benchmarked across the full model forward pass under real KV-cache pressure and captured traffic traces before promotion to `active_ptr`.

### 7.3 Continual Regime Specialization (`RegimeKey -> KSlot[] + OpStep[]`)
Because traffic shapes drift continuously (e.g., short interactive chat → long-context agentic prompts, bursty batches, shifting MoE skew), the design would index compiled kernel tables and fusion plans by a **Regime Key**.

```c
struct RegimeKey {
    uint8_t batch_bucket;     // 1, 2-4, 5-8, 9-16, ...
    uint8_t ctx_bucket;       // <4K, 4K-16K, 16K-64K, 64K+
    uint8_t draft_mode;       // NONE, MTP, DFLASH2_GPU, DFLASH2_CPU
    uint8_t moe_skew_bucket;  // Uniform vs. skewed active-expert distribution
};
```

Lookup would select a profile by key. Publication still requires
admission control, drain and invalidation. Lookup complexity alone
does not bound elapsed time.

### 7.4 Parallel Multi-Agent Synthesis + Shared Message Board
To prevent the R9700 + Zen 5 eval hardware from sitting idle while a single agent reasons, the proposal separates **Candidate Generation** from **Evaluation**.
- Multiple concurrent synthesis workers (local `Qwen4-35B-A3B` + optional Tier-2 external frontier API) coordinate through an append-only **Shared Message Board (`board.jsonl`)** recording hypotheses, failed verifier/fault diagnostics, dead-ends, and verified wins.
- All candidates feed into a **serialized Persistent Eval Queue** so only one candidate runs on the R9700/Zen 5 hardware at a time. The evaluator must still measure timing variation and interference.

### 7.5 Tiered Macro Cost Model
Alongside ISA-level kernel evolution, the proposal calls for a tiered cost model (**hardware roofline specs → microbenchmarks → measured forward passes**) to prune and continuously adapt macro execution parameters as traffic drifts:
- `--draft cpu` (Zen 5 L3 AVX-512) vs. `--draft gpu` (RDNA4)
- `DFlash2` speculation block size `B` and MTP depth
- Split-KV partition count and MoE tile variant (`b128` vs. `r4`)
- Zen 5 thread count / CCD pinning (and multi-GPU TP/EP layouts when scaling beyond 1x R9700)

### 7.6 Comparison: Plasm vs. Together Compiler (`TKCC`)

| Dimension | Together Compiler (`TKCC`) | Proposed Plasm online compiler |
|---|---|---|
| **Target Stack** | Python/CUDA datacenter engines (vLLM / SGLang / TRT-LLM) on NVIDIA H100/B200 | Zero-ROCm, zero-`libc` bare-metal UEFI & Linux `/dev/kfd` on AMD Zen 5 + RDNA4 (`gfx1201`) |
| **Hot-Reload Latency** | **~9.0 s** (down from 467 s cold restart; dominated by 7.3 s CUDA-graph re-capture) | Design target under 1 ms (in-memory `uasm_*` emit + atomic `KSlot` pointer / PM4 `COMPUTE_PGM` rebake) |
| **Codegen Target** | High-level Triton / CUDA C++ / engine forward-pass graphs | Direct native **`x86-64` AVX-512/VNNI** + **`gfx1201` RDNA4 ISA** (`VOPD`, `DP4A`, `WMMA`) |
| **Kernel Fusion** | Forward-pass graph & megakernel rewrites | Linearized `OpStep[]` fusion windows with composite golden oracle & PM4 rebaking |
| **Fidelity vs. Speed** | Two-tier persistent engines (fast few-layer + full-layer) on real traffic | Same two-tier persistent eval (`Gate 4a <5 ms` → `Gate 4b` full 40-layer) + Live Trace Ring |
| **Traffic Drift** | Continual recompilation + tiered cost model (TP/EP/DCP) | `RegimeKey` `O(1)` profile switching + tiered macro cost model (`--draft cpu|gpu`, `B`, tiles, CCD/TP-EP) |
| **Agent Orchestration** | Multi-agent cloud synthesis + shared message board | Hybrid **local self-hosted (`Qwen4-35B-A3B`)** + optional **periodic/plateau external frontier API** over `board.jsonl` |
| **Zero-OS Capability** | Requires Linux + CUDA runtime + host cluster | Targets Linux `/dev/kfd` and bare-metal UEFI |

---

## 8. Hybrid Local + Periodic External Frontier LLM Escalation

Both proposed synthesis tiers would submit untrusted code to the same
protected evaluator.

| Tier | Trigger | Strengths | Trust Model |
|---|---|---|---|
| **Tier 1: Local Model (`Qwen4-35B-A3B`)** | Continuous / background | Proposed local generation of small changes (tiling, unrolling, register pressure, prefetching, `VOPD` packing). | Untrusted — must pass Gates 1–4. |
| **Tier 2: External Frontier LLM API** *(optional)* | Periodic schedule (e.g., nightly/every `M` steps) or **local plateau** (`N` rounds with `< 1%` gain) | Deep architectural rewrites: multi-kernel fusion, novel `gfx1201` `WMMA`/`VOPD` schedules, `EXL3` trellis bit-unpacking, and cross-device CPU+GPU restructuring. | Untrusted. Require the same four gates before a live commit. |

### Proposed transport and training data

With explicit authorization, a controller could send reviewed kernel
source, the ABI contract, telemetry and filtered diagnostics over HTTPS
or through a UEFI relay. The proposal excludes user prompts and weights.
The evaluator could record verified improvements in
`kernels/evolved/corpus.jsonl` for future examples or offline training.

---

## 9. Autonomous Co-Evolution Loop & Tool Interface

These are proposed operations. A proposal generator cannot authorize its
own publication. The protected controller would have to enforce each
precondition and reject stale or unauthorized requests.

1. `inspect_kernel(slot_id)` / `inspect_window(start_step, end_step)`
   Returns the current assembly source(s), ABI contract, live-in/live-out buffers, `best_cycles`, achieved bandwidth (`GB/s`) or `TFLOP/s` vs. hardware roofline, and microarchitectural stats (`VGPR`/`SGPR`/`LDS` occupancy on RDNA4; L1/L2 miss / IPC counters on Zen 5).
2. `emit_and_bench(slot_id, target, asm_src)`
   Runs `uasm_x86` or `uasm_gfx12` into `staging_ptr` and executes Gates 1–4. Returns structured JSON with pass/fail status, exact diagnostics if failed, and speedup (`%` and `cycles`/`µs`) if passed.
3. `fuse_and_bench(start_step, end_step, target, asm_src)`
   Assembles a single fused candidate replacing `OpStep[start_step..end_step]`, verifies live-out parity against the composite golden sequence, and benchmarks against the full unfused window (including inter-dispatch barrier/launch overhead).
4. `commit_kernel(slot_id)` / `commit_fusion(start_step, end_step)`
   Atomically swaps `active_ptr` or `OpStep[]`, increments `generation`, persists the winning `.asm` source, and appends to `corpus.jsonl`.
5. `rollback_kernel(slot_id)`
   Requests golden selection or a previous plan after a regression. Service must remain stopped until independent recovery checks pass.

### End-to-End CPU + GPU Co-Optimization
Because Plasm's `DFlash2` engine overlaps **Zen 5 L3-resident drafting** (`--draft cpu`) with **RDNA4 target verification**, the proposed loop would track both quantities.
- **Per-kernel / fusion-window micro-speedup** (e.g., fusing and vectorizing `qwen4-exl3` trellis decode via `VOPD` dual-issue, register tiling, and LDS staging).
- **End-to-end `tok/s`** across the coupled CPU+GPU pipeline, automatically prioritizing whichever side (`Zen 5` draft or `RDNA4` verify) is currently on the critical path.

---

## 10. Proposed persistence

- **Linux:** Winning kernel sources would be written atomically to `kernels/evolved/<slot_name>.gen<N>.asm` with a JSON receipt (commit hash, hardware ID, median cycles, parity cosine, tier source `local|external`) and can be promoted into the static build.
- **Bare-Metal UEFI:** Winning `.asm` sources and reviewed binaries would be stored in a dedicated RAM-FS overlay and optionally flushed to an NVMe / FAT32 partition so evolved kernels survive power cycles.

---

## 11. Phased Rollout Plan

| Phase | Environment | Deliverables | First Target |
|---|---|---|---|
| **Phase A** | Linux `/dev/kfd` + `mmap` | `KSlot` + `OpStep[]` registry, Gates 2–4 harness (`sigsetjmp` + KFD fence timeout + composite fusion parity + GPU timestamps), optional Tier-2 external API relay, bootstrap emitter oracle (`llvm-mc` / `amdgpu.py`). | Optimize & fuse `qwen4-exl3` (`122.95 tok/s` scalar FP16 trellis → vectorized/fused RDNA4) and `dflash2_cpu`. |
| **Phase B** | Zero-external-tool Linux | Self-contained `uasm_x86` and `uasm_gfx12` in-memory assemblers + Gate 1 static checks with LLVM disassembly comparisons + `corpus.jsonl` self-distillation. | Autonomous multi-round local evolution with periodic Tier-2 frontier escalation. |
| **Phase C** | Bare-Metal UEFI (`BOOTX64_PLASM.EFI`) | Plug `KSlot`/`OpStep[]`, `uasm_*`, IDT fault trap, PM4 ring-reset timeout, and optional `vsock` relay directly into the clean-room AMD UEFI OS. | Zero-OS live self-evolving `Qwen4-35B-A3B` on R9700 + Zen 5. |
