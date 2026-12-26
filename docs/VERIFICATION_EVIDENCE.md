# Coverage revision evidence

**Partial implementation coverage, 2026-12-26 UTC.** These are developer
observations for a specific source snapshot. A reviewer can check the inputs,
rebuild the programs and compare the hashes below. This record does not
authenticate the operator, device, measurements or results. It grants no
permission to promote a candidate. The [verification guide](VERIFICATION.md)
describes the contracts and [qualification guide](QUALIFICATION.md) lists
the remaining device and recovery requirements.

## Source and build checks

The source tree before refreshing this record was `684434f88c227ffc250011303b8d11a42b2cb2f1`.
The following command includes the mode, object type, object ID and path
for every tracked file except this record itself. Use a clean checkout of
the recorded revision in a SHA-1 Git repository with GNU grep. A change anywhere else
makes this a historical record.

```sh
git ls-tree -rz HEAD |
  LC_ALL=C grep -zvE '^100644 blob [0-9a-f]{40}[[:blank:]]docs/VERIFICATION_EVIDENCE[.]md$' | sha256sum
# 012245883ebe081d8d4c45ecd5e800e1309d1912095bcc9397aaf4947d6d92e2  -
```

The local checks for this revision use Lean 4.35.0, NASM 3.01, GNU ld
2.42 and AMD LLVM 22. For the matrix the additional tools are GCC 14
and LLVM 24. The [workflow](../.github/workflows/formal.yml) has
separate dependencies. Its proposed DSV4.1 jobs use the LLVM 23.1.8
assembler for H32. A local run cannot certify a hosted result.

The source snapshot passed `make check-formal` and `make test-cpu`
with optional skips in the CPU suite. Lean checked 2,704 declarations,
161 public signatures and 693 dependencies. The suite ran 166 comparison
tests and six audits. The 13 new signatures and 25 new dependency
pins preserve all pins from 2ebcc717. Relative to the original
a5a1c478, `HotSwap.compatible` changed to reject nonzero LDS on the
direct gfx1250 path. These are developer checks of a candidate-controlled
reference. See [the guide](VERIFICATION.md) for the trusted inputs.

Three other clean exports passed the standard, strict gfx1250 and
translation builds. The output inventories contain 3,347, 541
and 2,958 files ending in `.bin` or `.EFI` respectively. The groups
overlap. The earlier [matrix driver](../toolchain/verify/matrix.py)
results at 2ebcc717 recorded 4,030 standard, 566 strict, 1,745
translation and configuration, and 181 DSV4.1 outputs under different
counting rules. These counts do not establish that all build options
or callers were checked.

## What changed since 2ebcc717

* The M2 producer checks ring placement before numbering an engine
  fence. A CPU reconstruction reproduced reversed identifiers when
  only 33 words were free. The previous engine returned with eight
  fence words unread. The corrected producer waited for its own
  identifier. The comparison covers six paths with simulated progress.
* The four Qwen4 EFI variants now separate GPU code from writable
  data in the initial compute tree. Replay checks every leaf in
  groups. Standard prefill, draft, KV-only and four-token verification
  require ordered batches of 1,157, 45, 38 and 1,162 dispatches
  respectively. The sole producer checks their order across drains
  and requires strictly increasing completion IDs within a step.
  One CPU fixture runs the prompt and decode loops
  through the M2 ring. All 12 continuing histories and eight loss
  histories agreed with the drain replay. Seven missing calls and
  eight faulty entries or completions were rejected. The host substitutes inputs,
  kernel metadata, completion and output. The engine uses its direct
  queue. No replacement is authorized or performed by that fixture.
* Two control drains followed by two owner calls preserve a reported
  loss until the first owner call. The simulation checks both gfx1201
  backends, including the four additional Linux fences.
* The standard firmware checks token and position bounds, takes a
  snapshot of returned IDs and selects the next checkpoint after
  the required KV update. In 288 controlled cases, the host loop
  agreed with the model for slot and position. A failed final KV update
  left the old slot selected in the fixture. Another 85 cases compare
  draft output and advancement against the model. For a continuing
  step the host prints drafts after slot selection. A terminal prefix
  can still be printed without advancing. These checks assume the
  device supplied truthful and complete results.
* The separate scheduled controller compares every submission with
  its supplied plan. It requires a trusted issuer for that plan.
  Production promotion and recovery remain disabled.
* New serving symbols make pin and retain refusal visible at the
  interface. Restore handles now carry a renewal epoch within one
  initialized engine. The linked Muse and Ergo frame checks exercise
  direct calls in selected configurations. Caller discipline, actual
  last use and other configurations need independent verification.
