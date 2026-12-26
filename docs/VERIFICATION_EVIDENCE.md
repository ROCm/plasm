# Coverage revision evidence

**Partial implementation coverage, 2026-12-26 UTC.** These are developer
observations for a specific source snapshot. A reviewer can check the inputs,
rebuild the programs and compare the hashes below. This record does not
authenticate the operator, device, measurements or results. It grants no
permission to promote a candidate. The [verification guide](VERIFICATION.md)
describes the contracts and [qualification guide](QUALIFICATION.md) lists
the remaining device and recovery requirements.

## Source and build checks

The source tree before refreshing this record was `d573c0b75b6cfe66c6221849ffb6bd719a7c8170`.
The following command includes the mode, object type, object ID and path
for every tracked file except this record itself. Use a clean checkout of
the recorded revision in a SHA-1 Git repository with GNU grep. A change anywhere else
makes this a historical record.

```sh
git ls-tree -rz HEAD |
  LC_ALL=C grep -zvE '^100644 blob [0-9a-f]{40}[[:blank:]]docs/VERIFICATION_EVIDENCE[.]md$' | sha256sum
# 94d3005bb35a372b292ee4cb9025f2e78cbd2802c8b0e8da4d12ecfc40a85b4d  -
```

The local checks for this revision use Lean 4.35.0, NASM 3.01, GNU ld
2.42 and AMD LLVM 22. For the matrix the additional tools are GCC 14
and LLVM 24. The [workflow](../.github/workflows/formal.yml) has
separate dependencies. Its proposed DSV4.1 jobs use the LLVM 23.1.8
assembler for H32. A local run cannot certify a hosted result.

The formal inventory has 148 public signatures and 668 statement
dependencies. Since 8eb76db5 this adds six statements and
18 dependencies without changing any existing pins. The [guide](VERIFICATION.md)
describes the kernel and compiler checks, comparison tests and limits.
On the first preflight tree
`e81f5bd7647fda7418024fa8be964d3b1bbc12c4`,
`make check-formal` checked 2,587 declarations, 140 comparisons and
six audit tests. Two synthetic ABI fixtures exercise five previously
unguarded checker branches. Removing each branch separately caused
its test to fail.

In a clean local trial the [matrix driver](../toolchain/verify/matrix.py)
recorded 4,030 standard outputs, 566 strict outputs, 1,745 translation
and configuration outputs and 181 DSV4.1 outputs. These are file counts
within each group. They can include the same kernel on multiple paths.
The standard build ran 109 process entry checks across 89 object paths.
Some paths are reused for distinct configurations. These checks do not
establish stack discipline in every linked routine. The linked Muse
serving example in the guide is one known exception.

A separate local Ubuntu 24.04 rehearsal on an earlier draft passed
the available CPU cases with optional skips and the DSV4.1 host suite.
The initial setup needed the linker's XML library, HIP headers and
the system C++ alternative. I checked 470 selected files against the
pinned ROCm layer. The rehearsal used cached, digest-checked inputs.

The [EFI checks](../toolchain/verify/efi_stack.py) use symbol maps
from separate assemblies with byte comparisons. Two replacement images
have changed since 8eb76db5. In the three builds with Qwen4 tap
copies, moving a pad, loading the wrong saved destination or changing
a source offset escaped the earlier stack checks. All 65 such edits
failed the revised checks. These checks cannot establish the contents of
incoming pointers, physical boot or accelerator behavior.

For the firmware scratch registers I also tested a swap of the
two restores in the console printer on each image. All seven edits
failed, as did changing the destination at each of 35 intentional
register transfers across the images. Stack checks also cover the
EXL3 dense argument reads on both Linux ports.

The first commit, 24c2fda7, also exposed a scheduling race in the
DSV4.1 HTTP cancellation test. It counted 284 tokens over five streams
when the client closed too late. A three-millisecond delay reproduced
the count. The host test now waits for the client to receive a batch
and close the final stream before running another step. All 14 tested
delay settings and 30 repetitions over three read budgets passed. An
incorrect acknowledgment and disabled cancellation each failed.
The token threshold and production HTTP code are unchanged.

The only change in the source snapshot at the top of this record
since that first commit is the HTTP test. Separate exports of it passed
the standard, strict and real-input builds. The program and firmware
digests in this document are unchanged.

