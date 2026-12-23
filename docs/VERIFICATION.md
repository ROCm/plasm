# Formal verification

**Run `make check-formal` for the minimum full check.** It checks the Lean 4
contracts and compares their executable predictions with CPU observations.
A change to a kernel, queue or allocator can use
the shared [Plasm library](../formal/Plasm/) on its own. The [HotSwap library](../formal/hotswap/HotSwap/)
adds image admission and publication. Both use the same toolchain, trace reader and
launch arithmetic. All of this runs on the development host. Assembly builds, drivers,
engines and firmware have no Lean dependency.

Lean checks the [public statements](../formal/Audit.lean) under their hypotheses.
The [comparisons](../tests/verification/) exercise specific
paths with assembled code or fixed specification cases. Some tests pin known
differences, including queue backpressure, direct PM4 grid division, gfx1250 LDS
encoding and finite serving counters. Those paths still need caller safeguards
or runtime changes. A pass does not qualify a device or authorize a replacement.

## Run the checks

Use x86-64 Linux. Install Elan and the exact release named in
[lean-toolchain](../formal/lean-toolchain). The Lake project uses the bundled standard
library and has no third-party packages. The proof checks use Python 3.10 or newer
(standard library), GNU make, Git and diffutils. Replay also uses binutils,
NASM 3.01 and LLVM 22 with the AMDGPU target. The tests link and execute
x86-64 code in a temporary directory.
Use a writable, executable `TMPDIR`. No GPU, weights or boot image are needed.

```sh
(cd formal && elan toolchain install "$(cat lean-toolchain)")
make check-formal
```

`LLVM` names the directory containing `llvm-mc` and `llvm-objdump`. It defaults to
`/opt/rocm/llvm/bin`. For the Ubuntu 26.04 packages use
`make check-formal LLVM=/usr/lib/llvm-22/bin`. The [workflow](../.github/workflows/formal.yml)
runs this CPU suite on pull requests. The existing `make verify` and `make test-cpu`
remain separate.

| Target | Checks |
| --- | --- |
| `prove`, `prove-hotswap` | Rebuild both libraries and both replay programs from checked sources, run kernel replay and audit the declarations and signatures. |
| `test-replay` | Run `prove` and all model and assembly comparisons. |
| `test-hotswap-replay` | Run `prove` and the hot-swap subset, including the hosted firmware and Linux simulations. |
| `test-formal-audit` | Run `prove` and exercise the audit against deliberate faults in a fresh copy. |
| `check-formal` | Run both `test-replay` and `test-formal-audit`. |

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
| gfx1250 | 32 | PM4 and AQL | 16 | 1,024 | 320 |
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
The following table covers separate comparisons with the ordinary queue writers.
Only gfx1201 has hosted Linux and firmware hot-swap backends in this suite.

| GPU and path | Packet observation | Reservation and behavior at the space limit |
| --- | --- | --- |
| gfx1201 firmware PM4 | Numbered writes, wrap NOP and a 10-dword fence | M2 charges actual size plus 32 dwords. On timeout the batch stays failed until the fence arrives and the owner resets it. |
| gfx1201 Linux PM4 | Workgroups, block size, LDS and Qwen4 copy calls | `kfd_ring_take` charges chunks of 64 dwords and keeps 128 for reclamation. With a 1,024-dword test ring it admits a dispatch at 831 unread words, refuses at 832 and still admits a fence. |
| gfx1250 PM4 | Workgroups, block size and LDS with the discrepancy below | Wrap padding only. No reservation against unread words. |
| gfx1151 PM4 | Workgroups, block size and LDS with queue setup bypassed | Wrap padding only. No reservation against unread words. |
| gfx1100 PM4 | Workgroups, block size and LDS with queue setup bypassed | Wrap padding only. No reservation against unread words. |
| gfx1030 PM4 | Workgroups, block size and LDS | Wrap padding only. No reservation against unread words. |
| gfx1250 multi-GPU AQL | Plain dispatch and LDS including the fixed minimum | Default headroom 16 slots. Bounded spin, then sticky fatal status and failed sync. |
| gfx950 AQL | Plain dispatch and caller-supplied LDS total | Headroom 64 slots. Waits for read progress without a local deadline. |
| gfx942 AQL | Plain dispatch and caller-supplied LDS total | Headroom 64 slots. Waits for read progress without a local deadline. |
| gfx90a AQL | Plain dispatch and caller-supplied LDS total | Headroom 64 slots. Waits for read progress without a local deadline. |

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
Other reclaim and retry schedules remain possible.

[The PM4 probe](../tests/verification/pm4.asm) supplies unrounded thread counts
to all five Linux writers. Each divides by block size and discards a partial
group. The direct contract requires a whole number of groups. Requests of 1,
513 and 1,025 LDS bytes distinguish rounding up from truncation. The no-overwrite
proof relies on reservation against a trusted consumer position. Padding alone
cannot establish that property.

