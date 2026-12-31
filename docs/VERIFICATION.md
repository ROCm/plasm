# Formal verification

**Run `make check-formal` for the proof and replay suite.** It checks the Lean 4
contracts and compares their executable predictions with CPU observations.
A change to a kernel, queue or allocator can use
the shared [Plasm library](../formal/Plasm/) on its own. The [HotSwap library](../formal/hotswap/HotSwap/)
adds image admission and publication. Both use the same toolchain, trace reader and
launch arithmetic. All of this runs on the development host. Assembly builds, drivers,
engines and firmware have no Lean dependency.

Lean checks the [public statements](../formal/Audit.lean) under their hypotheses.
The [comparisons](../tests/verification/) exercise specific paths with assembled
code or fixed specification cases. The same passing test can establish a packet's
contents while leaving its effect on hardware open.

## Scope and follow-up PRs

The scope of PR #166 is the Lean models, assembly checks, finite replay
and fail-closed changes to the implementation. The target table covers
eight architectures. Only gfx1201 has replacement backends. The raw
fixture switches test kernels. The managed supervisors accept only
golden selections. A separate hosted build accepts synthetic permits
to test the decision rules. A test result or static receipt gives no
authority to deploy a candidate.

The following work is **deferred to follow-up PRs**.

| Item | What is enforced or tested here | Deferred implementation or qualification |
| --- | --- | --- |
| D1 | The default controller denies `HM_PROMOTE` and `HM_RECOVER`. An emergency stops admission even when the drain succeeds. | Production live promotion and recovery outside `HS_TEST_PERMITS`, with a supervisor able to authorize non-golden images. |
| D2 | The standard Qwen4 firmware checks its direct PM4 schedule. A separate supervisor checks batches against a supplied plan. | End-to-end Qwen4 inference through the managed hot-swap controller, including every writer and buffer lifetime. |
| D3 | Gate 1 checks selected static properties. Lean models decisions on supplied reports and authority fields. | Gates 2–4 for contained trials, numerical parity and timing, plus a protected evaluator and signing authority. |
| D4 | Replay checks selected checkpoint indices and modeled completion. EFI builds, simulated devices and earlier CPU-only guests have distinct coverage. | Checkpoint capture and restoration, service resumption and physical gfx1201 and gfx1250 bare-metal GPU qualification. |

**Proof boundaries.** For each broader guarantee we need a reviewed
statement and proof, a link to the implementing code for each applicable
target and queue, and evidence for each assumption at its point of use. Examples
include control of every writer, actual read progress, memory visibility, real
page permissions and device execution. Check the failure and recovery paths too.
A finite trace can find a disagreement. Agreement on a trace does not prove
assembly refinement for every input. A device-dependent guarantee also needs
qualification on the actual configuration. Publication additionally requires
independent, protected authorization. See [device qualification](QUALIFICATION.md)
for the trial conditions, stop criteria and recovery evidence.

## Run the checks

Use x86-64 Linux. Install Elan and the exact release named in
[lean-toolchain](../formal/lean-toolchain). The Lake project uses the bundled standard
library and has no third-party packages. The proof checks use Python 3.10 or newer
(standard library), GNU make, Git and diffutils. Replay also uses binutils,
GCC for the C caller fixtures, NASM 3.01 and LLVM 22 with the AMDGPU target. The tests link and execute
x86-64 code in a temporary directory.
Use a writable, executable `TMPDIR`. No GPU, weights or boot image are needed.

```sh
(cd formal && elan toolchain install "$(cat lean-toolchain)")
make check-formal
```

`LLVM` names the directory containing `llvm-mc`, `llvm-objdump` and `llvm-objcopy`. It defaults to
`/opt/rocm/llvm/bin`. For the Ubuntu 26.04 packages use
`make check-formal LLVM=/usr/lib/llvm-22/bin`. The [formal workflow](../.github/workflows/formal.yml)
runs this CPU suite on pull requests. The proofs and assembly jobs pin
the Ubuntu 26.04 amd64 base image by digest. Their package installs
still depend on the distribution repositories. The assembly job runs the
eight architecture targets from `make verify`, the serving and EFI targets
and `verify-gfx1250-strict` in a fresh tree. The two gfx11 P1 reference
binaries need `libhsa-runtime-dev`. The assembly job uses distribution
LLVM 22 and the SHA-256 checked LLVM 23.1.8 release decoder for gfx1250. Ubuntu
LLVM 22.1.2 does not decode the WMMA scale prefix in the gfx1250 smoke
test. LLVM 23.1.8 rejects some gfx1201 QSA and prefill assembly operands.
A third job runs `make test-cpu`, including the Linux and firmware device
models. It also runs the DSV4.1 host suite on the CPU, using the
hash-checked tokenizer and LLVM 23.1.8 assembler for H32 and the MQA
scorer. It uses the matching tools in the digest-pinned ROCm 7.2 image
for Ubuntu 24.04 and builds NASM 3.01 from pinned source. The NASM check
covers the generated archive bytes. A repack of the same commit will stop
the job until the replacement archive is verified and the digest reviewed.
The Linux concurrency scenario waits for a complete dispatch of each
generation once, then continues racing swaps against dispatches. The AMD decoder
accepts zero in a gfx1250 tensor operand where
Ubuntu LLVM 22 and upstream LLVM 23 require S_NULL. Mixing assemblers and
decoders can cause a different rejection from the one a test expects.
The distribution bundle tests and full CPU tests run separately. Some
Python client and tokenizer comparisons depend on optional libraries.
The proxy tests request port zero and read the listener's assigned port
from the child process. They check the model ID before sending requests.
The native and proxy fixtures send a tool result with the default Qwen4
reasoning settings. They check the separation of reasoning and answer
text in ordinary and streamed responses. Separate cases disable thinking.
The single-word tokenizer test uses the lowest process CPU time of three
runs at each size and checks the marker count each time. Time off the
CPU is excluded. The limits still depend on host speed.
The template provenance regression measures process CPU time for rendering
with machine-dependent limits. It also counts Python line executions in
the span traversal on trees of 2,000, 4,000 and 8,000 properties. It
checks the flattened spans and bounds the growth at each doubling.
The counts exclude called functions and native work.

The separate [build workflow](../.github/workflows/build.yml) runs the
ten ordinary `verify-*` targets with the [shared toolchain
action](../.github/actions/setup-toolchain/action.yml). It selects
GCC 14, NASM 3.02 and TheRock ROCm 10.2.0. Both this workflow and the
formal assembly job set `PLASM_CPU_MARCH=znver4` to compile the Linux
DFlash2 CPU drafter on runners with different instruction sets.
For local `make verify` and `make verify-matrix` builds, the default
`-march=native` needs AVX-512 with VNNI and BF16. Set
`PLASM_CPU_MARCH=znver4` for a build on a host without those features.
The builds only compile and link the drafter. Running it requires a
compatible CPU.

### Extended build matrix

Use `make verify-matrix` in a Git checkout to test the standard assembly
build, strict gfx1250, real gfx1100 and gfx1151 translations, and the
DSV4.1 host suite. The [driver](../toolchain/verify/matrix.py) uses a
fresh directory for each group, copies the tracked working files and
checks their content before and after the builds. Include new sources
in the index. Untracked files and old build outputs are excluded. The
log lists the commands, tool paths, selected tool digests and digests
of final images and executable files. Save the complete log with the
revision and tool versions. An inventory cannot show what ran on a GPU
or recover intermediate outputs overwritten at the same path.

The translation group checks 99 Qwen4 entries on each of gfx1100 and
gfx1151, plus 20 Muse Glimmer translations and 12 native Muse kernels
on gfx1151. It checks the two gfx1151 prefill overlays for source identity
and the prefill object for nonzero size. It requires
the offline census helper and NASM to agree on the gfx1201 bytes for
all 218 translations. It compares the translated Muse inputs with
the copies in the engine build, links both the CLI and server and
checks calls in both entry objects. The native kernels use a separate
assembler and decode check. These are build checks. They do not
establish numerical equivalence between architectures.

The gfx1100 port lacks the optional Qwen4 INT8 WMMA and KV8 kernels.
Its build omits those blobs. The matrix checks that requests for those
modes through arguments or environment variables report `0xE036`
and exit with status 1 before device setup. An empty prompt file name gives `0xE035` in the
ordinary mode and keeps the check on the CPU.

Point `LLVM` to the ROCm 7.2 LLVM bin directory and `LLVM_NEXT` to
an LLVM 24 bin directory for the full matrix. Use GCC 14 or newer
and the other assembly dependencies above. The gfx1151 translation
uses the newer tools. The native kernels use the ROCm tools. Install
`tokenizers` 0.23.3 and set `DSV41_MODEL` to a directory containing
the tokenizer.json from DeepSeek-V4.1-Flash at revision
`314113f8a7dadb388215396ba5fbee2c610a04d6`. No model weights are
needed. The build does not fetch assets. Set `JOBS` for parallel
assembly, with a default of two.

`make verify-dsv41-host` runs just that group. It checks the generated
Engram table digest, builds the blobs, decodes the assembled segment
copy, MQA scorer and indexer top-k, and runs `make test` in the host
directory. The CPU tests use a fake device and host references.
The matrix also links the real
device server. It checks missing model inputs with parallel enqueue off
and on. Each invocation
ends in argument validation. These checks do not qualify the binaries
on gfx1250. H32 and the MQA scorer need an assembler supporting
`instprefsize`. The scorer also needs a decoder for scaled WMMA.
The top-k kernel uses the ROCm compiler and assembler together. Its
barrier test checks nine workgroup barriers and nine missing-wait
mutations. Regenerating the offload assembly from its reference is a
separate maintainer step.

`make verify` also includes Ergo serving kernel checks, ALU hazards,
the required kernel list, the static executable and the call stack
reachable in its entry object. These checks also run for strict gfx1250.
The ordinary assembly targets require neither Lean nor tokenizer files.

[System V stack tests](../tests/verification/test_abi.py) track the exact
stack offset through direct branches in all eight single-device KFD
modules, their three Wave64 N_SEQ variants, both multi-device modules,
the Linux hot-swap adapter, a gfx1151
profiler build, the standalone profiler, the shared hot-swap core, the
managed controller, the combined supervisor object and six serving modules.
The supervisor check skips the bounded inline constants and target table,
then resumes checking code at the first controller routine. The tests
check 16-byte call alignment and the original offset at reachable returns
and external tail transfers. The variable-depth decimal loops get a
zero-net-change summary only for the paired instruction sequences with
both back edges checked. This assumes ordinary SysV entry, accurate
disassembly and well-behaved external and indirect callees. It does not
verify return-address contents, indirect targets, arbitrary control
flow or all engine callers. The C probe records
the actual entry stack in an instrumented dispatch wrapper. It stops enqueue and sync before device access. A
separate CPU fixture runs the profiler with synthetic timestamps and
checks the emitted dispatch, host records, code bytes and statistics.

The [EFI checks](../tests/verification/test_hotswap.py) trace both
replacement images from the private stack switch. They check the probe,
M1, M2, replacement runner and shared test routines. The
[image checker](../toolchain/verify/efi_stack.py) follows direct branches
beyond those routines. It decodes the seven relative backend offsets and
the empty rebind slot and starts each callback at System V entry depth.
The raw fence-loss path resumes at the depth of the saved stack, assuming
the saved pointer survives. The five inference image targets in the
[firmware build](../baremetal/Makefile) run the same direct branch check.
Each check uses a symbol map from a second, byte-identical assembly.
The tests assemble a [small image](../tests/verification/efi_frames.asm)
with one call reachable only through the backend table. They require all
25 calls and reject a changed callback offset, two wrong saved values,
a shortened quantizer frame and incorrect tap capture. An [ELF fixture](../tests/verification/raw_unwind.asm)
also moves the Linux stack save, restore or both to the wrong BSS slot.
These controls exercise the checker without executing either fixture.

| EFI image | Reachable call sites in the checked build | Direct calls into the compiled drafter |
| --- | ---: | ---: |
| Raw replacement | 708 | 0 |
| Managed replacement | 503 | 0 |
| Qwen3 | 462 | 0 |
| Qwen4 | 894 | 0 |
| Qwen4 DFlash2 | 1,007 | 9 |
| Qwen4 EXL3 INT8 | 914 | 6 |
| Qwen4 EXL3 INT8 B16 | 949 | 9 |

In the DFlash2 and two EXL3 images, the checker decodes the complete
tap capture block in `q4_verify_b8_body`. It checks the layer filters,
the stack save above the padding, each load of the destination pointer
from that save, the source address, the length, the copy dispatch and
the final stack restore. DFlash2 and EXL3 INT8 each copy eight tokens.
EXL3 INT8 B16 copies fifteen. An interior branch, swapped pad or
different source stride fails the check. This assumes valid incoming
base addresses and callees that preserve the saved slot. Other stack
loads and the actual values of those addresses still require separate
checks.

The checks found misaligned calls in the shared console, driver helpers,
ring management, backend and inference bodies. The repaired mapper
preserves the carry from its inner call so a failed map still stops boot.
The Qwen4 fatal path discards an arbitrary caller frame before printing.
The DFlash2 quantizer masks the stack to a 32-byte boundary. Its checked
prologue saves RBP. Either possible rounding gives the same alignment at
a call, and the epilogue uses RBP to recover the original depth. This
assumes the callee preserves RBP.

The checker follows a call into assembly at its decoded address. For
indirect calls and the compiled drafter it checks alignment at the call
site only. It checks depth at reachable assembly returns. This leaves
the original UEFI stack, execution of the switch, interrupts, other
processors, aliases to saved data, indirect targets, stack capacity and
unbuilt configurations outside the argument. Neither these checks nor
the [drafter layout check](../toolchain/verify/efi_drafter.py) establish
correct GPU execution.

The three inference images with a CPU drafter also check the count
printed after `smp_init`. The test decodes its load of `smp_online_cnt`
and checks the save and reload of that result across the banner call
before `putdec64`. It assumes the count is accurate and the print
helper preserves the caller's saved word.

A separate flat-image check starts at the private stack switch in the
[SMP fixture](../baremetal/efi/entry_smp_test.asm). It also starts each
of its three callbacks at the System V function entry depth. It checks
their direct call sites and returns. It does not establish processor
startup, the calling context on each processor or barrier progress.
The service stubs in the handoff probe flag a ninth call, a wrong map
buffer size or a stale key without indexing outside the supplied array.

The [stack checker](../toolchain/verify/x86_stack.py) starts at Linux
process entry in the following main objects during `make verify`.
Linux enters `_start` with a 16-byte aligned stack. A call pushes
an eight-byte return address. Counts refer to distinct reachable call
sites in the stated build. They can change with the configuration.