* Wave64 tests cover the completion counter rollover, ring room and
  Qwen4 decode mirror waits. Host poll bounds assume returning loads
  and calls. They cannot establish device progress or quiescence.
* Further sampled waits cover gfx1030 and gfx1201 PM4 completion,
  multi-device gfx1201 PM4 and both gfx1250 AQL queues. Of 161 clock
  tests, 154 compare with Lean. Seven accelerate the poll counters.
* The frame checker rejects selected scalar writes into saved registers.
  The tests also exercise an early Wave64 completion, firmware transfers,
  the ring save and input, exit and artifact checks in the matrix driver.

* The [DSV4.1 offload comparison](VERIFICATION.md#offload-regeneration)
  keeps trial output separate. In two clean compiler invocations,
  the first mismatch was at byte 45. The tracked descriptor and code
  assembled to 1,144 bytes. ROCm 7.2 produced 1,024 bytes. The deployed
  files stayed unchanged. Twelve controls caught changes to the trial,
  comparison and pinned inputs. Reproduction and device equivalence
  remain open.

### Earlier failures

At 24c2fda7 the DSV4.1 HTTP cancellation test counted 284 tokens
over five streams if the client closed too late. A three-millisecond
delay reproduced it. The change at 2ebcc717 waits for the client to
receive a batch and close the final stream before running another step.
All 14 tested delay settings and 30 repetitions over three read budgets
passed. An incorrect acknowledgment and disabled cancellation failed.
Production HTTP handling and the threshold were unchanged.

A reviewer reproduced four fake GPU log overflows in 810 HTTP
test runs on a single CPU. The server could exceed the 262,144-entry
test log when it needed more steps. The test now reuses the log between
synchronous polls. The sanitizer test uses 16,384 entries to exercise
that reuse. A parent-death signal protects against a blocked child if
the test server aborts. The production server and cancellation
thresholds are unchanged.

A separate single-CPU run failed the initial burst assertion. Only
one request waited. A client write can finish before a server has
processed all connections. The test now lets the HTTP front accept
the 18 requests before running the first simulated engine iteration.
The assertion still requires at least two queued requests. In my
single-CPU runs, the earlier binary overflowed three times in 810
runs and the corrected test passed 810 of 810. Each run used one
of three read budgets. Delaying the last request by 180 milliseconds
exposed the burst race in all six controls. All nine corresponding
tests with the first step held passed.

A later local Ubuntu 24.04 CPU rehearsal at 2ebcc717 terminated with
status 143 during `test_http_write_stall`. The cause remains unknown.
Three isolated runs and a clean CPU and DSV4.1 rerun passed. That
rehearsal used cached, digest-checked inputs. The HTTP stall test now
has a separate timeout.

A reviewer also observed an intermittent CPU failure on 2ebcc717.
A traversal took 10.02 times as long for four times as many spans.
An immediate rerun passed. The revised test measures the Python work
of the traversal separately from rendering. It rejected an added
nested scan and gave identical counts in 12 runs. The rendering
time checks still depend on the host.

## Firmware builds

All seven images changed since 2ebcc717. The [EFI checks](../toolchain/verify/efi_stack.py)
use separate assemblies and byte comparisons for the symbol maps.
They cannot establish physical boot or GPU execution. The files in
`baremetal/build/` from `make verify-baremetal` matched those from
the standard export.

```text
1e1964fd17500075d349239a3c2e54f07b538e7a057c621f8589f860c2a3ebc7  BOOTX64.EFI
7f7798b2448674f755afe1648131b446bcdb24f752c058d9fe787300e6d14c64  BOOTX64_HOTSWAP.EFI
b5d6b52bb911fd93af93249f989c49d47eeb7fcb30070aebddb92501a822bfa0  BOOTX64_MANAGED.EFI
d4c6cb4eddb1ffd541aeb11d3b311da0f71ac563010f003d0243b3bc0c8c3c90  BOOTX64_QWEN4.EFI
5322506af2ea43a89e58c68cc7fdb6809a4a6f64df2fecab384261101ba9fb92  BOOTX64_QWEN4_DFLASH2.EFI
d512d2034c7d96a664a9d3fc87265766519fa06dcd038c45e0436bebed27fead  BOOTX64_QWEN4_EXL3_INT8.EFI
63d50727acdab7872030411bf161cf6ab0a862c9b62f0e3d85dfe54df70255cb  BOOTX64_QWEN4_EXL3_INT8_B16.EFI
```

## Linux programs

The following builds do not require device access. Use the AMD tools
and the P1 prerequisites from the verification guide. The two smoke
directories for gfx1201 and gfx1250 also build `kfd_mgpu_smoke`.
The manifest names correspond to files under each test's `build/`
directory. The `smoke` rows use `kfd_smoke` except on gfx1100 and
gfx1151, where they use `p1_smoke`. The `mgpu` rows use `kfd_mgpu_smoke`.
The `hotswap` row uses `kfd_hotswap_test`. The two managed copy
programs use their file names.

```sh
for a in 90a 942 950 1030 1201 1250
do
    make -C "arch/gfx$a/tests/smoke" all
done
bash arch/gfx1100/tests/p1/build.sh
bash arch/gfx1151/tests/p1/build.sh
make -C arch/gfx1201/tests/hotswap all verify managed-copy
```

```text
84b8bbdbf9a1ee70287affefeac0ee040495ce517f73850501564005628aa456  hotswap
0c5a2931013b342dd871269da5b1de3adc339b721e7b1d7c543713409fc15f89  managed_copy
7fea87a13e98ad65cd871f5b551e247ecc0132df26adb07663eb5068dbf30f78  managed_copy_vram
c4f7abfed6de0d0213a408aa37c094f2423551072ad59f2df88d61b4d2085a68  mgpu1201
f0257dd19775edc71836a98d04a3ad0e51140a0f18be3e752a3a62db47e96772  mgpu1250
5304477b6a961949dc99ff06d3ec04ebda01f192285d3f823aa3be54f5fef106  smoke1030
1f490d94a1a82a15910f52dccdcb99376aae03ffa8f238e66b5e4a7c41003d1a  smoke1100
44441b46e681a1c55fa2a3ee9bcfcb60c386a66f6546fa9ec8d6ee68210adffb  smoke1151
1edc0f611b0bbf34a3d03155331bcb6c753ade2f5168e77dcc8f459727f2fad7  smoke1201
ac4eeb3dd0de7a72d02e9704a62cb7193c22fac6ba3a20901d31fdf32895b80c  smoke1250
88b0a857557b87e8a93ab7f426c1edfc6529ca9fdaa750a84cc5533baf7090e3  smoke90a
eb00d908a805a3691a1138de9974abc6a76bb782d883f36572e2736d1b5ba988  smoke942
a9e182878a42d08838f250a04002b551720bd80822f5e098dba05e9c2f373c9a  smoke950
```

## What ran

Seven of the 13 programs changed from 2ebcc717. The six changed
programs for gfx1030 and gfx1201 ran on dedicated Linux allocations
on 2026-12-26 UTC. I built them from tree
`f78a51f7ce2c60d9a07bbe783c0ea852bc2bc294`. The preflight
of the source snapshot above reproduced the same binaries. The
seventh change is the untested gfx1250 multi-device program.
The two-, three- and four-card gfx1201 observations on the previous
binary are historical. No multi-device live replacement was tested.

The Wave64 smoke observations used programs from tree
`febec9141b0a7abbe007007a727eeb71a0fc8cb1`. The three Wave64
and two gfx11 smoke programs still have identical hashes.
A smoke pass does not run Qwen4 or GLM. In particular, 200
enqueues cannot fill a 4,194,304-packet Wave64 ring.

On gfx1250, direct PM4 refuses nonzero LDS and grouped AQL replay
requires room for each full recording. The multi-device AQL writer
checks the device index, group memory and cluster counts before
advancing a producer. Physical gfx1250 trials are deferred. Neither
program has run on that target.

Each Linux run used a dedicated GPU allocation. The harness checked
file digests, KFD target, device count and PCI ID before executing the
programs. Requests without an allocation or the expected PCI ID
contributed no observations.

| Target and device | Observed result |
| --- | --- |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, small BAR | 256 lanes, 277 GTT checks with zero failures and both managed golden copies with GTT code. No VRAM run. |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, large BAR | 256 lanes, 277 checks each in GTT and VRAM with zero failures. Both managed golden copies passed in each code placement. |
| gfx1201, Radeon RX 9070 XT, PCI `0x7550` | Alternate allocation. 256 lanes, 277 raw checks per placement in GTT and VRAM and managed golden copies with GTT code. |
| gfx1201, eight Radeon AI Pro R9700S devices, PCI `0x7551` | Multi-device smoke passed all 56 directed peer pairs. A single-device test passed 256 lanes, both raw placements and both managed golden code placements. |
| gfx1100, Radeon RX 7900 XTX and gfx1151, Radeon 8050S | P1 queue, 256 words, 20,000 dependent dispatches and GPU read-modify-write at 4 GiB minus 8 KiB. |
| gfx1030, Radeon PRO V620 | 256 of 256 lanes. |
| gfx90a, Instinct MI210, gfx942, Instinct MI300X and gfx950, AMD Instinct MI355 OAM (device ID 30112) | Each completed a barrier, 16,384 lanes and 200 enqueues followed by sync. |
| gfx1250 | Both smoke programs built. No device execution. |

These two rows identify the smoke receipts in the developer records.
The current gfx950 result is distinct from the prior MI350 OAM smoke
receipt, which used an older binary. Both reported device ID 30112.
A marketing name or device ID alone does not identify a board.

| Smoke log | Product field | Marketing field | Log SHA-256 |
| --- | --- | --- | --- |
| `gfx950.log` | AMD Instinct MI355 OAM | AMD Instinct MI350X | `e642ef90b22fa3f0fde206eb5ee3a3418ccc4421dc3e7f4d67d24fff32d13dcf` |
| `gfx1030.log` | AMD INSTINCT V620 | AMD Radeon Pro V620 | `7f6f325f9a60b1137fad0d6a288c028ba881b90e891da47922b262e3c4600248` |

On the eight-card allocation, each R9700S reported 34,208,743,424
CPU-visible VRAM bytes. The multi-device smoke used the argument `8`.
It wrote peer buffers and checked the owner's results. This exercise does
not establish multi-device live replacement.

Both gfx11 P1 tests passed before and after the failure path changed.
Compared with the previous builds, all 81 byte differences per binary
lie in `fail` between file offsets 0x1000 and 0x105b inclusive. The
entry address, success path, runtime and kernels are unchanged.

Two trials on a different RX 9070 XT allocation timed out before
either replacement program ran. Both used an older smoke binary
(`d36141b3a093b161aacf7771c54149f0f60ceef94db4946844f66290be95f334`).
The old banner said AQL although [the first dispatch](../arch/gfx1201/runtime/kfd.asm)
used direct PM4. At stage 3, the observed read index was 0, the host
write index was 73 and the signal was 0 instead of 1. No progress
was visible at that observation point. The revised binary passed on
the alternate allocation. The cause and recovery remain unknown.

The gfx1201 hot-swap fixture ran with `200 ro`. It checked replacement,
rejection and rollback using test kernels. The separate managed path
executed the resident golden copy for 73,728 and 1,028 words. It checked
all output words and preserved source and guard regions. The large-BAR
R9700 reported 32,061,259,776 of 32,061,259,776 VRAM bytes CPU-visible
and a mapped HDP flush page. The managed clients use read-only code in
GTT or CPU-visible VRAM. Their data buffers stay in GTT. Neither test
demonstrates authorized production promotion or recovery after device loss.

A separate diagnostic outside the 13-program manifest exercised the
actual Qwen4 `k_copy_f32` kernel, a variant with one added
`s_nop 0`, and the original after slot rollback and release. The runtime and kernel came
from tree `210c24f3b62d3211f1b56823ca9a890317af3c3b`. On R9700
each of three code placements passed nine copies, with 73,728, 1,024
and 1,028 words at each epoch. The diagnostic checked packet contents,
code addresses, output, source and guards. The initial attempt expected
a cache hit after sync. The successful checks require all 31 dwords
because sync clears the host register cache. The two images compute
the same values. These observations cannot identify which instructions
the GPU fetched, qualify cache invalidation, or prove inference parity.

A separate AMD Instinct MI355 OAM experiment (device ID 30112) used
the gfx950 assembly `ktest` runner with the new deadlines. The device
reported the marketing name AMD Instinct MI350X. I reran the four
launches after the program changed. The input used 4,133 values including
ties and a short final group for top-k, a top-16 merge, a 2,048-element
alternating-sign row for RMS normalization and quantization, and a cyclic
selector starting at token 13. The CPU comparison checked indices, values,
quantization, eight tokens, pointer relocation and all non-output bytes
including guards in the 104,768-byte returned image. Normalization and
scales used a relative tolerance of 0.000002. These finite examples do
not establish general arithmetic or wait correctness.

```text
3267fde0b5ed713101e94fd653d0f221442df5dd029e77b1dfc66c60b96df9b5  ktest
10e8f3e51ad8098b923d0fca33b1f78bc98ae9d39924689a9f8193e80fe9e0dd  dispatch.bin
```

The Linux runs provide no evidence of physical firmware boot, general
visibility, containment, time bounds, whole-model parity, checkpoint
restoration or service continuity. No hardware result resolves the
gfx1250 LDS discrepancy. No trusted issuer supplied publication evidence.