**gfx1250 PM4 remains unqualified.** The direct
[runtime](../arch/gfx1250/runtime/kfd.asm) rounds LDS up in 512-byte units and
masks to nine bits. The contract uses 1,024-byte units. At 1,024, 65,024, 65,536
and 262,144 bytes the probe sees 2, 127, 128 and 0 where the contract requires
1, 64, 64 and 256. The test accepts only the complete known pattern or the
contract values across its samples. The AQL byte count is independent.

**AQL waiting differs from the model.** The model immediately refuses a
dispatch without room and latches loss. The Wave64 writers wait indefinitely
if the consumer stops. The gfx1250 writer has a default limit of 2²⁸ pauses.
[The AQL probe](../tests/verification/aql.asm) checks a one-dimensional packet
at wrap, including grid, block, descriptor, argument pointer and LDS bytes.
It checks that a writer with room avoids early publication. On gfx1250 it
exercises both reuse and refresh of the cached read index. At the headroom
limit, a test-only hook at `PAUSE` checks the untouched packet and producer,
the published position and the doorbell. After two waits it advances the
Wave64 consumer. For gfx1250 it verifies the original
spin count, shortens the loop to two waits, then checks that read progress
cannot clear the failure. This measures control flow without using wall time.

### Shared obligations

| Area in `formal/Plasm` | What Lean checks | Where the comparison stops |
| --- | --- | --- |
| `Words`, `Descriptor`, `Launch` | Bit-field round trips, preservation of unrelated bits, register allocation and accumulator bounds, rounding, overflow checks and unique workgroup and lane indices. | Register use comes from a listing or fixture. Instruction semantics and wait dependencies require separate checks. |
| `Engines` | Strided row bounds, unique partition coverage and the argument layout, exact byte coverage and disjoint accesses of `k_copy_f32`. | The tests inspect the decoded copy instructions, exercise caller excerpts and observe launch packets. Arithmetic performed by other kernels stays outside these proofs. |
| `Ring` | No overwrite of unread words, including padding, one outstanding fence, late arrival and failure latched until drain and report. With space for twice the fence budget, a reclaiming PM4 fence fits across histories before counter exhaustion. | See the queue table. Queue progress, deadlines, memory ordering, retirement before 64-bit wrap and truthful completion remain external. |
| `GpuVm`, `Boot` | Aligned disjoint 4 KiB and 2 MiB mappings, shared table charges, atomic capacity rejection, interior translation, boot handoff and versioned invalidation acknowledgments. | The standalone [page-table builder](../baremetal/drivers/amd_gfx12/amd_gpuvm.asm) is compared on writable mappings. `Boot` is model only. No comparison to EFI entry or the M2 boot page tables is claimed. Acknowledgments must be truthful. |
| `Serving` | Free-stack uniqueness and reference bounds, accepted token counts and page ceilings, exact prefix and window membership, delayed restore ownership, cancellation and stale IDs. | The allocator and restore paths run as assembled code. Prefix, speculative commit and the `Lease` composition are model only. Token identity, residency and copy completion are inputs. |
| `Factory/Decision` | Four passing reports in order on the same subject, expiry, revocation, independent authorization and the exact 2% duration threshold. | Model only. A controller supplies authenticated records, clock, identities, qualifications and measurements. The model performs no authentication, timing or signing. |

For a restore, the first refused copy leaves the plan with the caller. After any
copy has queued, the engine owns the plan through the last completion. `Lease`
projects onto one arbitrary owned page. An accepted start transfers one existing
reference. Other owners may release only their own references. A new owner such
as the radix tree must acquire its reference before the restore lets go.
[test_serving.py](../tests/verification/test_serving.py) drives both the full and
sliding-window pools, delays copies, applies pressure and reuses a slot. A
disposable change that releases on cancellation must fail at the first premature
allocation.

**Restore lifetime.** [kv_offload.asm](../serving/kv_offload.asm) cycles through
generations 1–32,767. The test observes the first ID again after 32,767 further
admissions to that slot. The model refuses further admissions in that session.
Real callers must drop stale IDs before reuse or enforce session retirement.

**Page references.** The model and [paged_kv.asm](../serving/paged_kv.asm)
agree on the last legal retain from 65,534 to 65,535. The next one is refused
by the model. In a disposable pool the assembly wraps to zero. Callers must
prevent that overflow. The test also accepts a future implementation that
leaves the full count intact.

## From an engine call to a batch

The [copy contract](../formal/Plasm/Engines/Copy.lean) requires matching positive
word counts divisible by four, readable and writable disjoint spans, 16-byte
alignment, sufficient extents and ordering before the next reader. It bounds the
32-bit byte offset and both 64-bit addresses before narrowing. The destination,
source and count start at bytes 0, 8 and 16 of a 24-byte argument block. The
remaining four bytes are zero in the packing example.

**Choose the launch rule by entry point.** `hs_enqueue` rounds the active thread
count up to a whole workgroup. The direct [Linux callers](../arch/gfx1201/engines/qwen4/main.asm)
pass `N / 4` threads to `kfd_enqueue`, which truncates the division by 256.
The [firmware callers](../baremetal/drivers/amd_gfx12/amd_qwen4.inc) pass
`N >> 10` workgroups directly. Both direct paths require a positive multiple
of 1,024 words. The model refuses other sizes at `direct-copy`. The writers
themselves do not enforce this precondition.

