# Qualifying a Plasm replacement

**No current managed image can promote a candidate on a device.**
The raw Linux test has switched known fixtures with different outputs.
The corresponding firmware trace used a simulated GPU. The managed
images can test the golden path and refusal. The hosted tests can
exercise promotion with synthetic records.
None supplies evidence from a protected evaluator. This procedure describes
the additional work needed for a qualified trial under the
[self-evolution proposal](SELF_EVOLUTION_RFC.md).

The work below is [deferred to follow-up PRs](VERIFICATION.md#scope-and-follow-up-prs).
It covers production live promotion and recovery outside synthetic tests
and a supervisor able to select non-golden images (D1), end-to-end managed
Qwen4 inference (D2), Gates 2–4 and protected evaluation and signing (D3),
and checkpoint capture, restoration, service resumption and physical
gfx1201 and gfx1250 bare-metal GPU qualification (D4). The checklist
describes a future device trial. Passing the host suite does not authorize
that trial.

## Identify the exact configuration

Start with a dedicated gfx1201 R9700. Use a separately authorized test
board for physical boot, reset and device fault experiments. Establish
an independent console, known-good boot image and a recovery route before
changing device state. A Linux allocation alone is insufficient for these
experiments.

Record the commit and tree, build flags, tool versions, rule-set identity,
artifact digests and all expected checks. Include actual loaded bytes,
descriptor and launch resources, queue and backend, device marketing name,
PCI IDs and revision, firmware, driver when applicable, BAR size, memory
placement, model, workload and policy. Compare each observed artifact
with the approved reference. Repeat for every applicable configuration.
In particular, record GTT and CPU-visible VRAM separately. If the BAR is
too small, record the VRAM path as untested. A gfx1201 target ID alone
cannot distinguish an R9700 from a 9070 XT.

Use the [host checks and target table](VERIFICATION.md) first. Preserve
the test inventory, exit codes, raw outputs, independent observations and
the first mismatch on failure. An empty inventory, missing test, placeholder
object, stale digest, unsupported instruction or unexplained decoder
disagreement leaves the affected claim open. A change to a shared generator
or input requires retesting its consumers.

## Check gfx1250 direct PM4 LDS before use

Only zero LDS is supported on direct gfx1250 PM4. The Linux writer
rejects nonzero fixed or requested LDS. The packer, static gate, receipt
issuer and loader refuse a nonzero static size or dynamic maximum.
Only gfx1201 has a device hot-swap backend. The existing gfx1250 PM4
smoke program requests zero bytes. The nominal table uses 2,048-byte units. One compiler reports 1,024-byte units, which would
make some allocations too small. Before changing admission, qualify an
instrumented test writer on a dedicated, recoverable gfx1250 setup. Check requests below, at and above 1,024 and 2,048 bytes,
at successive unit boundaries and at the supported maximum. Capture
the emitted register value and independently observe the actual allocation
and isolation between concurrent workgroups. Include guard checks at
the ends of each allocation, a zero request and rejection above the limit.
Compare fresh and cached descriptors. Preserve the device revision and
results. Neither a successful dispatch alone nor an AQL byte count
resolves the PM4 encoding.

## Exercise the implementation

1. On Linux, run the [raw fixture and managed copy](VERIFICATION.md#device-checks).
   Check actual program address, launch registers, queue position, completion,
   source, destination, canaries and generation. Include multiple wraps,
   full queues, delayed reads and stale cache controls. Observe the first
   fetch after each change. Run each supported queue separately.
2. On the board, cold boot each applicable image using its approved boot
   procedure. Capture the memory map, last successful handoff, CPU protection
   registers, actual translations, GPUVM roots and initial permissions.
   Confirm the device identity, firmware load and successful smoke dispatch.
   Require an identifiable result for the operation under test, even when
   the machine powers off cleanly. Repeat invalidation and permission checks
   during installation. Check every route to code and control data, including
   system apertures, DMA and aliases outside the compute tree.
3. Establish an isolated trial address space before running any untrusted
   code. Allow access only to reviewed code, necessary inputs and disposable
   scratch. Observe attempted writes to protected pages and fetches from
   data in controlled fault fixtures. Verify that no live weights, KV,
   other requests, evaluator state or queue control can be touched. A
   modeled refusal alone cannot demonstrate this property.
4. Exercise every applicable writer under one admission owner. Hold old
   work in flight during a change. Check the old generation completes with
   its old resources and no cell is reused early. Test cancellation, lost
   dispatch, timeout, emergency selection, rebind failure and stale handles.
   Require failed batches to stay failed. Verify consumption of old tokens
   and rejection across sessions. An immutable prefix, borrowed page or
   outstanding copy must remain valid until its last actual use.

## Stop and recover

Stop admission on an unexplained mismatch, missing acknowledgment, expired
deadline, lost reader, failed drain, containment breach or unknown status.
Record which later checks were unrun. Keep borrowed memory pinned. A fence
counter, queue discard or golden pointer change by itself cannot demonstrate
quiescence. The independent operator must establish idle or use the approved
reset procedure, re-establish mappings, rebuild affected streams, invalidate
caches and restore a known-good checkpoint including serving state. Check
the restored state and the next golden step against the reference before
resuming. Without that evidence keep the device out of service. A claimed
restoration bit does not perform this recovery. The default managed
controller refuses recovery and leaves the session stopped even after
a successful emergency drain. It has no checkpoint service. Use only a
fresh context for any subsequent authorized trial.

## Conditions for a future promotion

The protected supervisor must own the reference, policy, tools, clocks,
test selection and evidence store separately from the submitted artifact
and its author. Authenticate the evaluator and reviewer and bind the
ordered reports to the exact session, configuration, slot, contract,
installation, serial, incumbent, sequence and policy. Preserve immutable
artifact bindings for the session-local IDs. Verify revocation and expiry
at use. Test substitutions, forged reports, changed inputs and replay
after consumption. The current controller cannot establish this provenance.

Require static admission, contained execution, numerical parity and
measured improvement in that order. Compare outputs and resulting state
with an immutable golden implementation and an independent reference.
Require exact discrete results and predeclared numerical tolerances for
other outputs. Include held-out workloads, boundaries and the complete
inference step. Measure warmed alternating runs against the current best
on the same device under a predeclared policy. Use trusted timestamps,
record noise and reject an inconclusive result. The model's positive
duration test requires a median at most 98% of the incumbent median.
That comparison alone cannot qualify performance.

Independent review of a source change, device qualification and permission
to publish are separate decisions. Preserve the scope and limitations of
each decision with its evidence.