The seven EFI files in `baremetal/build/` after `make verify-baremetal`
had these digests.

```text
24a5002531c8d1a381d2c128b81b7ba9e5d9b06265f0f669c33207b5f1f45ebe  BOOTX64.EFI
27ac1085af97d76b7f38e4f08c7ce61cac7c22c1ba5be5417d39cb639f3e7ede  BOOTX64_HOTSWAP.EFI
7e87d34930ce31192ce2dd010ecac83ecbe3dd9cdbd422bba095a4ade8c72e7c  BOOTX64_MANAGED.EFI
3aed1ea63251e3227ef54bdf5bc8d3288aeae98658f8a69c96b33b4e4a2d9efb  BOOTX64_QWEN4.EFI
9ed9a188efea28d5cd3fa794436d74fafb8aa3ebec32e367cc06742a79be86bd  BOOTX64_QWEN4_DFLASH2.EFI
cb2856d00b65b5bb5b4df6fcc866d466db0681f44f3b178bafe9dbc62611435e  BOOTX64_QWEN4_EXL3_INT8.EFI
8c3bfe7de99b79d9771d7b0e484bc71c8b4ebbfbbe2fc736207295bc17d77ecb  BOOTX64_QWEN4_EXL3_INT8_B16.EFI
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
f363ec00a5523c0302777a3a048368dd7fd84fce945f5ee8c3c20ebf39988ac4  hotswap
48a5b4ff2b99d12b1722a8a4b821a1f6dec72e3cdba8e7a83098c2e339fe977f  managed_copy
3c031bc96b86bbc83662ffbfdac38ddb7cdb4a91349ff9327782744a129aa8e9  managed_copy_vram
bdbd2d9a55918ef6b450798cbf6e2bb4961c508f2ee5c33fbfe30262299c9420  mgpu1201
940ef5d8ed498731ee1ee42ca8224b1cad50c225fc5ff3da5b428a2173d1f1d8  mgpu1250
ffe63266934079c594a32441dbb34a36a6f4b82e9b666a14f0eb757bc7915610  smoke1030
1f490d94a1a82a15910f52dccdcb99376aae03ffa8f238e66b5e4a7c41003d1a  smoke1100
44441b46e681a1c55fa2a3ee9bcfcb60c386a66f6546fa9ec8d6ee68210adffb  smoke1151
eb46e3a3fedbb14a57dbea9f2453e4538d27e411efe4c79dbbee5b4f6b8cf189  smoke1201
ac4eeb3dd0de7a72d02e9704a62cb7193c22fac6ba3a20901d31fdf32895b80c  smoke1250
88b0a857557b87e8a93ab7f426c1edfc6529ca9fdaa750a84cc5533baf7090e3  smoke90a
eb00d908a805a3691a1138de9974abc6a76bb782d883f36572e2736d1b5ba988  smoke942
a9e182878a42d08838f250a04002b551720bd80822f5e098dba05e9c2f373c9a  smoke950
```

## What ran

The Wave64 smoke observations below use the elapsed-deadline programs
from tree `febec9141b0a7abbe007007a727eeb71a0fc8cb1`. The three
gfx1201 replacement programs were built from tree
`ddb76d3ab0eafe3a39568d5a0b9f38f1671a3ea4` with the revised rule
identity. These six changed binaries ran on dedicated Linux devices
on 2026-12-26 UTC. I rebuilt all 13 programs from the source snapshot
above and compared hashes. The other seven builds, including the two
untested gfx1250 programs, matched the previous revision. Observations
for unchanged programs carry over by byte identity. The previous
replacement results for the RX 9070 XT and R9700S use other binaries
and do not carry over. A smoke pass does not run Qwen4 or GLM.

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
| gfx1201, Radeon RX 9070 XT, PCI `0x7550` | 256 lanes. |
| gfx1201, two, three and four R9700s | The multi-device smoke passed on each allocation. |
| gfx1201, eight Radeon AI Pro R9700S devices, PCI `0x7551` | Multi-device smoke passed all 56 directed peer pairs. |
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
| `gfx1030.log` | AMD INSTINCT V620 | AMD Radeon Pro V620 | `6ee596f565c67fa645f0899522b0334803c5ea23388e106209507f7c997fe0d3` |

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