| Architecture | Main object or configuration | Calls checked per object |
| --- | --- | --- |
| gfx1201 | Qwen4 default, stdin and continuous batching at each of PF_C 128, 256 and 512 | 413, 413, 622 |
| gfx1201 | Same three Qwen4 programs with PF disabled | 392, 393, 639 |
| gfx1030 | Qwen4 default | 210 |
| gfx90a, gfx942, gfx950 | Qwen4 default, in architecture order | 221, 222, 221 |
| gfx90a, gfx942, gfx950 | GLM-5.3 Flash | 168 each |
| gfx90a, gfx942, gfx950 | GLM-5.3 744B host harness | 6 each |
| gfx1201 | Raw Linux hot-swap test | 278 |
| gfx1030, gfx1201 and gfx1250 | Single-device smoke | 17 each |
| gfx1201 and gfx1250 | Multi-device smoke | 36 and 19 |
| gfx90a, gfx942 and gfx950 | Wave64 smoke | 27, 27 and 25 |
| gfx1030, gfx1201, gfx90a, gfx942, gfx950 | Dense test harness | 25 each |
| gfx1030 and gfx1201 | Qwen4 DFlash2 benchmark | 86 each |
| gfx1030 | Qwen4 DFlash2 main and CPU drafter | 226, 229 |
| gfx1201 | Qwen4 DFlash2 main and CPU drafter | 225, 228 |
| gfx1030 and gfx1201 | Qwen4 EXL3 main and CPU drafter | 241, 244 |
| gfx1201 | Qwen4 EXL3 INT8 main and CPU drafter | 239, 242 |
| gfx1201 | Qwen4 EXL3 INT8 B16 main and CPU drafter | 267, 273 |
| gfx90a, gfx942, gfx950 | Dispatch benchmark | 23, 21, 21 |
| gfx90a, gfx942, gfx950 | Kernel test harness | 23, 23, 22 |
| gfx90a, gfx942, gfx950 | Kimi K3 and MiniMax host harnesses | 6 each |
| gfx1100 and gfx1151 | P1 smoke | 51 each |
| gfx1151 | Qwen4 placeholder links, main and unit test | 411 or 413 in main and 8 in the test |
| gfx1201 | Managed copy with system memory or VRAM | 14 each |
| gfx1201 | Llama3 main, all-reduce and kernels tests | 111, 93, 35 |
| gfx1201 | Muse Glimmer default and continuous batching | 181, 215 |
| gfx1201 | Muse Glimmer TP1 standalone and serving | 184, 160 |
| gfx1201 | Muse Glimmer TP2, TP4 and TP8 standalone and serving | 188, 164 for each pair |
| gfx1250 | Ergo standalone and serving | 146, 138 |
| gfx1250 | GLM-5.3 744B and GLM-5.3 Flash | 125, 176 |
| gfx1250 | Kimi K3 and MiniMax M3.1 | 52, 135 |
| gfx1250 | Muse Spark and its DFlash2 benchmark | 546, 60 |

Before the frame repairs, the default gfx1201 Qwen4 object had 50
misaligned calls to `kfd_enqueue_checked`. Each Wave64 GLM-5.3 Flash
port had 21 misaligned calls to `kfd_enqueue`. The Qwen4 and Glimmer terminal error
handlers align the stack before printing, including when callers jump
there at different depths. The gfx1201 stdin engine can jump to the
stack-free `exit_group(5)` stub. Its instructions are checked separately.
The resolver test assembles all five copies of `mp_resolve_path` and
checks their six call sites under ordinary System V entry.

The DFlash2 and EXL3 checks include the layer loops, checkpoint copies
and timing helpers. For the Qwen4 DFlash2 absorb and draft loops the
checker inspects the decoded layer-pointer and ring-start stack operands.
For gfx1250 GLM Flash it checks the seven FP8 calls that pass K on the
stack and the corresponding load after five pushes in the common helper.
These checks depend on the named local symbols and current instruction
patterns. They do not track arbitrary stack contents or live flags.
Pre-switch EFI console and loader calls and exception entry are outside
the private-stack check. The CPU drafter variants use the assembly objects
before the linker renames `_start`. Their C bridge must jump to that
entry on a 16-byte aligned stack. The check starts at the assembly
entry and does not follow the C code. The five dense test harnesses
also check the failure path that calls the KFD diagnostic routines.

The [smoke test backend](../tests/verification/smoke_failure.asm)
injects initialization refusal and a wrong lane value in the six
single-device entries above and the gfx1250 multi-device entry. The host
test checks alignment at the print routines, both diagnostic arguments
and the exit status. In the two EFI images a separate check follows
the decoded loads of the expected and observed smoke results. These
checks do not induce a device fault.

The Linux raw test and both EFI tests share the result verifier.
The raw paths also share reporting helpers. All three functions align
the stack before calling other routines. For Linux the checker decodes
the prologue and validates the save and restore relocations against
`ht_abort_sp`. For raw EFI it checks the corresponding absolute addresses
in the decoded instructions. Both checks follow the fence-loss jump
at the depth of the save in `ht_run`. They assume that the saved value
is intact and belongs to the active run.

Separate checks cover Qwen4 with `MTP_K=5` on gfx1030 and the three
Wave64 targets, plus individual `SAMPLING=1` and `DF2=1` builds on
Wave64. In a clean copy for each variant, use the Qwen4 directory
under the target and run the following commands. Substitute
`SAMPLING=1 build/main_smp.o` or `DF2=1 build/main.o` for the two Make
arguments on Wave64, keep `build/kfd.o` and check the corresponding object.

```sh
make MTP_K=5 build/main.o build/kfd.o
python3 -I ../../../../toolchain/verify/x86_stack.py build/main.o
```

### Offload regeneration

The [offload target](../arch/gfx1250/engines/dsv41_flash/host/offload/Makefile)
assembles the tracked segment copy. Its descriptor and padding occupy
256 bytes and its code occupies 888 bytes. A [host test](../tests/verification/test_build.py)
pins the blob and the two C++ reference inputs separately. It uses a
stand-in converter to check the Make recipe on equal and unequal bytes
and a failed conversion. No GPU compiler is required by this test.

To compare a compiler, run `make -C arch/gfx1250/engines/dsv41_flash/host/offload regen`.
The command prints its new output directory and fails on a byte mismatch.
With ROCm 7.2.0, AMD clang 22.0.0git produced 768 code bytes. The
register descriptor and the initial wave mode and prefetch instructions
differ. The compiler that produced the tracked file is unknown. Treat a
new output as a separate proposed kernel change. Neither the CPU reference
nor the byte checks establish equivalent device behavior. The deployed
kernel still needs an independent review and a physical transfer test.

### Caller coverage and limits

A clean standard matrix produced 89 object paths under `arch/` with a
global `_start`, including the Ergo serving entry. The checks
include all 89. They run on each of the 11 gfx1151 link configurations before the next build overwrites the
same two object paths. Checking just the final pair would miss the three
calls from `run_draft_lmh` in each of the ten configurations that use the
draft screen. Those links use placeholder kernels and must
never be executed. The separate gfx1100 link script checks its six
configurations the same way. It is outside the standard matrix. The
checks start from the entry object alone. They do not walk the linked
gfx1151 prefill overlay. Test-only sources outside the
matrix include Qwen4 unit tests on gfx1030 and gfx1201, gfx11 prefill
tests, signal stubs, the prompt lookup test and verification probes.

The translation group in `make verify-matrix` separately checks the
gfx1151 Muse Glimmer entry objects. It follows 185 reachable calls in
the default program and 216 in continuous batching. On both gfx1151 and
gfx1201, the new batched draft path branches to the terminal diagnostic
on a failed sync. These checks cover host calls and the failure branch.
Device results, scheduling fairness and inference accuracy remain untested
by this walk.

While a nonvolatile register is saved by a push, the engine entry
checker rejects overlapping direct scalar `mov` stores through `rsp`
with constant displacement. This includes partial writes across a
slot boundary, for example into the saved `r15` above the Ergo
self-test's error slot. Other stores, computed addresses and aliases
are outside this test.

The entry checks do not follow calls into linked loaders, tokenizers or
serving libraries. Calls through relocated memory operands are checked
for alignment as external calls. Their targets are outside the walk.
Such calls can also reach a callback in the original
entry object, such as `muse_serve_get_logits_local`. Misaligned stacks
in these paths can affect callees in the queue and serving runtimes.
Passing the entry checks cannot establish end-to-end ABI conformance,
argument values or behavior across all build flags.

For gfx1201 Qwen4, `verify-frames` also checks the two separate prefill
objects when `PF=1`. It starts at the exported allocation and chunk
functions, the continuous batching head function when present and the
two local fallback routines `pf_dense` and `pf_moe_experts`. Each starts
at System V function depth. All 130 ordinary and 133 continuous batching
call sites must be visited at each supported GEMM chunk size. The
[ABI tests](../tests/verification/test_abi.py) also assemble the GEMV
fallback with placeholder kernel data and reject missing exports,
misaligned calls, a changed fatal exit and an unreachable call.
Linux prompt-prefix reuse within a running process provides no evidence
of service checkpoint capture, restoration or resumption.

The gfx1250 Muse and Ergo servers have a separate object check.
[The batch tests](../tests/verification/test_abi.py) assemble each
server and batch pair. Muse runs with and without each of TP4 and
profiling, plus a TP4 profiling build with S3, S4, S7, D3, decode
knobs, a 128K SWA window and metadata in VRAM. Ergo runs with the
basic TP4 options and the default TEP4 and shared token settings.

The walk starts at nonlocal text symbols and direct call targets.
It also checks five alternate Muse blocks from their parent frame
depths, including blocks whose only incoming branch can compile out.
When Ergo is built without TEP4, `cb_mono_setup` returns before its
prologue. The checker starts a second walk there with the original
entry depth so the unused body still gets checked.
Every decoded call must be visited at a 16-byte aligned RSP. The walk
tracks temporary alignment through RBP and R13 in Muse's Atom code and
checks the depth at returns. It assumes that called routines preserve
the System V callee-saved registers. It checks alignment at the indirect
Ergo sampling call in `cb_forward_inner`. It recognizes one call through
RAX between the null check and the error handler. This checks the shape
of the call site, leaving the runtime callback's identity to the caller.
Controls change the register, add a second indirect call and remove the
alignment adjustment in the unused setup body.

The server loop now pads its six saves before calling the batch engine.
The Muse draft step reserves 56 bytes including a kernel save slot.
The tests check the trace and draft slots and the incoming stack
arguments to the BF16 and FP8 GEMM helpers. Fault controls remove
padding, change a profiler call, move a slot and overwrite a frame
pointer. These are checks of specific relocatable objects. They leave
other linked code, other build options, general register and memory
preservation, and on-device inference results open.

For engine objects and the seven EFI images above, the checker follows
the registers pushed at each stack offset and keeps different save
histories separate at a branch join.
Outside the separately recognized decimal loops, each `pop` must consume a
slot created by a `push`. A pop into RBX, RBP or R12 through R15 requires
the same source register. Engine scratch registers may receive another
register's value. In firmware each register must instead match its saved
source unless the [EFI checker](../toolchain/verify/efi_stack.py) lists
the transfer by assembly label and pop order. For example, the field
printer transfers RSI into RAX after printing the label. Swapping the two
scratch restores in `puts` must fail. The EXL3 B16 firmware also pushes
an eight-byte memory operand and must pop back to that same address. The DFlash2
timeout diagnostic
restores RAX before copying the low 32 bits of the ring read index to EBX
for the twelve-dword dump.

On gfx1201 and gfx1030, the EXL3 dense path saves five arguments above
the alignment pad. It saves the split count and block shift before
reading the arguments for the first dispatch. The checker compares
the sequence of pushes, reads and releases through the reduction.
The host fixture moves the pad past three pushes or selects a wrong
input offset. Both edits leave calls aligned and must fail.

For example, moving the alignment pad after the push of RDX in
`qwen4_forward_token` leaves calls aligned but makes the pop into RAX read
padding. The checker rejects that path in the default and stdin builds.
Continuous batching does not reach that routine. This check tracks the
source of a slot. Stores through memory aliases can still corrupt the value.

A branch to `kfd_batch_abort`, `kfd_mgpu_batch_abort` or `l3_fail` can
abandon a frame because those routines make no calls, do not use the
stack and terminate the process or thread. The checker requires the
branch relocation to target the entry exactly. It verifies the code
bytes and absence of relocations in the exit routine in the adjacent
`kfd.o`, `kfd_mgpu.o` or `llama3_io.o`. Keep that companion file when
checking an object separately. This assumes the link uses the checked
definition and that the exit system call is terminal. Tests substitute
a return and offset the target to check both failure cases.

The earlier caller inventory was incomplete. In addition to the
Wave64 GLM ports, the four resolver copies and the Qwen4 variants,
violations reached KFD through dense and DFlash2 tests, EXL3, Llama3,
Glimmer, Wave64 benchmarks, several gfx1250 engines and smoke diagnostic
paths. In particular, following the conditional branch past a possible
abort in gfx1250 GLM Flash exposed further calls inside a token step.
Its seventh FP8 argument now occupies the first eight bytes of a 16-byte
stack reservation. The callee still reads it at the same offset.

A separate test limits explicit KFD memory operands to reviewed scalar
operations, unaligned vector moves and specific streaming loads. The
latter assume aligned profiler signal and code buffers. This helps
explain why some misaligned callers can run successfully. It cannot
establish ABI safety because it does not trace pointer origins, aliases,
implicit accesses or arbitrary callees.

### Build and tool checks

The [build tests](../tests/verification/test_build.py) pass small input files
through the actual Make recipes and their parent targets. They isolate one
recipe at a time, bypass unrelated sub-builds and use prebuilt host fixtures.
They check good inputs, missing terminators, empty kernel lists and nonzero
exit codes hidden behind plausible success text. They also fail the gfx950
reassembler independently, inject errors after successful symbol and program
header reads, and reject missing or executable stack markings, writable
executable segments and dynamic programs in static checks. Separate ELF
fixtures isolate the interpreter and dynamic segment, including a static
PIE without an interpreter. Object fixtures
exercise weak imports, exact allow lists, case-insensitive deny lists and
local symbols that cannot satisfy imports. The full `make verify` matrix
builds the selected production programs and kernels, including the three
Wave64 DFlash targets and DSpark. It leaves additional configurations and
device requirements to the individual engines. The three CDNA DFlash recipes use
the [same checker](../toolchain/verify/cdna_roundtrip.py). They disassemble
with the selected decoder and compare all bytes after the 256-byte descriptor,
including branches, with the output of the selected LLVM assembler. Tests
cover missing instructions, a changed byte at either end, size differences
and missing dot instructions. A mixed pair must fail whether the
bad kernel comes first or last. The separate linear dot-product check
does not establish all wait dependencies.

| Target | Checks |
| --- | --- |
| `prove`, `prove-hotswap` | Rebuild both libraries and both replay programs from checked sources, run kernel replay and audit the declarations and signatures. |
| `test-replay` | Run `prove` and all model and assembly comparisons. |
| `test-hotswap-replay` | Run `prove` and the hot-swap subset, including the hosted firmware and Linux simulations. |
| `test-formal-audit` | Run `prove` and exercise the audit against deliberate faults in a fresh copy. |
| `check-formal` | Run both `test-replay` and `test-formal-audit`. |
| `check-rocjitsu` | Optional emulated queue dispatch, completion, numerical tests and missing-wait controls. |

For a proof-only iteration use `make prove`. Then run an individual case with
`python3 -I -B tests/verification/run.py test_assembly.Assembly.test_checkpoint_callers`.
The runner fails on missing or empty modules and skips. For a replay difference it
reports the first differing result and a command to reproduce it. The comparison
takes **requests and external events** as input. The assembly observations stay on
the comparison side. The harness imports existing test fixtures and assembles
excerpts identified in the engine sources. Refactors of those interfaces or
call sites can require a corresponding review of the probes.