| Words | Active threads | Rounded groups | Observed direct Linux groups | Words outside the direct dispatch |
| ---: | ---: | ---: | ---: | ---: |
| 4 | 1 | 1 | 0 | 4 |
| 1,020 | 255 | 1 | 0 | 1,020 |
| 1,024 | 256 | 1 | 1 | 0 |
| 1,028 | 257 | 2 | 1 | 4 |
| 2,052 | 513 | 3 | 2 | 4 |
| 73,728 | 18,432 | 72 | 72 | 0 |

[test_assembly.py](../tests/verification/test_assembly.py) checks the decoded
[copy kernel](../arch/gfx1201/engines/qwen4/kernels/k_copy_f32.asm) and measures
the direct packet with an unrounded input. The last column follows from its
four-word lane mapping and mask. The test also assembles count and launch
excerpts from the four firmware sites and the eleven Linux sites, including
both barriers, the manual batched save and the three calls to `cb_copy_gpu_f32`.
It exercises Linux draft lengths 3, 4 and 5. The captured Linux grid goes through
the packet writer. All current sites in these two sources supply whole groups.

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
and group size 256. Its batch results and cache-clear flags are model-only
expectations. There is no claim of device execution or improvement.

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
The assembly increments a 64-bit counter. A session must retire before wrap.
Displaced storage remains unavailable until idle and invalidation are established.
A failed stream rebuild can report `rebind` and still retire cells if both
operations succeeded. Repeating an emergency while the immutable table is
already published skips the rebuild. A scheduled `stream` fault then has no
effect. A backend without a rebuild callback skips that fault on every path.
Cell handles include session and installation serial. The current assembly ABI
returns an address. The tests compare the shared transitions using the intended
addresses. Serial rejection is a stronger model obligation. Seeded histories
exercise reinstallation, publication, dispatch, emergency and quiescence.
They compare status, sequence, table epoch, generations and cell states at
each step and check the mock counters for stale or overlapping operations
and premature reuse.

[Managed.lean](../formal/hotswap/HotSwap/Managed.lean) describes a proposed,
model-only engine interface. One owner opens a batch and captures a snapshot. The
[batch proofs](../formal/hotswap/HotSwap/BatchProofs.lean) relate every accepted
launch with that token to the record at opening, across arbitrary intervening events.
Ordinary changes are refused until explicit close and a completed finish. Success
requires a drain, at least one submission and no lost dispatches. A lost token
can never issue another packet or finish successfully. Emergency rollback revokes
the token. Either an emergency or a failed stream rebuild blocks new batches
until idle, invalidation and checkpoint restoration are reported. Each new
publication, emergency or successful recovery requires a fresh clear before
fetch. Only an accepted packet can discharge that obligation.
The caller must submit the entire intended step,
route all writers through admission and keep buffers pinned. The model cannot
infer a missing call from an engine that closes early.

The [decision rule](../formal/Plasm/Factory/Decision.lean) requires ordered
admission, contained trial, numerical parity and timing reports. The permit
must be current, independent of the author and bound to the exact installation,
configuration, slot, contract, incumbent, publication sequence and policy in
that session. A successful managed promotion consumes its permit even if the
winner later changes back. A trusted catalog binds symbolic image IDs to
immutable bytes and resource minima. A receipt alone gives no publication
authority.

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
| `pm4-grid gpu threads wg`, `aql-room capacity headroom written read` | Whole workgroups for a direct PM4 call, or the AQL single-slot room verdict. |
| `aql-packet gpu r2 n mul shr wg fixed requested` | Block size, rounded grid and maximum of fixed and requested LDS bytes. |
| `copy n argN dst dstSize src srcSize read write ordered` | Active threads, rounded workgroups, copied bytes. `copy-args` takes the same inputs and returns the packed integer. `direct-copy gpu` followed by those inputs requires whole workgroups. |
| `matrix base size rows stride bytes`, `partition count ranks index` | Row-span verdict or owning rank. |
| `pm4 capacity chunk reserve`, `aql capacity [headroom]` | `send size`, `read pos`, `fence size`, `arrive pos`, `finish`. Replies include written, read, marker, completed and lost. PM4 uses dwords, chunk 0 charges actual size. AQL uses slots with default headroom 64. |
| `vm capacity`, `boot` | VM uses `map va pa size system execute write` and `walk va`. Boot accepts `service`, `exit current`, `edit`, `ack version`, `dispatch`, `timeout`. |
| `pages capacity` | `alloc`, `retain id`, `release id` report free count and each reference count. Replay caps the pool at 256 pages. `pages 1 refs` initializes one page with a 16-bit count for boundary tests. |
| `restore` or `restore lastGeneration` | Start from an idle slot. `start queued refusedNext`, `complete id`, `cancel id`, `finish id` report generation, busy, pending and cancelled. |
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
  The latter two exercise the managed interface. These are symbolic fixtures.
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