Each proof run removes the previous `formal/.lake` directory. Keep only build
products there. `make clean` also removes it. Kernel replay checks multiple modules
at once and memory use grows with the thread count. The default is four threads.
CI uses `LEAN_NUM_THREADS=2 make check-formal`. Two fault tests import the full
Lean compiler into a library and run their kernel replay with a single thread.
Even then the largest individual process in local tests used about 3.5 GiB.
Allow additional memory for the rest of the build and the system.

### What the proof checks cover

1. [verify.py](../formal/verify.py) refuses tracked Lake products in a Git
   checkout, clears the build directory and checks that the formal inputs stay
   byte-identical between steps. The `git ls-files` invocation trusts the current
   checkout path for that command only. This covers linked worktrees and a
   container whose workspace belongs to the runner's user. A Git error stops
   the check before cleanup. [check_sources.py](../formal/check_sources.py)
   pins the toolchain file, Lake configuration, manifest and exact entry points
   [Main](../formal/Main.lean) and [HsMain](../formal/hotswap/HsMain.lean).
   It rejects extra files outside the permitted paths and symbolic links.
2. Before Lake runs, [SourcePolicy.lean](../formal/SourcePolicy.lean) checks
   the compiler version and commit. It parses the libraries, entry points and
   statement file with the stock `Std` grammar, without elaborating them. It
   checks imports and syntax against the [model language](#model-sources).
   Restricting `open` to project namespaces prevents activation of scoped
   library notation or instances absent from that parser environment. The
   parser sees separate tokens even in `0macro_rules`. Words in comments and
   strings have no effect on the policy.
3. Lake builds with warnings as errors. The driver sets `LEAN_ABORT_ON_PANIC=1`
   so an internal compiler panic fails the build even if Lake would treat its
   output as informational. It resolves the Lean tools before the build, calls
   them by absolute path and searches the toolchain's library directory before
   project outputs during checking. `leanchecker Plasm HotSwap`
   rechecks the compiled library modules through the kernel of the pinned
   release. This catches a declaration inserted without kernel checking even
   if it has no axioms. A second pass checks the compiled statement file and
   executable roots.
4. [Check.lean](../formal/Check.lean) imports only Lean. Its comparisons and
   loops are elaborated without project syntax or instances in scope. Before
   compiling [Audit.lean](../formal/Audit.lean) it loads each library root as
   data with extension initialization disabled. It checks module coverage,
   imports, persistent extension entries and instances. It rejects project
   axioms, unsafe declarations, unapproved partial implementations and
   compiler overrides such as `implemented_by` and `extern`. It also checks
   names recorded with source ranges for collisions with compiler helpers.
   A collision such as `f._redArg` can change the compiled code for `f` while
   leaving its kernel definition intact. The checker follows kernel dependencies
   for every declaration, including private helpers and generated equations.
   Only `propext`, `Quot.sound` and `Classical.choice` are allowed as foundations.
5. Each public theorem with a source declaration needs a matching
   `_signature` theorem in `Audit.lean`. The checker verifies their compiled
   types and universe parameters. The two statements still refer to names in
   the project. To catch a name change that affects both statements, the driver
   compares the SHA-256 digest of each resolved type and its parameters with
   [signatures.sha256](../formal/signatures.sha256). This includes the names
   and instances chosen by Lean.
6. A change to a predicate can weaken a theorem without changing its type.
   Starting at the public theorem types, the checker follows references through
   project types and definition bodies, including private definitions, instances
   and constructors. It records the universe parameters, type, definition body
   when present and constructor order for each dependency. It follows a theorem's
   type only on this pass. The driver checks these records against
   [definitions.sha256](../formal/definitions.sha256). Both digest formats
   depend on the pinned release.

[test_audit.py](../tests/verification/test_audit.py) exercises these layers
in disposable trees. It builds an additional recursive model and tests stale
binaries and checker substitution, syntax and instance overrides, silenced
diagnostics, name collisions, a changed predicate and missing or weakened
statements. It compiles selected faults without the source check to exercise
the kernel and the independent checker directly.

The trusted code includes the host tools, Lean, Lake, the compiler, the build
and checking scripts, both reviewed digest lists and the parsing, fixture and
output logic in [Trace](../formal/Plasm/Trace.lean),
[Plasm replay](../formal/Plasm/Replay.lean) and
[HotSwap replay](../formal/hotswap/HotSwap/Replay.lean). The proofs concern the
underlying definitions. The digests flag changes for review. They omit proof
bodies, the toolchain libraries and code unreachable from the statement types,
including much of the replay logic. Review these separately and use the
[reference comparison](#extend-and-review) against approved sources. Use an
isolated build environment for untrusted submissions. These checks do not
sandbox an arbitrary checkout or prove compiler correctness.

## Targets and proof boundaries

[Target.lean](../formal/Plasm/Target.lean) supplies fixtures to parameterized checks.
A PM4 dispatch writes a count of local data storage (LDS) units in `RSRC2`. An AQL
dispatch carries bytes in the packet and requires the descriptor LDS field to stay
zero. Each row below has a maximum workgroup size of 1,024. The queue column
describes the bundle ABI.

| GPU | Wave | Queue | VGPRs per block | PM4 LDS unit in bytes | LDS limit in KiB |
| --- | ---: | --- | ---: | ---: | ---: |
| gfx1201 | 32 | PM4 | 8 | 512 | 64 |
| gfx1250 | 32 | PM4 (zero LDS only) and AQL | 16 | 2,048 (nominal) | 320 (AQL) |
| gfx1151 | 32 | PM4 | 8 | 512 | 64 |
| gfx1100 | 32 | PM4 | 8 | 512 | 64 |
| gfx1030 | 32 | PM4 | 8 | 512 | 64 |
| gfx950 | 64 | AQL | 8 | — | 160 |
| gfx942 | 64 | AQL | 8 | — | 64 |
| gfx90a | 64 | AQL | 8 | — | 64 |

[test_targets.py](../tests/verification/test_targets.py) compares the assembled
[KB_TARGET_TABLE](../hotswap/kbundle.inc) with [kbundle.py](../toolchain/verify/kbundle.py)
and the Lean fields, including the RSRC3 interpretation for each target.
It checks LLVM descriptors for all eight targets and sweeps VGPR counts 1–256
in six native NASM descriptor macros. gfx1100 and gfx1151 use the LLVM comparison.
The register checks assume exactly two user SGPRs for the argument pointer and
at least two declared SGPRs. On targets without a separate accumulator file,
`no_accumulators` proves that admitted register counts have zero declared
and used accumulators. The Wave32 tests ask for one even when vector space
is available and require refusal. A translated gfx1100 image with padded scalar
inputs needs separate entry validation and cannot be relabeled as a v1 bundle.

**Engine and bundle limits.** The bundle v1 VGPR allocation cap is 256 on
Wave32 and 512 on Wave64. The engine checks use the same limits except on
gfx1250, whose descriptor encodes up to 1,024 VGPRs. Six assembled gfx1250
engine descriptors allocate 352, 352, 416, 416, 736 and 1,024 VGPRs. The tests
accept those allocations for engine use and refuse them for bundles. They also
compare LLVM encodings above 256. These are allocation checks. They do not
establish actual register use, wait dependencies, occupancy or device eligibility.

### CPU evidence by queue

The hot-swap core runs with mock backends for all nine target and queue pairs.
For each pair a fixed history compares commits into the wrong slot with
staged, active and retired cells, a slot past the registry, commits after
release and a double release. The comparison checks that refused commits
leave the active address unchanged and do not call the backend. The raw
address alone cannot identify an installation after its cell is reused.

A separate gfx1201 mock has an empty slot. It checks the exact assembly
errors for missing golden images, an oversized candidate, interior
addresses and indices just beyond the configured tables. Tests seed
unused metadata inside the allocated context to distinguish bounds
checks from the next guard. These are assembly checks outside the
two-populated-slot model. The mock also compares a verified candidate
with grid multiplier two against `Launch.check` across the 32-bit limit.

The following table covers separate comparisons with the ordinary queue writers.
The `target_bounds` theorem checks eight distinct names, queue uniqueness
within each row, nine queue choices in total, wave and workgroup bounds
and the encodings of the LDS units, LDS capacities and engine VGPR limits.
The theorem depends on `Plasm.targets`, so even a change that preserves
those properties changes a reviewed dependency digest. Physical
qualification of each row is separate.

Only gfx1201 has hosted Linux and firmware hot-swap backends in this suite.

| GPU and path | Packet observation | Reservation and behavior at the space limit |
| --- | --- | --- |
| gfx1201 firmware PM4 | Numbered writes, wrap NOP and a 10-dword fence | M2 charges actual size plus 32 dwords. On timeout the batch stays failed until the fence arrives and the owner resets it. |
| gfx1201 Linux multi-GPU PM4 | Whole groups, block and LDS | Per-device cached limit based on a modulo read pointer. Reserve 64 words plus up to 63 for padding. A failed context refuses subsequent dispatches. |
| gfx1201 Linux single-GPU PM4 | Workgroups, block size, LDS, Qwen4 copy calls | 64-dword charge, 128 reserved. A lost dispatch requires an explicit batch reset. |
| gfx1250 PM4 | Whole groups, zero fixed and requested LDS only | Same charge and reserve. One bounded reclaim attempt. Failed drain stays latched until reported after completion. |
| gfx1151 and gfx1100 PM4 | Whole groups and LDS with lazy queue setup bypassed | Same charge, reserve and bounded reclaim as gfx1250, including the diagnostic writer. |
| gfx1030 PM4 | Whole groups and LDS | Same charge, reserve and bounded reclaim as gfx1250. |
| gfx1250 multi-GPU AQL | Plain dispatch and LDS including the fixed minimum | Default headroom 16 slots. Bounded spin, then sticky fatal status and failed sync. |
| gfx950, gfx942 and gfx90a AQL | Plain dispatch and caller-supplied LDS total | Headroom 64 slots. A bounded wait can end with progress, fatal enqueue or failed sync. |

[The M2 test](../tests/verification/test_hotswap.py) drives the firmware
[ring writer](../baremetal/drivers/amd_gfx12/amd_m2.inc) on a host buffer.
It withholds the consumer, checks the published fence and all 1,024 numbered
packets, then resumes the consumer and tests reset and wrap. Replay separates
the refused append and its internally issued fence into two events. The
model records the certified read position at arrival. The driver copies it
into its floor on reset. With the consumer running, a second fill checks
reclamation from the writer's own fence and a retry that fits exactly at the
ring end. A completed engine fence separately certifies the position before
its packet. The test checks both read positions before the next append.
The writer checks room before numbering each engine fence. With 33 free
words, requesting an eight- or ten-word fence requires reclamation. The
test exercises that case through the generic helper, hot-swap backend
and four Qwen4 flush paths. It checks both packet values, the consumer
position and the engine acknowledgment. It also checks a final legal
sequence number, exhaustion, reversed floor and position overflow.
`Ring.engine_fence_order` proves the engine number exceeds the reclaim
number after a required reclaim. It bounds the final position including
the reserve. This model starts after crediting any usable read mark and
assumes serialized publication and truthful, ordered fence writes. A
successful reclaim alone cannot acknowledge the later engine fence.
Physical progress, observation and reset remain unqualified.

[The PM4 probe](../tests/verification/pm4.asm) requires all five single-GPU Linux writers
to refuse zero, fractional or malformed groups and out-of-range LDS before
padding or updating the register cache. The block must be a multiple of 32
through 1,024. The packet uses the larger of fixed and requested LDS.
`Launch.direct_lds` separates direct submission from offline encoding.
The gfx1250 Linux direct path accepts only zero fixed and zero requested
bytes. Any nonzero amount fails the batch before reservation, including
on a cached program hit. Packing, checking and receipt issuance also
require zero static size and zero dynamic maximum on this queue, even
if the backend advertises dynamic LDS. This policy applies to all
gfx1250 PM4 bundles. The 2,048-byte unit remains in the target table
for arithmetic comparisons. The separate AQL packet carries a byte count.

The encoding reference is LLVM revision
`743e1b5d194ad0ee9a55a05d52e3756a67ae2f99`, in
`llvm/unittests/TargetParser/TargetParserTest.cpp`. Use the encoding column
of the LDS granule tests. The local AMD LLVM 22.0.0git compiler produced
1,024-byte units for gfx1250 and 2,048 for gfx950. LLVM 24.0.0 produced
2,048 and 1,280 respectively, matching the reference. LLVM changes
`5f38ae4a77d4` and `7d4160e52ba0` explain those corrections. The latter
size cannot be represented as a power of two. The internal target row now
stores the unit as a multiple of 256 bytes. gfx950 uses only AQL in Plasm.
Rebuild bundles and receipts when the rule-set identity changes.

The [bundle tests](../toolchain/verify/tests/test_kbundle.py) use the fixed
table and report the two known older compiler results separately. To require
a matching compiler too, set `LDS_LLVM` to the directory containing a corrected
`llc` and run `python3 -I toolchain/verify/tests/test_kbundle.py`. The ordinary
`LLVM` setting still selects the assembler and decoder. Ubuntu LLVM 22.1.2 and
LLVM 23.1.8 agree with the pinned gfx1250 size and still emit 2,048-byte
units for gfx950. LLVM 24 also warns about an initial unclaused VMEM
workaround for gfx1250 HSA kernels (LLVM change `5ea45502aab0` and its
follow-ups). The packet tests do not check that prologue. The 2,048-byte gfx1250
PM4 LDS unit still needs a physical boundary-size allocation test.
Using 2,048-byte units on a device that allocates 1,024 bytes per unit
could reserve only half of the requested space. The direct writer rejects
that use pending [device qualification](QUALIFICATION.md). Packet tests seed
all nine old LDS field bits and check replacement on all six Linux PM4 writers,
including clearing them for zero on gfx1250. The smoke test is the only direct caller found by a source
scan under `arch/gfx1250`. Both its ordinary and strict builds pass zero
LDS in the descriptor and the dispatch request to a host stub. The engines
use AQL with byte counts. The scan does not cover indirect, generated or
out-of-tree calls. The kernel execution requirements remain unqualified.

Some versions of the decoder omit nonzero unused operand fields from the
listing. The verifier checks the raw VOP3 source fields covered by
its waiver table. The hot-swap gate rejects a candidate using a reviewed
filler even if its listing looks canonical. Golden images require a matching
waiver and a successful decode of the canonical form. The bundle tests
exercise both, along with an unreviewed filler.

The [sixth writer](../tests/verification/pm4_mgpu.asm) uses a 131,072-word
ring per gfx1201 device. A refresh recovers unread words by modular
subtraction. This needs an accurate consumer position and strictly less than
one lap outstanding. The cached grant allows at most capacity minus 128
unread words. A separate bound protects the 64-bit counter even when the
limit saturates. `Ring.cached_pm4_room` proves that the worst-case charge
permits placement under those bounds. The probe compares the grant, wrap
padding, counter exhaustion, packet fields and refusal latch. For the slow
path, a pause hook advances the consumer by one word or expires the deadline.
At three wrap positions the probe checks the published prefix, doorbell,
return carry, padding on success and an untouched ring after timeout. A
subsequent drain cannot revive the failed context. This tests the deadline
branch without measuring the 15-second wait.

The gfx1030 and gfx1201 single-device PM4 completion waits compare
the seconds and nanoseconds of two monotonic samples. `Ring.wait_open_exact`
checks the 15-second interval with the fractional borrow. A failed
clock call, invalid timespec, sample before the start or 32-bit poll
counter wrap fails the wait. The loop samples at each multiple of
65,536 unsuccessful checks and on completion.

The multi-device runtimes use signed 64-bit nanoseconds. They reject
conversion and deadline overflow. For ring space the interval is 15
seconds on both gfx1201 PM4 and gfx1250 AQL. For completion it is 15
seconds on gfx1201 and 90 seconds across both queues on gfx1250.
`Ring.window_open_exact` proves the unsigned remainder test for
representable samples. The slow paths check the clock on success
and every 4,096 unsuccessful polls on gfx1201, every 1,024 pauses
for space and every 65,536 unsuccessful polls per signal on gfx1250.
Frozen clocks still exhaust the 32-bit gfx1201 counters, the
2²⁸-pause AQL reservation limit or the shared budget of 65,536
full groups of AQL completion polls. Partial groups can occur for
each signal. A clock failure after observed progress still fails
the wait. Completion first sampled at or after the deadline also fails.
Descheduling alone can produce this result. The error cannot distinguish
late completion from lost work. Stop submitting and independently establish
quiescence before reusing the queue or any affected buffer.

The [queue clock fixture](../tests/verification/queue_clock.asm)
compares 154 synthetic histories with Lean, including conversion
limits and both AQL queues. Seven additional cases accelerate the
poll counters. These are sampled checks on particular waits. They
require returning calls and serialized ownership, and do not bound
the time to drain an entire application or to recover a device.

For a 1,024-dword ring with no padding, 831 unread words allow a dispatch,
832 require reclamation and a fence still fits. Replay checks padding, the
trusted floor and addition near 64-bit exhaustion. `Ring.pm4_refines` relates
the subtraction check to `take` for a positive packet within its budget.
The four newly protected writers withhold further submissions after a timeout.
A repeated sync observes the outstanding fence. A late completion advances the
floor and reports the failed batch before allowing the next one. The probe
shortens the wait in a disposable source copy. The gfx1201 simulator separately
exercises late fences, wrap, forced reclamation and the explicit owner reset.
Standalone PM4 engine modules that use void enqueue helpers select
`kfd_enqueue_checked`. On refusal it attempts a drain and exits the process
with code 5. The host draft bridge checks both enqueues and drains before
returning an error. The raw queue interface remains available to supervisors.
The probe observes fence publication and the doorbell through shared memory
after the checked entry exits. Compiled fixtures inject losses in both draft
bridges, a TP4 drain and the two gfx11 P1 marker submissions. The P1
fixtures check 51 reachable calls per object starting at `_start`,
including the failure path entered by a jump. The marker refusal must
print its stage, value and index and exit with status 19. These fixtures
run no model inference. The [source check](../tests/verification/test_assembly.py)
matches the comparison, jump polarity and target spelling at selected direct
assembly sites under engines and bench. It also recognizes specific epilogues
that pass through a status. Review [the list](../tests/verification/engine_branches.txt)
when changing a site. This is a syntax check. It cannot follow arbitrary
control flow or indirect calls, or establish the run-time values of all grids.
Process exit reports a failure and gives no recovery guarantee.

Descriptors must stay immutable while their program key is cached. A direct
writer validates static LDS on a new descriptor and can reuse that value at
the same address. Each dispatch checks requested LDS. On gfx1201 a program
record has a separate tagged key. Before reusing an address for a new image
on a single-device PM4 queue, quiesce it and call `kfd_pgm_cache_reset`.
The reset clears host register state. The caller still owes device cache
maintenance and synchronization. Keep multi-GPU descriptor addresses
immutable for the life of their registrations. All six PM4 probes request
one byte beyond the dynamic LDS limit with a readable, cached descriptor.
The gfx1201 multi-GPU probe requires a failed context with unchanged
write pointer and queue count. A readable descriptor distinguishes
incorrect acceptance from a page fault.
All six PM4 probes protect the descriptor page against reads on an exact
hit. A changed dynamic size can require other descriptor fields again.
The probes check the cached
static minimum, null single-device keys, the reserved gfx1201 tag and
rejection of invalid static sizes after single-device reset. The five Linux
single-device writers are also checked by entering the queue initialization
block after allocation with dirty host pages and a populated cache, then
returning before queue creation. This isolates the reset instructions from
system calls and device setup. On gfx1201 it also checks the saved fence
position and pending flush flag directly. Four single-device cache tests
start one byte above the target granule and check for two units after a
one-byte request. The gfx1250 test requires zero and rejects a one-byte
request.

A separate gfx1250 PM4 test marks entry to reservation and sync on a
1,024-word ring. The producer is at the last word. A valid request
either pads and wraps or calls the test sync on a full ring. Nonzero
fixed and requested sizes are rejected separately before either entry,
with unchanged producer, floor and ring bytes. It repeats with a warm
descriptor key, including a deliberately corrupted nonzero cached size.

The [loader probe](../tests/verification/test_hotswap.py) checks 14
pairs of static size and dynamic maximum for each gfx1250 queue kind,
including zero, the disputed boundaries and the target maximum. It
compares the offline header with Lean independently of installation.
For a nonzero PM4 bound it requires the packer, structural check and
receipt issuer to refuse the image. It then constructs a negative
fixture from an AQL image, changing the queue, folding the nominal
field, recomputing the checksum and supplying a matching synthetic
receipt only in memory. Validation and staging must still return
`HS_E_LDS`.
The probe checks that rejection leaves the active entry intact and
calls no mock operation. The separate core test also rejects a golden
image with nonzero static LDS. For admitted images the probe checks
the actual mock launch record and requested byte count. The AQL backend
still accepts nonzero LDS. The PM4 backend accepts a zero-sized image
and refuses a later one-byte request.

The [compatibility predicate](../formal/hotswap/HotSwap/Contract.lean)
requires both bounds to be zero on gfx1250 PM4. The theorem
`HotSwap.pm4_zero_lds` proves that even the requested and effective
sizes are zero for a successful raw launch of a compatible record.
Only gfx1201 has a device replacement backend. Neither the receipt
nor these mock launches qualify the gfx1250 field unit.

[The AQL probe](../tests/verification/aql.asm) checks a packet at wrap, including
grid, block, descriptor, argument pointer and LDS. The Wave64 caller supplies
a valid rounded grid and total group segment size including the fixed minimum.
On Wave64, if the read index leaves too little room, the writer publishes
the prefix, samples Linux `CLOCK_MONOTONIC` and waits. The slow path
samples time every 1,024 stalled polls and immediately before granting
a slot. It refuses an interval of 15 seconds or more and keeps the
2²⁸-pause limit, which can expire earlier. A free slot needs no clock
read. Sync separately starts its completion timer after ringing the
doorbell, checks every 65,536 polls and checks again on completion.
It also retires the queue if its 32-bit poll counter wraps. A failed
clock call, invalid sample or time before the start fails the wait.

`Ring.wait_open_exact` relates the fractional-second borrow to an exact
nanosecond interval. The [clock fixture](../tests/verification/wave64_deadline.asm)
substitutes Linux clock readings and selected consumer or signal
updates. It checks argument registers, timeout, late progress, a delayed
grant after two clock checks, a signal already clear at the first
load and the retirement latch. For the frozen
clock cases, the first pause moves the sync counter to two polls before
its final periodic sample. The test changes the signal on the last pause
and one pause earlier. It checks the exact poll and sample counts,
success before wrap and retirement at wrap on all three targets. The
fixture skips the earlier iterations. The room test leaves 1,025
polls, checks that the counter survives a periodic clock sample and
distinguishes a grant on the last poll from a grant after retirement.
The ordinary AQL probe runs with the real clock. It checks the packet, producer, published
position, doorbell and original spin bound. It advances the consumer or
shortens the wait to two pauses. The 200-launch Wave64 device smoke
test cannot fill a 4,194,304-packet ring. Evidence for this room wait
comes from host tests.

Wave64 Qwen4 speculative decode also waits on an acknowledgment
before reusing a half of the argument buffer. The three single-stream
loops and both four-stream loops allow 2²⁴ pauses per step. Printing
tokens cannot reset this limit. After the last pause they attempt one
bounded sync and reread the mirror. A failed sync or continued stall
exits the process with status 5. Before printing, the host rejects a
count above the sequence capacity. The 8,192-position configurations
reserve an extra page so the output ring ends before the first of
5,632 fallback argument slots.

`Ring.mirror_progress` bounds pauses in a supplied read history. It
requires an observed acknowledgment to build and a successful drain
if the positive budget was exhausted. The [decode probe](../tests/verification/wave64_decode.asm)
executes the five loop bodies with shortened counts, synthetic mirror
updates and a sync stub. It checks early and late progress, stopping,
failed drains, lack of progress, count checks and the retry after token
output. It assumes truthful GPU writes and returning output operations.
It does not establish physical visibility or progress.

These are separate sampled deadlines. They assume serialized queue
ownership, a reliable clock and returning system calls and MMIO accesses.
A descheduled thread cannot enforce an elapsed bound on return. The
polling limits do not guarantee device progress, a whole-operation
deadline, safe resource reuse or recovery.

On gfx1250 the AQL probe also checks the cached index
and sticky failure. The probe observes the previous carry behavior on
a dropped live gfx1250 enqueue. That API remains void. Callers must
check sync for batch failure. A timed-out gfx1250 signal retires the queue, as do
invalid positions and recording beyond the indirect buffer. On Wave64 a
lost enqueue calls `exit_group(5)` because the void API allows callers
to poll for output before sync. This includes oversized LDS on gfx90a
and gfx942, where the old path ended only the submitting thread. A CPU
probe submits an oversized request from a worker and checks the exit
status of the entire process on all three targets. A failed sync returns
−1 and retires the queue to prevent signal reuse. Use a fresh queue after
failure. The hosted tests check that Wave64 finalization writes profile
data only on successful sync. They do not force a real GPU hang.

The [Wave64 caller probe](../tests/verification/wave64_callers.asm) runs
the assembled smoke and dense test clients with the AQL writers on all
three Wave64 targets. It compares 201 smoke and eight dense dispatches
per target. Each packet must point to its kernel bytes in a host arena.
The comparison reads the fixed LDS minimum and resource word there.
It asks Lean for the packet fields using the fixed workload dimensions
and zero additional LDS. The probe supplies signal progress and both
smoke output patterns to let the clients finish. It does not execute
kernels. A GPU virtual address need not be CPU-readable, so the runtime
still trusts the caller's total. Other callers, including variable-size
engine launches and external job files, need separate evidence.

The [gfx1250 dispatch fixture](../tests/verification/aql_admission.asm)
checks the actual packet in a live ring and during recording. The writer
rejects an unknown GPU, a null descriptor, zero grid dimensions, a zero
block or one above 1,024, and static or requested LDS over 320 KiB. It
checks the cached descriptor too. On refusal, neither producer advances
and sync reports failure. A cache miss can populate the descriptor cache
before refusal. A valid mapping, stable descriptor contents, correct
argument storage, allocation lengths and serialized submission remain
caller obligations.

Lean compares the plain 1D launch cases with the target limits. The raw
writer still accepts plain AQL shapes beyond the verified whole-wave,
rounded-grid subset. The separate hosted comparison checks clustered
packet bytes, including packed 1D precedence over global dimensions.
With profiling enabled, the writer uses the pending packet type to
distinguish a plain 3D dispatch from an extended dispatch. Byte 2
can be 3 in both. Host tests check that the ordinary recording gets
its tag at byte 48 and the extended recording keeps its dependency
field zero, with both cold and seeded descriptor caches.
Cluster sizes must be 1 through 16 on each axis. The writer checks exact
division and rejects y or z cluster counts above 65,535. Clustered packet
semantics and execution on a physical gfx1250 remain unverified.

For gfx1250, the [two-queue replay probe](../tests/verification/aql_replay.asm)
checks the raw and split replay interfaces. `Ring.aql_split` proves that
the first and remaining packet counts cover the entire recording and respect
the 4,096-packet prefix cap. Input lengths count dwords. Each nonempty
recording needs a buffer and a multiple of 16 dwords. Even an empty
member must refer to an initialized device. Both the one-pass and early
doorbell modes of `kfd_mgpu_enqueue_ib_all_split` require the **entire**
recording on each queue to fit the usable ring, by default 4,080 packets
or 65,280 dwords. This limit applies even if the recording buffer is larger.
An invalid member or failed reservation latches failure for sync. During
a bounded wait, a kick can publish work pending before this replay.

The grouped API now checks the final slot on every nonempty queue before
copying the first packet. `Ring.aql_grant` proves that a grant at that
read index covers every packet in both passes, including counter and
headroom bounds. The probe checks second-queue pressure, progress, timeout,
wrap, profiling and overlong recordings. The separate single-device
`kfd_mgpu_enqueue_ib` streams one packet at a time. The probe exercises
a full lap plus one packet there. A stall during streaming can still
leave a published prefix. The queue counts only complete packets.

The [DSV4.1 engine](../arch/gfx1250/engines/dsv41_flash/host/engine/dsv41_engine.c)
can fill the four queues from four threads (`--par-enqueue 1`). A slow
reservation publishes every queue, including one another worker is
filling, so the engine first asks `kfd_mgpu_room` whether every queue has
room for the whole range. The answer refreshes each cached read index.
`Ring.aql_grants` proves for one producer per queue that, after a grant on
every queue, the next reservation of each unfinished producer succeeds at
its cached read index, whatever the progress of the others. So none of
them waits or kicks. The theorem assumes one producer per queue, atomic
index reads and no other enqueue or kick meanwhile. It does not model the
memory order between the threads. Without room, or with the profiler,
stamps or a recording active, one thread fills the queues as before.
The [parallel producer fixture](../tests/verification/aql_room.c) compares
4,800 answers of the assembled `kfd_mgpu_room` with `Ring.aqlGrant` in
Lean. This is a finite comparison. It also runs four threads on four
queues in host memory.

This requires a serialized producer, truthful monotone read indices and
live immutable input arrays and recordings of the stated lengths, with
valid contents distinct from the destinations. The checks do not validate
arbitrary packet bytes, guarantee atomic device execution or recover
from a hardware fault.

The same probe samples the carry flag immediately after the barrier writer
and its signal and wait wrappers return. It checks the dependency and
completion fields, both rings, producer positions and doorbells for cached
room, refresh, progress after a kick, timeout, invalid positions and a
previous failure. The probe shortens the stalled wait to one iteration.
A reservation refusal returns carry set, leaves the packet unwritten
and makes sync fail. The fixture checks the complete signal buffers at
return and samples the first two fields during a stalled reservation.
The queue selector rejects invalid device and queue numbers. The barrier
and signal interfaces check the device index before using the context.
The signal and wait wrappers also refuse a null signal. Valid signal
wrappers set the kind and value to 1 before waiting for room,
so a refused signal may never complete. The probe cannot
establish physical signal completion or memory visibility. The same seven
conditions exercise the optional timestamp packet writer. The test
observes the packet, a cleared value slot, the used and dropped counts,
both queues and sync after refusal. It does not execute the timestamp
kernel or qualify the clock.

### Optional emulation

Run `make check-rocjitsu` on x86-64 Linux with NASM, GCC, the shared library
for the current Python interpreter, NumPy, pytest and Mirage with RocJitsu.
Use an isolated Python environment. The checks were exercised with Python
3.12, Mirage 0.2.0, RocJitsu 0.3.0 and LLVM 24 objdump first on `PATH`.
The gfx11 P1 builds also use ROCm LLVM including `ld.lld` under `LLVM`.

The [driver](../tests/rocjitsu/check_contracts.py) links each assembly
runtime into a test process. Mirage supplies memory, queue and doorbell
setup. PM4 starts with the invariant register packets from the corresponding
runtime. Each of the nine target and queue pairs runs three smoke dispatches
with different arguments. The check compares every output lane, the signal
or fence and both positions. The single-device PM4 paths and the one-rank
gfx1250 AQL path do not exercise multi-device collectives. The gfx1030
profile warns that shader-array geometry differs from the declared total.

The suite also exercises smoke and RMSNorm on gfx950, gfx1250 and the strict
gfx1250 build, plus Kimi K3 cases on gfx950 and gfx1250. One gfx1250-only
case is skipped on gfx950. Three additional gfx950 cases execute the
four DFlash kernels whose literal encodings changed. They check RMS
normalization and quantization, top-16 selection over a partial group and
a merge with ties, and an exact cyclic walk through the selector. The runner treats `memory-wait:` diagnostics as
failures even if the numbers agree. It requires diagnostics when the scalar
wait is removed from two temporary smoke kernels. This samples dependencies,
instruction execution and floating-point results on the emulator. It cannot
establish general wait correctness, real cache visibility or hardware timing.
The optional SDK is independent of ordinary builds and the formal CI job.

### Device checks

The checks below require exclusive access to suitable hardware. The normal
formal target never opens a device. Keep results with their tested binary
digests. See the [source and device record](VERIFICATION_EVIDENCE.md)
for the coverage revision and instructions to check its source binding.

The [Linux observations](VERIFICATION_EVIDENCE.md#what-ran) include
two Radeon AI PRO R9700 configurations (PCI device `0x7551`). The
small-BAR device ran the raw GTT test. A dedicated large-BAR device ran
both GTT and CPU-visible VRAM, with 277 checks per placement using
`200 ro`. The Radeon RX 9070 XT (`0x7550`) has separate evidence for
both placements. These are distinct device configurations.

The managed clients run two Qwen4 golden copies, checking every word,
the source and both guard regions. The 73,728-word case uses full
workgroups and the 1,028-word case has a masked tail. The clients use
coherent GTT for the data. Only the code placement changes. The hosted
test relinks the client objects with a recorder that checks the allocation
and the parameters passed to the backend. It stops before device access.

```sh
make -C arch/gfx1201/tests/hotswap all verify managed-copy
arch/gfx1201/tests/hotswap/build/kfd_hotswap_test 200 ro
arch/gfx1201/tests/hotswap/build/managed_copy
# Requires CPU-visible VRAM and an HDP flush mapping.
arch/gfx1201/tests/hotswap/build/managed_copy_vram
```

Separate two-, three- and four-device gfx1201 allocations passed multi-GPU smoke tests.
The replacement checks ran on one device at a time.
The revised gfx1100 and gfx1151 P1 programs each passed 20,000 dependent
dispatches and the address check near 4 GiB. See the
[build record](VERIFICATION_EVIDENCE.md) for the binaries used in each run.
The gfx1030 smoke checked 256 lanes.
The gfx950, gfx942 and gfx90a smoke tests each checked a barrier, 16,384
lanes and 200 queued dispatches. These are observations on selected devices.
No physical gfx1250 or firmware boot is claimed here. The replacement kernels deliberately produce different outputs.
No replacement speedup, model-level numerical parity, general cache visibility,
fault containment or production publication authority follows from these runs.

### Shared obligations

| Area in `formal/Plasm` | What Lean checks | Where the comparison stops |
| --- | --- | --- |
| `Words`, `Descriptor`, `Launch` | Bit-field round trips, preservation of unrelated bits, register allocation and accumulator bounds, rounding, overflow checks and unique workgroup and lane indices. | Register use comes from a listing or fixture. Instruction semantics and wait dependencies require separate checks. |
| `Engines` | Strided row bounds, unique partition coverage and the argument layout, exact byte coverage and disjoint accesses of `k_copy_f32`. | The tests inspect the decoded copy instructions, exercise caller excerpts and observe launch packets. Arithmetic performed by other kernels stays outside these proofs. |
| `Ring` | No overwrite of unread words, including padding, one outstanding fence, late arrival and failure latched until drain and report. With space for twice the fence budget, a reclaiming PM4 fence fits across histories before counter exhaustion. | See the queue table. Queue progress, deadlines, memory ordering, retirement before 64-bit wrap and truthful completion remain external. |
| `GpuVm`, `Boot` | Aligned disjoint 4 KiB and 2 MiB mappings, shared table charges, atomic capacity rejection, interior translation, disjoint executable and writable physical bytes in a private tree, boot handoff and versioned invalidation acknowledgments. | The standalone [builder](../baremetal/drivers/amd_gfx12/amd_gpuvm.asm), EFI retry, initial hot-swap and Qwen4 mappings and M2 acknowledgment handling run on the host. Other M2 arenas, device isolation, physical handoff and truthful hardware acknowledgment remain open. |
| `Serving` | Free-stack uniqueness and reference bounds, accepted token counts and page ceilings, exact prefix and window membership, delayed restore ownership, cancellation and stale IDs. | Allocator, radix matching, decode completion and delayed restores run as assembled code. Token identity, residency, ownership discipline and truthful copy completion remain inputs. |
| `Factory/Decision` | Four passing reports in order on the same subject, expiry, revocation, independent authorization and the exact 2% duration threshold. | The hosted conformance controller checks supplied records. Managed device images refuse promotion. `hsm_faster` compares two unsigned durations using full-width products. Real authentication, clock, identities, qualification, measurements and signing are external. |

The standalone GPU page-table comparison includes a rejected 1 GiB
leaf and an attempted descent through a 2 MiB leaf whose physical
address aliases the synthetic table arena. Every refused map must leave
the context and arena unchanged. Separate assembly checks reject an
unaligned arena base and a malformed directory entry targeting the
first unused table. No device uses these test mappings.

[EFI probes](../tests/verification/test_assembly.py) execute the boot-service
thunk and the retry loops from both entry sources. Controlled services vary
the map key, map size, failures and success through the fourth attempt.
The separate `handoff` model starts with four map/exit pairs available.
A map error halts the loop. An exit error consumes an attempt and requires
a fresh map if the budget remains. Both routines test the EFI error bit,
so nonzero warnings can still advance the loop. The proofs characterize
the map and exit transitions and exclude admission of a ninth service
return for every history. This count assumes each firmware call returns.
The comparison uses observed call order and terminal outcomes for both
loops with supplied status words. The bounded model derives refusal after the fourth failed exit. Neither
model verifies firmware's map-key validation or service availability.
The hosted M2 path stops before the smoke and engine dispatches when the initial
GPUVM invalidation never completes. Initial setup and later protection changes
share a 2,000-poll spin followed by up to 100 one-millisecond delays and
polls. The host counts ACK reads and checks the immediate response, both
last polls, the delay argument, missing acknowledgments and semaphore
release. The initial request writes VMID bit 0. Later protection changes
also request cached-level invalidation. The fixture observes the implementation's
semaphore writes. Correctness of this hardware protocol, acknowledgment
freshness and timing on a real device remain unknown. Tests also delay and
withhold later acknowledgments. This checks particular boot transitions.
The model's version numbers still abstract the hardware protocol.

The EFI files separate RX text from RW zero-fill data. On takeover the
two single-CPU hot-swap images require NX and four-level paging. They
enable supervisor write protection and make the identity map non-executable
except for read-only image text. Only the intersecting 2 MiB chunks use
4 KiB leaves. An MMIO override of the image, an out-of-range mapping or
exhausted table storage halts boot before activating the tree. The host
tests inspect both PE files and invoke the mapper with text crossing
page and directory boundaries. A NASM symbol map from a byte-identical
assembly locates the GDT, CPUID and address checks, map error branch and
NXE, PGE, WP and CR3 sequence in the final bytes. The tests also inspect
the refusal loop, including the limit of 65,536 polls per character and
the branches to the serial output and shutdown paths. Disassembly alone
cannot establish that the code ran. These permissions apply after takeover.
The PE images leave `NX_COMPAT` clear. There is no assurance about
firmware permissions before takeover. Other images, including
SMP and inference, retain their separate post-exit paging behavior.
The DFlash2 CPU drafter's only writable datum is its eight-byte state
pointer. The build rejects a nonzero initializer, separates the ELF load
segments and places the pointer at the beginning of EFI BSS. Assembly
assertions tie the named eight-byte slot to the end of file data. The
[image check](../toolchain/verify/efi_drafter.py) compares the linker's
symbol offset and the final drafter bytes against the RX/RW boundary in
each of the three affected images. Host tests use the last page of each
hot-swap image as a stand-in for the separate drafter and inject layout,
permission and byte errors. Those inference images still have no
post-exit W^X qualification.

The three initial smoke pages are RX code, read-only arguments and RW
output. In both replacement images the rest of the initial GPU pool maps
only the golden and staging regions RX and the data region RW. A hosted
test starts with dirty tables and samples the GPU view at the first
invalidation, before dispatch. It checks all directory and leaf entries,
including unused space, and replays 327 mappings and interior translations
as one `private-vm` history. The model charges only populated regions.
Firmware reserves the entire PTB pool. The smoke simulator reads one page
of code, checks the descriptor's prefetch span independently and restores
its usual lookahead for subsequent kernels. Stale writable translations
are injected for negative tests. The separate hosted engine queue tests
add their own synthetic arena after the replacement run.

All four Qwen4 variants split the mixed 2 MiB region at VRAM offset
32 MiB into 512 separate 4 KiB leaves. The GPU gets read and execute
permissions for the kernel slots. The rest of that region and the
remaining 2 MiB leaves are readable and writable with execution
disabled. The standard layout puts additional kernels above the
argument ring. The other three layouts have contiguous slots. NASM
checks slot alignment, occupancy, placement and the size of each
included kernel after its 256-byte descriptor. It also requires all
executable pages in the split region to belong to slots. The checks
do not validate the instructions, padding or execution on a device.

A [host probe](../tests/verification/qwen4_vm.asm) runs the firmware
table builder with substituted register access, delays and flushes.
It records the tables on the invalidation request and checks both
acknowledgment and timeout. The comparison checks the entire initial
table image against a separate layout, including unused entries, and
checks physical order and permissions across all 13,810 leaves per
variant. Replay groups the observed mappings and walks of their final
bytes into independent `private-vm` histories of at most 64 leaves.
The table charges in those histories apply to each group separately.
No full firmware boot or device invalidation occurs in this fixture.

`GpuVm.no_writable_code_alias` rules out a write to the physical byte
returned by an executable translation through any other virtual address
or the same address after any sequence of private installation attempts.
This applies to the modeled VRAM tree. System memory, alternate apertures,
other address spaces, CPU writes through BAR0, changes after the snapshot,
stale translations and device enforcement require separate evidence. The
general `vm` operation and the M3 engine arena have no such restriction.
The Qwen4 GPU still has write access to weights, state and command data.
Separating executable pages alone cannot contain a candidate kernel.

For serving, the prefix probe varies token divergence and missing sliding-window
pages. It compares the longest usable full-page prefix, page arrays and tail
node for a 128-token window. Decode replay checks acceptance clamping, page
ceilings and both pools' released tails. The scheduler refuses length or
rounding overflow before updating the request. For active prefill and
decode requests, cancellation replay compares both pools with Lean after
release, a repeated cancellation and reallocation. It checks slot metadata,
neighboring rows, missing window pages, surviving references and free-stack
order. A separate instruction check verifies the index save in the local
slot before slot cancellation. The C preemption test also has a 60-second
timeout. These probes cover the tested
routines and layout, with no end-to-end inference or concurrency claim.

For a restore, the first refused copy leaves the plan with the caller. After any
copy has queued, the engine owns the plan through the last completion. `Lease`
projects onto one arbitrary owned page. An accepted start transfers one existing
reference. Other owners may release only their own references. A new owner such
as the radix tree must acquire its reference before the restore lets go.
[test_serving.py](../tests/verification/test_serving.py) drives both the full and
sliding-window pools, delays copies, applies pressure and reuses a slot. A
disposable change that releases on cancellation must fail at the first premature
allocation.

**Restore lifetime.** [kv_offload.asm](../serving/kv_offload.asm)
uses 64-bit handles. The low word holds a 16-bit slot and a generation
from 1 through 32,767. The high word holds an epoch from 0 through
2,147,483,647. A slot retires after its last generation. The engine tries
another free slot or refuses before taking ownership. Successful renewal
takes a new epoch from the same counter as initialization and resets
generations. All restore tables in one loaded offload object share that
counter. Once it reaches 2^31, renewal and initialization with a restore
table fail before modifying the engine. A demotion-only engine needs
no epoch.

Lean proves the signed range, field recovery, generation non-reissue within
an epoch and separation across any two increasing epochs. The tests exhaust
a slot, check fallback and replay delayed ownership using `lease`. They
also save an old handle, reuse its slot and generation, and check that
state, finish and cancel cannot act on the new restore with that handle.
Truncated and wrong-epoch values are tested. The [migration
guide](../serving/README.md) lists the new linker names. An engine must
remain initialized and serialized. The earlier counter reset could make a
stale cancellation retire a new restore with the same low word. The tests
reuse that word across initialization, run eight independent owners
against one allocator and compare 2,048 epoch reservations. Replay also
covers interleaving, stale counters and exhaustion. The Lean proof of
separation assumes ordered, atomic reservations. The ABI test checks for
the locked compare-and-exchange instructions in both assembly paths.
The counter does not protect against
forks, unloading the image, copying engine state or a caller that resets
live storage. Real completion and last use remain caller obligations.

The [DSV4.1 host adapter](../arch/gfx1250/engines/dsv41_flash/host/serve/dsv41_offload.c)
holds IDs only in its deferred records. Its serialized tick asks
`kv_offload_renew_ids` to renew exhausted generations after the last record
and copy are gone. Assembly checks that slot zero has retired, the copy
queue is empty and every slot is free. The [compiled owner
fixture](../tests/verification/restore_owner.c) starts with 64 cancelled
restores at generation 32,767 and retires one copy at a time. The scheduler
stub refuses once before accepting each fallback. It checks the live token
and ID in each deferred record, ownership transfer and disposal. A linker
wrapper observes calls to the real assembly renewal routine. The test
compares 128 tick decisions, epochs and generations with `Offload.renew`
and `Offload.renewHandles`. A deferred fallback counts as held until
submission. `Offload.renewAt` models a shared cursor, including epochs
skipped while other engines reserve values. `Offload.renewal_successor`
relates it to `Offload.renewHandles` when the cursor immediately follows
the engine's epoch, as it does in the compiled owner fixture.
At continuous load, 64 × 32,767 admissions without such an idle point still
force fallback to recomputation until renewal. Other owners must implement
the same lifetime rule. If another slot retires before slot zero, capacity
stays reduced until slot zero also retires and the owner becomes idle.
`Offload.renewal_iff` characterizes the reset of a table of any length,
including refusal on an empty table. `Offload.renewal_waits` covers a
valid slot carried through any sequence of modeled events. If its final
state belongs to a successfully renewed table, the number of completion
reports for its initial generation is at least its initial pending count.
This assumes the owner reports its handles, slot states and copy completions
truthfully. Renewal invalidates saved handles in the same engine lifetime.
It cannot identify the holder, find escaped pointers or attest to completion.

The server stops admissions before shutdown, cancels active restores and
drains the backend before freeing the deferred arrays. Copy tickets include
demotions. The adapter polls after draining and checks every active ID and
every slot before release. If shutdown cannot confirm completion it retains
the storage. The server exits with status 5 and relies on OS process and
queue cleanup. A host fixture exercises failure and retry, partial completion,
a demotion without a deferred record, an untracked busy slot and the server
exit path. Device teardown after a timeout still needs qualification.

**Page references.** [paged_kv.asm](../serving/paged_kv.asm) implements
`kv_pool_try_retain`. It returns 1 on retain and 0 for an invalid, free or
saturated page. Retain and release use the low 32 bits of the page ID for both bounds and addressing. A subprocess
sets bit 55 in the argument register and checks allocation order after
shared and final releases. Both this test and the page history put a
nonzero count just past the final page and check that an out-of-range
retain or release leaves it intact. Tests include the final legal
retain and refusal at 65,535, plus rollback on failed acquisition. A failed
scheduler hit falls back to cold prefill. The radix and restore paths must
publish only references they have acquired. The lease proof relates successful
retention followed by restore finish to a surviving reference. Clients still
must release only references they own.

**Host and radix pins.** These are separate 32-bit reader counts. A
ready host page or a live node may have zero readers. Under serialized
access, `host_tier_try_pin` now returns 1 for acquisition and 0 for refusal.
A run lookup stops before the first page it cannot pin. The caller owns
only the returned prefix. `radix_try_pin_path` preflights the entire path
before incrementing counts or changing recency. It returns 0 for a dead
node, invalid parent, cycle or saturated count, and 1 for a pinned path.
Only a successful acquisition requires an unpin. The
[migration guide](../serving/README.md) lists the three new linker names. The assembled serving objects must resolve the new
entry points and reject references to the old void ABI. This catches stale
direct clients when linking against these objects alone. It cannot force an
external client to check EAX or observe its last use.

The scheduler releases both pool references for each acquired pair
and falls back to cold prefill on path refusal. Restore planning unwinds
earlier host and resident pins if the window or final path cannot be
acquired. [Pages.pin_exact and Pages.pin_saturated](../formal/Plasm/Serving/Pages.lean)
cover exact increment, the 32-bit bound, count restoration and refusal
without change on a stable list of distinct records. The [replay tests](../tests/verification/test_serving.py)
seed boundary counts directly, compare host and path pins, check list
membership and observe both caller failures. These checks assume a stable
tree and an owner that releases each pin once after completion. A
full three-node tree checks that the traversal budget permits acquiring
and releasing a valid path at capacity. They do
not establish a workload that can accumulate billions of readers.

The radix walk also has a separate proof. `Pages.pin_walk_iff` checks
the walk against an exact chain of valid, in-range, unsaturated nodes
ending at the null parent. No node can occur twice in such a chain.
Consequently the node capacity suffices as the walk budget.
`pin_tree_refusal` leaves every count unchanged when there is no such
chain. `pin_tree_acquired` relates the second pass to the count model,
including the counts outside the path. These results require stable
parents and exclusive access. They cover counts only. They leave list
updates, timestamp semantics, memory layout and completion to other checks.

The host comparison enumerates 16,875 three-slot inputs, varying parent
links, validity, saturation and the starting index. It also exercises
an invalid ancestor before any cycle and ten chain and cycle examples
with up to 256 slots. The synthetic slots have no LRU links. The test
checks byte preservation on refusal and checks access stamps on success.
Initialized tree tests exercise the lists separately. Each of the two
cycle probes runs in its own child with a 30-second test timeout. A
separate restore case trims an ancestor window page, confirms an
approximate resume, saturates the remaining page and checks that undo
returns a cold plan with all ten fields set, including a zero approximate
flag. The timeout detects stalled tests and does not bound device progress.

The [source inventory](../tests/verification/test_serving.py) checks named
restore, page and pin clients in assembly and C-family files under `arch`,
`baremetal`, `hotswap` and `serving`. The DSV4.1 adapter is the only
production restore owner found. Page ownership passes through the pool,
scheduler, radix tree, host tier and offload assembly. The [object
check](../tests/verification/test_abi.py) examines the test and branch
at all seven direct retain calls and all four direct single-pin or
path-pin calls in the selected objects. This includes two same-object
calls without external relocations. The C tests declare these acquisition
results with compiler warnings for unused results. The stress client
aborts on a failed retain before it records the matched prefix. These
checks do not cover generated or indirect users, other languages, aliases,
unselected build variants or clients outside the tree. They cannot
authenticate the owner of an arbitrary release.

`Pages.pair_rollback` proves that a failed two-pool retain leaves both model
pools unchanged after compensation. A new radix node is cleared before it is
returned to the free stack. A refill delays publishing a newly held full
page until the sliding-window retain succeeds. Tests inspect free slots,
live flags, hash reachability and both pools after failures. This guarantee
is per node. Earlier completed prefix nodes can survive a later refusal.

The [cursor comparison](../serving/test_fast_radix_cpu.py) builds the same
scheduler twice with distinct symbol sets and enables the production cursor
switch on one. Both variants run the default policy, a 256-page keep
window with pressure enabled and the strict checkpoint configuration
with commit before eviction. The first successful append trims the
eligible prefix. Later strict appends trim the spans that just left
the window. A page refilled by another walk outside those spans can
remain resident until eviction. The comparisons also exercise
unequal full and sliding-window pools and prompts longer than 512 pages.
With eager trimming disabled, a two-request case crosses page 512 and
checks that stripping a sliding-window page unlinks it from the eviction
list while preserving the full page.

[Batch.trim_span](../formal/Plasm/Serving/Batch.lean) characterizes which
pages are eligible for a visit after a successful strict append with fewer
than 2³² complete pages. The strict path assumes checkpointing is enabled.
A final commit can repeat an append without advancing the page count.
An unchanged or smaller count visits no pages. Zero keep
disables trimming for both prompt and reply. The comparison checks the
absence of a call in that case, at the end of the first keep window and
when the reply has just filled its window. It also checks a reply that
starts with fewer than one window committed. Checkpoints and pins can
keep pages in a visited span. A hosted probe
captures the cursor and span arguments at the assembly boundary, checks
the resulting pages and reference counts and compares with Lean. It covers
prompt cache hits, the first append, refills, a checkpoint, reply pages and
both cursor settings. The strict trim probe also checks the sliding-window
page ID and live flag after each visit. It repeats both cursor cases
with a synthetic `RADIX_NODE_PINNED_SYS` page in the first trim span.
No current production caller sets this bit.

`Batch.cursor_fresh` assumes a monotone eviction
count and a saved low word from that tree. It proves the epoch gate rules
out reuse at or after eviction 2³², even if the low word matches.

Both paths record the previous successful append for trimming. The cursor
requires immutable prefix tokens and a matching eviction epoch. Before any
touch, the resumed path checks depth and ancestors. A missing page supplied
by the caller or an invalid depth requires the root walk. Direct tests
cover a free node, a zero depth with missing pages and a live ancestor
chain deeper than the shorter request. An order change
alone relinks sliding-window entries by parent pointers. This still takes
linear time. Two interleaved requests protect their committed token pages
against reads on the resumed path. Internal timestamps represent subtree
maxima lazily. Before clearing an evicted child, save its stamp and raise the
parent to at least that value. The tests compare expanded timestamps, both
LRU lists, hash and free space, including forks, recycling and epoch wrap.

### Reporting a lost batch

The Linux and firmware simulators fill the gfx1201 ring through
`hs_enqueue`, hold the consumer until the writer refuses work, then
execute the accepted prefix. Both issue two `hs_quiesce` calls and
two `hs_sync` calls. Both control calls and the first owner call
must report `HS_E_DRAIN`. Only the owner may clear the failure.
A second owner call can succeed on the drained queue. Linux emits
an additional ten-word fence on each call in this fixture. Firmware
writes no further packets. The tests inspect the cursor, latch and
return codes and compare them with the ring replay.

`Ring.owner_failure` separates reporting from waiting. After a loss
and an established drain, quiescence preserves the failure for the
owner. The owner's first finish reports failure and clears the latch.
The theorem assumes exclusive ownership, a trustworthy completion
and no intervening submissions. This concerns reporting a failed
batch. It does not restore a stopped managed session.

## From an engine call to a batch

The [copy contract](../formal/Plasm/Engines/Copy.lean) requires matching positive
word counts divisible by four, readable and writable disjoint spans, 16-byte
alignment, sufficient extents and ordering before the next reader. It bounds the
32-bit byte offset and both 64-bit addresses before narrowing. The destination,
source and count start at bytes 0, 8 and 16 of a 24-byte argument block. The
remaining four bytes are zero in the packing example.

**Choose the launch rule by entry point.** `hs_enqueue` rounds the active thread
count up to a whole workgroup. The direct [Linux callers](../arch/gfx1201/engines/qwen4/main.asm)
pass `N / 4` threads to `kfd_enqueue`. It refuses partial groups.
The [firmware callers](../baremetal/drivers/amd_gfx12/amd_qwen4.inc) pass
`N >> 10` workgroups directly. Both direct paths require a positive multiple
of 1,024 words. Check the word count before shifting. A packet writer cannot
recover discarded bits or check that the kernarg count matches the grid.

| Words | Active threads | Rounded groups | Observed direct Linux groups |
| ---: | ---: | ---: | ---: |
| 4 | 1 | 1 | refused |
| 1,020 | 255 | 1 | refused |
| 1,024 | 256 | 1 | 1 |
| 1,028 | 257 | 2 | refused |
| 2,052 | 513 | 3 | refused |
| 73,728 | 18,432 | 72 | 72 |

[test_assembly.py](../tests/verification/test_assembly.py) checks the decoded
[copy kernel](../arch/gfx1201/engines/qwen4/kernels/k_copy_f32.asm) and measures
the direct packet or refusal with an unrounded input. It also assembles count
and launch excerpts from four firmware sites and 14 sites in the Linux
entry source, including both barrier values, the manual batched save
and all six calls to `cb_copy_gpu_f32`. It exercises Linux draft lengths
3, 4 and 5. The captured
Linux grid goes through the packet writer. The sampled calls supply whole groups.

For Linux prompt-prefix reuse the save copies 64 MiB from `cur_state_va`
to `home_state_va + ST_SLOT_STRIDE`. The reload reverses that copy.
The excerpts also compute the address for saving the final 32 KiB hidden
row. The tests compare the packed arguments with Lean using distinct
active and home addresses. They supply the cache hit and the slot.
They do not check the scheduler's choice, the contents of the cache or a
device transfer. When changing a caller, review the extracted instructions
and expected addresses in `test_checkpoint_callers` together.

For the first token's convolution checkpoint, the test also executes both
argument-pointer writes using fixed allocation bases. Firmware maps kernel
ID 27 to offset `0x1B000`. Linux uses the same offset. Both cover 294,912 bytes
in 72 workgroups. Allocation metadata and ordering are fixtures. These excerpts
do not execute an inference step.

[test_hotswap.py](../tests/verification/test_hotswap.py) packages this kernel
twice for the golden and candidate images, obtains receipts through the Python
verifier and selects logical slot 0. The raw mock observes the published state,
argument pointer, barrier, workgroup, grid and LDS. For 1,028 words it observes
512 rounded threads. The separate managed [copy adapter](../formal/hotswap/HotSwap/Copy.lean)
checks the request against the selected contract ID, multiplier 1, shift 2
and group size 256. The assembly operation `HM_COPY` also requires a 24-byte
shared-address argument block and checks both full extents, alignment, overlap,
permissions, ordering and matching counts. The mock tests rejection and rounding,
including a span ending exactly at 2⁶⁴. It distinguishes adjacency from a
one-byte overlap in both address orders and checks zero count with
nonempty buffers, null bounds, missing data and a failed first drain.
The device test uses pinned coherent
buffers and the golden image only.

### Firmware state and the prefill producer

The [standard Qwen4 image](../baremetal/efi/state.inc) stores the active
DeltaNet, convolution and PLE addresses, the three PLE normalization
pointers and the MTP counter in eight-byte fields. Each PLE metadata
array needs 16 eight-byte entries. Token decoding can index 512 reverse
bytes. The tokenizer initializes 524,288 four-byte hash slots and
524,288 sixteen-byte merge slots. The vocabulary index has room for
262,144 pointers. Previously several fields overlapped and the merge
table clear extended four MiB past its reservation.

The [layout probe](../tests/verification/test_assembly.py) measures 15
spans between assembled labels. It compares each required extent and
a one-byte short case with the shared matrix contract. The
[tokenizer probe](../tests/verification/qwen4_tokenizer.asm) runs the
common routine text from the four variants using the standard layout
and resident metadata. It exercises a 512-byte merged token and checks
the resulting index, neighboring fields and malformed lengths. The
routines require nonempty vocabulary and merge arrays within capacity,
a spare merge hash slot and a rule with two nonempty parts. The rule
must fit the merge buffer after removing the separator. These checks
assume the loader supplied accessible strings and tables. They do not
validate arbitrary GGUF files.

The [prefill probe](../tests/verification/qwen4_step.asm) runs the standard
firmware's single-token forward pass on the CPU. It sets up 30 DeltaNet
and ten attention layers with synthetic weights and records the producer's
packets and current argument slot at the M2 boundary. An independent
schedule checks the initial registers, each of 1,157 dispatches and
the final fence, including cached state, barriers, program, arguments,
block and grid. The tests compare the actual recurrent and PLE pointers
and the post-layer copy against the expected offsets. They replay the
grid conversions, argument matrix and 8,192-word copy against Plasm.

The standard EFI producer checks each step against an ordered
schedule in the image. It requires an empty batch at entry, a fresh
128-byte slot for each dispatch and a complete schedule before flush.
Each row fixes the kernel, group count, threads and barrier. The
expert rows resolve their kernel from the corresponding layer and
quantization field. A mismatch halts with 0xE0FD. Already submitted
work can still be in flight. No other writer may enter the step.

`Layout.admitted_slot` relates the checked request and the next argument
address to a supplied valid matrix. It proves every byte lies in the
argument arena and follows every earlier slot. The fixture also seeds
prefixes, changes one field at a time, exercises all four allowed expert
types, rejects mismatched and unknown types and checks incomplete
flushes, extra rows and overlapping step entry. These checks assume
stable metadata, truthful counters and serialized access. They cannot
prove that the immutable plan is the correct numerical algorithm.

The same fixture executes the standard draft, KV update and four-token
verification routines. It checks the 38-dispatch KV prefix against the
45-dispatch draft and compares every packet for all six combinations
of the supported fused gate/up and down kernels. Each four-token pass
issues 1,162 dispatches. All 30 pairs of recurrent update and normalization
kernels use separate slots with the same 12 argument words. The test
checks each group's previous state, four output addresses and the final
32,768-element hidden-state copy. The fused kernel takes one type and
one stride for two matrices. The producer refuses mismatches or a stride
that cannot fit the argument field. Missing schedules and attempts to
reinitialize the queue during a step fail before submission.

The probe substitutes embedding and PLE lookup, code metadata, ring
acceptance, completion and the argmax result. It uses synthetic weights.
The standard producer holds a step open across intermediate drains.
Each 16-bit field specifies the length of the next required batch.
A prefill token requires a KV update unless it ends the prompt.
A speculative step requires three drafts and one verification batch.
Continuing after three agreements also requires a final KV update.
The code checks the active length at allocation, dispatch, fence
and retirement. It consumes the length only after a strictly newer
fence and an empty queue. A lost step halts with its remaining
work recorded. This assumes a single serialized producer. There is
no generation handle or concurrent publication on this direct path.
Firmware still uses its own M2 queue. Other variants, saved streams,
promotion, numerical results and device ordering remain unqualified.

The [combined fixture](../tests/verification/qwen4_sequence.asm) runs
two prefill tokens and the speculative loop through the real M2 ring
writer, including wrap padding and fence allocation. It reads back
the published packets and checks program and argument addresses,
selected resources and the 64-bit fence sequence. Twelve histories
vary the initial ring cursor and the agreement prefix. Eight more
inject a latched queue failure before one of the required batches.
The cursor stays at slot zero on loss, even when output has started.
Seven omission tests remove entire producer calls. Eight more cases
perturb the owner, schedule or fence at entry or completion. The
host fixture checks the refusal position and the number of kicks.

`Ring.drains_exact` proves that an accepted sequence of observed
drains has the planned dispatch counts in order. Each count is positive.
Fence IDs fit in 64 bits and strictly increase, with gaps allowed for
internal reclamation. The fixture provides controlled values for the
registers, completion word, embeddings and GPU outputs. Neither an
observed count nor a simulated acknowledgment establishes device
visibility, last use or an authenticated restore point.

### Standard firmware checkpoint selection

The [prompt fixture](../tests/verification/qwen4_prompt.asm) exercises
the standard Qwen4 token writer with a no-merge stub and stops before
the embedding load. It checks both ends of the vocabulary, 4,096
scratch IDs per piece and the 2,048-position output limit including
special tokens. The trusted model still has to supply the actual
embedding rows and lookup tables.

One decode iteration reserves four positions and uses the preceding
position for the first draft. The standard image stops on an invalid
slot, position, token, pending step or incomplete queue drain. Draft
IDs are limited to 65,536 choices. It copies four verified IDs from
the arena after completion and checks each against the 248,320-entry
vocabulary. It assumes that the device published all four results
before the fence and that they remain stable through the copy.
When all drafts agree, the final MTP KV update must finish before
the host selects a new slot. For a continuing step, the console
prints accepted drafts only after that selection. A failure during the
last KV update or slot validation leaves the previously verified token
visible and suppresses the drafts. A stop or output limit can end the
request without selecting another slot.

`Batch.checkpoint_admits` and `Batch.checkpoint_exact` characterize
the position and five-slot rotation for a continuing iteration.
The [checkpoint fixture](../tests/verification/qwen4_checkpoint.asm)
executes the loop and slot planner with controlled outputs. It checks
288 combinations including every agreement mask, wrap and invalid
windows. An additional 85 runs compare draft counts and checkpoint
changes with `Batch.draft_output_exact`. The model takes the agreed
prefix, output budget, first stop index and readiness as inputs. Separate cases check print limits, early stops, malformed IDs,
dirty queue state, changed results, a failed KV update and a damaged
slot or base. The fixture assumes a single owner, supplies a fixed
state base, replaces device work and observes the host pointers.
Terminal output can stop before commitment. An earlier print or KV
write cannot be undone by refusing a cursor update. The test cannot
establish numerical parity, actual KV contents, a durable checkpoint
or recovery after a crash. Other decode variants need separate checks.

### Registry and managed protocol

The [registry](../formal/hotswap/HotSwap/Protocol.lean) starts after seal. It models
one complete published table, immutable golden records, a monotone publication
sequence and cells pinned by selection or pending retirement. The spare-table
lemma proves the single-entry repair under its synchronization premise. The
linearization assumption is one control writer, one ordered queue and a common
admission lock. A fault is scheduled for the relevant backend call. An idle
report must cover all readers, queued and running work. A failed stream rebuild
must make stale streams unusable. Cache invalidation may be ordered for the next
accepted dispatch. The backend must execute it before fetch.

Ordinary publication failure preserves selection and sequence. Emergency
rollback publishes golden even if the subsequent drain fails. The table epoch
becomes zero and the model's publication sequence advances up to saturation.
Ordinary changes refuse sequence exhaustion. Emergency rollback saturates
the sequence, and staging refuses installation serial exhaustion.
Displaced storage remains unavailable until idle and invalidation are established.
A failed stream rebuild can report `rebind` and still retire cells if both
operations succeeded. Repeating an emergency while the immutable table is
already published skips the rebuild. A scheduled `stream` fault then has no
effect. A backend without a rebuild callback skips that fault on every path.
Cell handles include session and installation serial. The raw ABI returns an
address. The optional controller adds the session, cell and serial checks. Seeded histories
exercise reinstallation, publication, dispatch, emergency and quiescence.
They compare status, sequence, table epoch, generations and cell states at
each step and check the mock counters for stale or overlapping operations
and premature reuse.

[Managed.lean](../formal/hotswap/HotSwap/Managed.lean) specifies the optional
[assembly controller](../hotswap/managed.asm). One owner opens a batch and captures a snapshot. The
[batch proofs](../formal/hotswap/HotSwap/BatchProofs.lean) relate every accepted
launch with that token to the record at opening, across arbitrary intervening events.
Ordinary changes are refused until explicit close and a completed finish. Success
requires a drain, at least one submission and no lost dispatches. A lost token
can never issue another packet or finish successfully. Emergency rollback revokes
the token. An emergency or failed stream rebuild stops admission. Only the
hosted conformance build can resume on reported idle, invalidation and
checkpoint restoration. Each new publication, emergency or successful test
recovery requires a fresh clear before fetch. Only an accepted packet can
discharge that obligation.

The default build follows `Managed.withoutAuthority`. Starting with the
initial registry, `golden_packet` proves that every accepted packet in this
model names the golden record for its slot. After an emergency,
`emergency_stop` proves that every later non-emergency request is denied
without changing state, even across further emergency attempts. These
statements assume exclusive management of a freshly sealed registry.
The host compares histories on ordinary and golden-only registries for all
four emergency outcomes. It also checks refusal to resume in the linked
Linux supervisor and the simulated firmware. This checks admission only.
Work already issued may still access memory.

The [scheduled supervisor](../hotswap/plan_supervisor.asm) checks an
explicit list before the general controller can return success. Its public
entry points are `hs_init`, `hs_golden`, `hs_seal`, `hsm_plan_init`,
`hsm_plan_step` and `hsm_faster`. The registry is local and golden-only.
The separate names keep older clients from allocating a manager that
lacks the two schedule pointers. The standalone default controller
exports the same three managed calls and requires a separate registry.

For this interface include [plan.inc](../hotswap/plan.inc) and allocate
`HsPlanManager`. Call `hsm_plan_init` on a
freshly sealed context and pass `HsSchedule` as the control argument to
`hsm_plan_step` for `HM_BEGIN`. Its count and array pointer describe a
nonempty ordered list of `HsSubmission` records. The supervisor supplies
the schedule and keeps its rows and argument blocks immutable through
drain. It must establish mapping, accessibility and disjointness from
mutable state. Begin rejects a missing schedule, a null or empty array,
or a byte product or endpoint that would wrap. Each enqueue or checked
copy must match the next operation, slot, argument address, count and
requested LDS before the controller reads copy arguments or invokes the
queue. A mismatch or extra submission poisons that token. Only a successful
enqueue advances the cursor. After explicit close and drain, a short
batch fails even if its prefix succeeded. Stale tokens cannot consume rows.

`Managed.scheduled_batch` proves that the extra guard succeeds exactly
when the plan is nonempty, the submitted rows match it in order and all
remaining admission and backend results are successful. Those results
are inputs. Replay compares generic and checked copy schedules with
hosted assembly. Both gfx1201 simulations also run the linked supervisor
after seal. Tests check omitted, substituted and excess calls, the
successful schedule, observed dispatch counts and output. A separate
conformance build retains the original variable-length batch tests with
synthetic permits.

The guard cannot tell whether a trusted plan contains every operation
in a real inference step. It compares argument addresses and relies on
their contents remaining stable. The engine must supply the correct
schedule, route all writers through admission and retain every buffer
until the last actual use. No inference engine currently supplies this
integration.

The two flat managed images have fixed workloads. The Linux supervisor
requires exactly one checked copy on slot zero. A generic enqueue cannot
bypass copy admission. The managed firmware requires two slot-zero
dispatches of 5,003 elements with the boot argument address and zero
requested LDS. An extra or mismatched submission with the current token
poisons the batch before it can write a packet. A short batch fails
after drain. `Managed.fixed_batch` proves the extra guard succeeds exactly
when the count matches and every per-submission check passed. It takes
each check result as input. The host compares 10 Linux histories using
the linked supervisor and a mock queue, and 19 firmware histories using
the simulated M2 path. These include omitted, extra and substituted
operations. This checks the two fixtures. It cannot establish a complete
inference step or the lifetime of the buffers that the caller supplies.

The modeled [decision rule](../formal/Plasm/Factory/Decision.lean) requires ordered
admission, contained trial, numerical parity and timing reports. The permit
must be current, independent of the author and bound to the exact installation,
configuration, slot, contract, incumbent, publication sequence and policy in
that session. A successful promotion in the model consumes its permit even
if the winner later changes back. The model assumes a trusted catalog
binding symbolic image IDs to immutable bytes and resource minima. It
assumes the truth of authentication, revocation and qualification inputs.
The implementation has no such protected issuer.

### Supervisor interface and trust boundary

[managed.inc](../hotswap/managed.inc) defines the SysV request and control
records. Initialize the selected manager exactly once on a freshly sealed
context. The fixed images use `HsManager`, `hsm_init` and `hsm_step`.
The scheduled supervisor uses the larger manager and planned calls above.
Supply a fresh nonzero session, configuration and policy ID. Both verified
receipts and GPU read-only code are mandatory, as is the exact rule-set
pin. The raw registry can disable receipt checking or accept any rule
set with a zero pin. The managed admission test checks refusal of zero
and changes in either half of the 64-bit pin. Submit each request under
exclusive supervisor ownership. A concurrent attempt returns busy.
Retry a busy emergency.
Do not mix raw calls or another manager with this session.

* Save the cell and serial from stage. Use both and the session for release
  or promotion. The supervisor supplies the receipt and reviewed resource
  minimum. A minimum above both the fixed size and the permitted dynamic
  maximum is refused before staging. Golden images must already be safe
  at their static minimum.
* Begin writes batch and publication sequence. Carry both with session and owner
  on every enqueue, close and finish. Use `HM_COPY` for checked copies. Generic
  enqueue relies on its engine to validate the operation-specific inputs.
  The Linux copy supervisor refuses generic enqueue.
  A lost enqueue poisons the batch. Close it and finish the drain before reuse.
  Wait for a completed finish before releasing data or consuming results.
* In the conformance build, promotion reconstructs nine subject fields from
  the slot, current publication, staging record and supervisor state. In this
  ABI image IDs are session-local GPU addresses. Bind them to immutable bytes,
  serial and sequence in the protected catalog. The assembly checks the permit,
  the four ordered reports, expiry, distinct reviewer, qualification and revocation.
  `hsm_faster` checks a supplied pair of medians separately. The promotion path
  trusts the evaluator's timing report.
* After an emergency or failed stream rebuild, keep the session stopped.
  Retrying emergency rollback can complete a drain. It cannot restore
  serving state or reopen the session. Keep every buffer pinned until
  quiescence is established. Follow the [recovery requirements](QUALIFICATION.md#stop-and-recover)
  before bringing up a fresh context. Never reinitialize a running one.

The supervisor must own all pointers, authenticate callers and evidence, keep
request and control memory stable, pin data through completion and enforce
resource minima, time and revocation. The controller does not make a writable
control record trustworthy. Negative tests change the permit and report fields,
try stale handles and replay old evidence. Both hosted gfx1201 backends exercise
managed golden dispatch, promotion with synthetic reports, dispatch, rollback
and return to golden. These are test integrations.

The default controller rejects `HM_PROMOTE` and `HM_RECOVER` without
reading a supplied permit or restoration flag. The separate `HS_TEST_PERMITS`
build exercises authorization and recovery with synthetic records.
In that build a claimed restoration and successful quiescence allow
admission to resume. The claim is an input to the model.
The scheduled supervisor, fixed copy supervisor and managed firmware
refuse to assemble in that mode. All three restrict the underlying registry commit to the
slot's golden address. This prevents unqualified selection in those
builds. It supplies no affirmative publication authority.

The Linux managed copy target combines [supervisor.asm](../hotswap/supervisor.asm)
with its KFD backend before linking the client. The nine exported symbols are
`kfd_init`, `kfd_fini`, `kfd_alloc`, `kfd_print_str`, `kfd_hs_open`, `hs_golden`,
`hs_seal`, `hsm_init` and `hsm_step`. Negative links exercise raw registry
calls, KFD writers and the backend table. This link boundary prevents
accidental imports. It cannot protect writable memory, prevent a separate
raw build or authenticate a caller.

`make -C baremetal managed-efi` builds `BOOTX64_MANAGED.EFI`. After the
initial seal its test driver uses the controller to stage generation 1,
refuse promotion without evidence, release the handle and submit two golden
dispatches in a batch. The host runs this path through M2 and checks output
and packets. The raw replacement stress driver is excluded from this
configuration and has its own EFI image. The
ordinary inference engines do not provide a production managed replacement
service. Physical boot, protected evaluation, mandatory adoption and
checkpoint recovery remain open.

The [existing interface](HOTSWAP.md) admits individual calls and permits
publication between them. The raw mock accepts generation 3's default 512 bytes
of LDS. The managed fixture requires at least 6,400 and tests an 8,192-byte
request. `test_receipt_ruleset` compares the verifier's issued receipts with
the assembled `KB_RULESET_HASH`. If the loader refuses a golden image, check
that diagnostic for a stale rule identity. The hosted firmware and KFD device
models run the existing gfx1201 generations and check actual program addresses,
launch registers and outputs.
Those generations intentionally compute different results. The Qwen4 firmware
and live replacement test are separate images. Real boot, isolation, cache
visibility, numerical parity, end-to-end recovery and timing remain device
and evaluator obligations under the [RFC](SELF_EVOLUTION_RFC.md).

## Replay format

From the repository root, send one independent `v1` request per line. Use single
spaces, ` | ` between records, unsigned decimal without leading zeros and `0`
or `1` for Boolean fields. The parser accepts numbers through 2^64 for exclusive
bounds. Individual contracts apply narrower limits. A line can contain at most
65,536 characters and 4,096 events. Unknown versions, malformed records, empty
input and extra command-line arguments exit with status 2. Discard the entire
run on error. A well-formed refusal is an ordinary reply.

```sh
printf '%s\n' \
  'v1 grid gfx950 aql 1028 1 2 256' \
  'v1 copy 1028 1028 0 4112 8192 4112 1 1 1' \
  'v1 direct-copy gfx1201 1028 1028 0 4112 8192 4112 1 1 1' \
  'v1 pm4-grid gfx1201 18432 256' \
  'v1 commit 15 4 2' \
  'v1 boot | exit 1 | edit | dispatch | ack 1 | dispatch' \
  | formal/.lake/build/bin/plasm-replay
```

```text
257 2 512
257 2 4112
refused
72
17 2
ok | ok | denied | ok | submit
```

The first two replies distinguish rounded threads from copied bytes. The direct
copy rule rejects the partial group, and the checkpoint grid gives 72 groups.
The fifth reply counts committed tokens and pages. The last shows that a translation edit
blocks dispatch until acknowledgment. Histories return one result per event
in order. `prefix` and `decision` take several input records for a single verdict.

| `plasm-replay` header after `v1` | Input or result |
| --- | --- |
| `targets`, `target gpu` | Names or wave, queue mask, VGPR/SGPR maxima and granules, RSRC3 mask, LDS unit and limit, group limit. |
| `resources gpu` | RSRC3 kind (0 zero, 1 prefetch, 2 accumulator offset) and engine VGPR cap. |
| `counts gpu word v s`, `registers gpu r1 r2 r3 v s a dv ds da` | Encode the low ten count bits of RSRC1 or check used and declared register counts against a bundle allocation. Use `engine-counts` and `engine-registers` with the same fields for the engine cap. |
| `lds gpu queue word bytes`, `grid gpu queue n mul shr wg` | Resulting RSRC2 or active threads, workgroups and rounded thread count as in `hs_enqueue`. |
| `aql-split words head` | Early and remaining packet counts for a recorded stream, or refusal on a partial packet or out-of-range input. |
| `wait-window budget first second s ns t nt` | Unsigned 64-bit budget in nanoseconds and the arguments of `wait-open`. Checks signed nanosecond conversion and deadline range. Returns `ok` only for a valid elapsed interval in [0, budget). |
| `wait-open first second s ns t nt` | Two clock-success bits and two timespecs as unsigned 64-bit fields. Returns `ok` for valid samples with elapsed time in [0, 15 seconds), otherwise `refused`. |
| `pm4-grid gpu threads wg`, `aql-room capacity headroom written read` | Whole workgroups for a direct PM4 call, or the AQL single-slot room verdict. |
| `aql-packet gpu r2 n mul shr wg fixed requested` | Block size, rounded grid and maximum of fixed and requested LDS bytes. |
| `copy n argN dst dstSize src srcSize read write ordered` | Active threads, rounded workgroups, copied bytes. `copy-args` takes the same inputs and returns the packed integer. `direct-copy gpu` followed by those inputs requires whole workgroups. |
| `admit-slot base size rows stride bytes sent allocated arg k g b f kernel groups block barrier` | Check the next slot, allocation count, argument address and expected and supplied dispatch rows. |
| `drains previous counts…` | One or more planned counts, followed by `count serial` events from completed batches. The first fence must exceed `previous`. Returns `ok` or `refused`. |
| `matrix base size rows stride bytes`, `partition count ranks index` | Row-span verdict or owning rank. |
| `pm4 capacity chunk reserve`, `aql capacity [headroom]` | `send size`, `read pos`, `fence size`, `arrive pos`, `quiesce`, `finish`. Replies include written, read, marker, completed and lost. PM4 uses dwords, chunk 0 charges actual size. AQL uses slots with default headroom 64. |
| `lost-pm4 capacity end` | Resume PM4 replay after a loss with the published prefix completed at `end`. The owner has yet to receive the failure. The reserve is 32 words. |
| `engine-fence capacity floor written size reserve serial` | Reserve space, account for any required reclamation and return the position after the fence and the next serial, or `refused`. |
| `pm4-start capacity floor written budget keep` | Start position after wrap padding, or refusal. The Linux dispatch budget is 64 and the reserve is 128. |
| `handoff` | `map status` and `exit status` take decimal 64-bit EFI returns. A successful map yields `service`. Exit yields `ok`, `retry` or terminal `denied`. A failed map, wrong event order or further event after termination yields `denied`. |
| `vm capacity`, `private-vm capacity`, `boot` | VM uses `map va pa size system execute write` and `walk va`. Private VM refuses system pages and overlapping physical write and execute access. Boot accepts `service`, `exit current`, `edit`, `ack version`, `dispatch`, `timeout`. |
| `pages capacity` | `alloc`, `retain id`, `release id` report free count and each reference count. Replay caps the pool at 256 pages. `pages 1 refs` initializes one page with a 16-bit count for boundary tests. |
| `restore` or `restore lastGeneration` | Start from an idle slot. `start queued refusedNext`, `complete id`, `cancel id`, `finish id` report generation, busy, pending and cancelled. |
| `pin-path counts…` | A nonempty list of 32-bit counts in leaf-to-root order, or one ready host page. Returns success and the resulting counts. |
| `pin-tree start` | Up to 256 records of `parent live count` in node order. Parent 4294967295 terminates the walk. Returns success and all resulting counts. |
| `restore-id slot generation` | Low word of a restore handle or refusal. |
| `restore-handle epoch slot generation` | Positive signed 64-bit handle or refusal. |
| `issue-epoch cursor` | Reserved epoch and next cursor, or refusal at or above 2^31. |
| `renew-at cursor epoch held copies slots…` | Shared allocator. Returns the reserved epoch, next cursor and cleared generations or refusal. Uses the slot encoding below. |
| `renew-handles epoch held copies slots…` | Consecutive reservations with no intervening owner. Returns the next epoch and generations or refusal. |
| `renew held copies slots…` | Encode each slot as twice its generation plus a busy bit. Returns the cleared generations or refusal. In a `restore` history use `renew held copies` for the current slot. |
| `retain-pair full window` | Input one reference count per pool. Returns a success bit and the resulting counts after both retains or compensation. |
| `lease` | One page with `alloc`, `retain`, `release` and the restore operations. Replies show free count, references, generation, busy, pending and cancelled. |
| `trim-span first before now prompt keep window` | Strict trim skip and count in pages. The first flag is 0 or 1. Use after a successful append. Zero keep or a non-advancing count returns `0 0` on both branches. |
| `reuse-cursor fast tail low current` | Whether the switch, nonzero encoded tail and eviction epoch permit a cursor attempt. The tree must still validate the path. |
| `draft-output accepted budget stop ready` | Drafts to print and whether to advance. Budget excludes the previous verified token. Stop is the number of drafts before a terminator. Ready means the checkpoint was validated after all drains. |
| `checkpoint capacity pos slot a b c` | Nonzero next position and three agreement bits. Returns the position and circular slot after the required token and contiguous agreeing prefix, or `refused` for invalid bounds. |
| `commit old pending accepted`, `prefix window` | Commit clamps acceptance. Prefix takes `query tokens…`, `cached tokens…`, `resident logicalPages…` in order. |
| `decision now author qualified revoked subject` | `permit reviewer expiry authenticated subject` followed by `gate status expiry authenticated subject` per report. `faster candidate incumbent` checks positive medians in the same units. |

A subject is nine IDs in the order `session configuration slot contract image
serial incumbent sequence policy`. Gate names are `admission trial parity timing`.
Statuses are `pass`, `fail`, `skip` and `timeout`. See
[test_replay.py](../tests/verification/test_replay.py) for refusals and boundary cases.

```sh
printf '%s\n' \
  'v1 raw gfx1201 pm4 | stage 0 0 1 ok | commit 0 0 1 ok | emergency timeout | release 0 1 | quiesce ok | release 0 1' \
  'v1 raw gfx1201 pm4 | emergency ok | emergency stream' \
  'v1 raw-copy gfx1201 pm4 | dispatch 0 1028 0' \
  | formal/.lake/build/bin/hs-replay
```

```text
ok 1 1 0 0 SFFF | ok 2 2 1 0 AFFF | drain 3 0 0 0 DFFF | pending 3 0 0 0 DFFF | ok 3 0 0 0 RFFF | ok 3 0 0 0 FFFF
ok 2 0 0 0 FFFF | ok 3 0 0 0 FFFF
packet 0 256 512 0 1 1 0 0 FFFF
```

The suffix records publication sequence, table epoch, generations of two slots,
and four cells (`F` free, `S` staged, `A` active, `D` draining, `R` retired).
After the timeout golden is selected, yet the first release is pending. The
second history skips the repeated rebuild. The third dispatches the golden
copy image with 256 threads per group and 512 rounded threads.

* `hs-replay` accepts `layout actual total entry code guard cell flags generation`
  or a history headed by `raw gpu queue [no-rebind]`, `raw-copy gpu queue`,
  `batch gpu queue` or `copy gpu queue`.
  The `image-lds gpu queue fixed dynamic` query tests admission of a
  fixture with the two supplied LDS bounds and a matching receipt.
  The negative PM4 fixtures use a synthetic receipt to exercise the
  loader independently of verifier refusal.
  It returns `ok` or `denied`. For gfx1250 PM4 the generation-one
  history fixture uses zero static LDS so it can still be installed.
  The `scheduled-batch required` query takes that many rows of
  `op slot argument count lds`, then one row of `ok op slot argument count lds`
  per attempt. The combined replay limit is 4,096 rows.
  The separate `fixed-batch required [checks...]` query takes a required
  count of one or two and up to 4,096 success bits in submission order.
  It returns `success` or `failed` for the extra finish guard.
  The `batch` and `copy` histories exercise the managed conformance
  interface with synthetic evidence. Use `restricted gpu queue` for
  the same operations as `batch` with promotion and recovery disabled.
  These are symbolic fixtures.
* Use `stage cell slot generation evidence`, `release cell serial`, `rollback slot outcome`
  and `emergency outcome`. Evidence can be `ok`, `changed`, `writable`, `untrusted`,
  `rules` or `queue`. Outcomes can be `ok`, `timeout`, `cache` or `stream`.
* `raw` adds `commit slot cell serial outcome`, `quiesce outcome` (no `stream`)
  and `dispatch slot n lds`. Generations 0–3 stand for the test launch shapes.
  Add `no-rebind` for the per-target mocks. The default models a backend with
  a rebuild callback. `raw-copy` uses the same operations with the two copy
  images. A dispatch reports generation, block size, rounded threads and LDS.
* For managed traces use `promote cell serial expectedSequence outcome`,
  `begin owner`, `enqueue owner batch sequence slot n lds room`, `close owner batch sequence`,
  `finish owner batch sequence drained` and `recover idleAndInvalidated restored`.
  Promotion supplies symbolic successful reports for the indicated sequence.
  A packet reports generation and whether a clear is required.
* `copy` has generations 0 and 1. After the slot, supply `room` then the nine
  `plasm-replay copy` arguments instead of `n lds room`. A packet also reports
  rounded threads. For example, `v1 copy gfx1201 pm4 | begin 7 | enqueue 7 1 1 0 1 1028 1028 0 4112 8192 4112 1 1 1`
  yields a generation 0 packet with a pending clear and 512 rounded threads.

## Extend and review

### Model sources

Use plain imports of `Std` and project modules. Keep shared declarations in
`Plasm` namespaces and import only shared modules there. `HotSwap` modules may
also import `Plasm`. Use project-qualified names in `namespace` and `open`,
including `open Plasm.Trace in`. Refer to standard library names directly.
Reserve every declaration name component beginning with an underscore for
Lean, even in private declarations and escaped names. A local parameter
such as `(_count : Nat)` is fine.

[SourcePolicy.lean](../formal/SourcePolicy.lean) lists the accepted syntax.
These are useful forms for new models.

| Task | Supported forms include |
| --- | --- |
| Declare a model | Definitions, abbreviations, structures, inductives, plain sections, variables, instance arguments, theorems and examples. |
| Express a rule | Pattern matching, `if h : …`, `if let`, `where`, `let rec`, `¬`, `++`, shifts, bitwise operators, indexing and bounded quantifiers. |
| Prove an obligation | Term and tactic `have`, `calc`, `show`, `change`, `case`, `left`, `right`, `exists`, `induction`, `simp`, `omega` and `grind`. |

Structural and well-founded recursion work without editing the checker. Let
Lean infer termination or supply `termination_by` and `decreasing_by`. Recursive
types may derive `Repr` and `DecidableEq`. [Check.lean](../formal/Check.lean)
accepts a partial `f._unsafe_rec` only when it has no source range and `f` is
a safe definition with a source range, the same module, type and universe
parameters, and a structural or well-founded recursion record. A hand-written
helper or `partial def` fails. See the recursive tree and list examples in
[test_recursion](../tests/verification/test_audit.py).

Explicit instances must be global, default-priority `Decidable` instances
for predicates defined in the same module. The checker also handles generated
`SizeOf` instances. Declaration attributes, option commands, user syntax,
elaboration hooks, native proof shortcuts and diagnostic suppression are
outside the accepted language. Use local proof arguments such as
`simp [definition]`. Even an unused `simp` argument fails the build because
warnings are errors. Review additional forms and compiler extensions with
the checks and a fault test.

### Adding an obligation

1. Add a shared rule under `formal/Plasm` or a replacement-specific rule under
   `formal/hotswap/HotSwap`. Keep target parameters explicit. Use checked bounds
   before narrowing mathematical integers. For a state machine give each refusal
   an observable result, prove initialization and step preservation, and apply
   `Plasm.preserves` to arbitrary finite histories. Include successful executions.
2. Import the module through its library root. For each public theorem add
   a theorem with the same type and the suffix `_signature` in the same namespace
   in `Audit.lean`. Review the underlying definitions and every hypothesis.
3. Run `make prove`. A new or changed statement or dependency stops the
   check and prints a diff. Compare `formal/.lake/signatures.txt` and
   `formal/.lake/definitions.txt` with the reviewed build. These listings show
   fully resolved names, including implicit arguments and instances. The
   corresponding `.jsonl` files pair each name with the kernel representation
   used for its digest. Inspect changed definitions even if every theorem
   type still matches. Include only the reviewed changes from
   `formal/.lake/signatures.sha256` and `formal/.lake/definitions.sha256` in
   their counterparts under `formal/`. Run the check again.
4. Add a replay operation, an independent observation and a deliberate fault.
   Register new test modules in `test-replay`. For a GPU, compare the assembled
   table and Python row to the new target fixture, add both accepted and refused
   queue cases, and identify the emitted bytes and backend that were tested.
5. Keep an approved source tree outside the proposed checkout. Run
   `make check-formal FORMAL_REFERENCE=/path/to/reviewed/formal` to compare the
   entire formal directory except `.lake` before building. This excludes the
   Makefile, workflow and `tests/verification/`, which need their own review.
   Without a reference the suite runs the proposed tree's own checks. The
   pull-request job has no independent baseline. A protected evaluator must
   independently select and enforce the reference, test list, compiler and
   review policy in a clean environment. A candidate-controlled CI result
   cannot supply that authority.
