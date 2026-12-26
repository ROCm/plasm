# Coverage revision evidence

**Partial implementation coverage, 2026-12-26 UTC.** These are developer
observations for a specific source snapshot. A reviewer can check the inputs,
rebuild the programs and compare the hashes below. This record does not
authenticate the operator, device, measurements or results. It grants no
permission to promote a candidate. The [verification guide](VERIFICATION.md)
describes the contracts and [qualification guide](QUALIFICATION.md) lists
the remaining device and recovery requirements.

## Source and build checks

The source tree before adding this record was `c19611ca262a5d330f67f0e240fc117ded1218c5`.
The following command includes the mode, object type, object ID and path
for every tracked file except this record itself. Use a clean checkout of
the recorded revision in a SHA-1 Git repository with GNU grep. A change anywhere else
makes this a historical record.

```sh
git ls-tree -rz HEAD |
  LC_ALL=C grep -zvE '^100644 blob [0-9a-f]{40}[[:blank:]]docs/VERIFICATION_EVIDENCE[.]md$' | sha256sum
# cad7811bd9ec637a58ae5db4c262e2336e6b8575dfe09d346416e0deabbd9053  -
```

On separate clean exports, `make check-formal` checked 2,507 declarations,
142 public signatures, 650 dependencies of the statements, 128 comparison
tests and six audit tests. `make test-cpu` passed the available cases,
including 37 Linux and 19 firmware device-model scenarios. Optional Python
dependencies limited the client and tokenizer comparisons in that run.
A separate offline serving run with Transformers 4.57.6, tokenizers 0.22.2
and Python SDK 2.54.0 passed the 169 tool-call tests and 79 sanitizer
cases without a reported skip. It used local fixtures and no model weights.
On a preceding draft the real tokenizer took 1,132.1 ms for 4,000
messages, above the one-second limit. A fresh isolated repeat on that
draft took 724.4 ms with the same limit. The cause is unknown.
The standard `make verify` matrix passed for eight architectures, serving and EFI.
It ran 108 process-entry frame checks on 88 distinct object paths,
including checks on the source slots of reachable pops.
Two paths are reused in 11 gfx1151 placeholder link configurations. The
checks follow reachable calls inside each entry object. They do not
establish stack discipline in every linked routine.
The EFI tests and matrix followed 5,417 call sites across seven images
from the private stack switch and the replacement callback entries.
These include 24 calls to the compiled CPU drafter. The checks stop at
that boundary. The image tests used separate builds for symbol maps
and compared all bytes. Forty-four deliberately altered images failed the
corresponding frame, callback or saved CPU count checks. None of these checks
establishes physical boot or accelerator behavior.
`make verify-gfx1250-strict` passed separately. These are local results.
They cannot attest to a hosted pull-request check or branch protection.

The builds used Lean 4.35.0, NASM 3.01, GNU ld 2.42 and AMD LLVM 22.
The assembly matrix used GCC 14 and the LLVM 24 decoder, with the full
LLVM 24 tools for the separate strict build. The [workflow](../.github/workflows/formal.yml)
uses its own pinned tools. Compiler agreement and compiler correctness
are separate from these results.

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
d46ef23f5081fbf9ad3558669397dc079b89b56418180dfb0fd997fa20346e74  hotswap
67020946bd16f39288cb0ad393b5aac3e95bbf1f9d6c1efed1b044cd54c35b6e  managed_copy
a5771ccdd00f4d38588df67243ac731ed9d5b2c14f6f6d4fa80253c0eb5df7df  managed_copy_vram
bdbd2d9a55918ef6b450798cbf6e2bb4961c508f2ee5c33fbfe30262299c9420  mgpu1201
940ef5d8ed498731ee1ee42ca8224b1cad50c225fc5ff3da5b428a2173d1f1d8  mgpu1250
ffe63266934079c594a32441dbb34a36a6f4b82e9b666a14f0eb757bc7915610  smoke1030
1f490d94a1a82a15910f52dccdcb99376aae03ffa8f238e66b5e4a7c41003d1a  smoke1100
44441b46e681a1c55fa2a3ee9bcfcb60c386a66f6546fa9ec8d6ee68210adffb  smoke1151
eb46e3a3fedbb14a57dbea9f2453e4538d27e411efe4c79dbbee5b4f6b8cf189  smoke1201
ac4eeb3dd0de7a72d02e9704a62cb7193c22fac6ba3a20901d31fdf32895b80c  smoke1250
d7c07c82c8c7e618db035a43260f9e58738b7d652a2a107619df56bd03339953  smoke90a
68e78561578eccaa819e777df1ab96d5c842eace60f96e2d360217cd5183029d  smoke942
67d2fa9232413763aa6a2dba7173822e949a0dada85fac799f61cf93dfdaa497  smoke950
```

## What ran

The smoke and replacement programs from source tree
`cbab33fd54583755df2cb5eb5c47498de3003f23` ran on 2026-12-26 UTC
on the gfx1030, Wave64 and gfx1201 allocations listed below, except
for the two-, three- and four-card runs. The single-device smoke
programs have revised diagnostic frames. The gfx1201 message now
identifies the PM4 queue. The loader change affected all three
replacement programs. The raw fixture has revised frames and both
managed clients now refuse recovery. Earlier replacement observations
used different programs. The smoke tests do not run Qwen4 or GLM.

Three programs match the previous revision. Earlier results for the
two gfx11 P1 programs and the gfx1201 multi-device smoke program
carry over by byte identity. The two-, three- and four-device rows
use only that multi-device program from the previous observations on
tree `7e2686030920ec85c10d8a1e53b5022032dd4d1c`. No result for the
older single-device or replacement binaries carries over from those
allocations. All Linux programs in the manifest above were rebuilt
from the source snapshot identified at the top of this file.

On gfx1250, direct PM4 refuses nonzero LDS and grouped AQL replay
requires room for each full recording. The multi-device AQL writer
checks the device index, group memory and cluster counts before
advancing a producer. Neither program has run on a physical gfx1250.

Each Linux run used a dedicated GPU allocation. The harness checked
file digests, KFD target, device count and PCI ID before executing the
programs. Requests without an allocation or the expected PCI ID
contributed no observations.

| Target and device | Observed result |
| --- | --- |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, small BAR | 256 lanes, 277 GTT checks with zero failures and both managed golden copies with GTT code. No VRAM run. |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, large BAR | 256 lanes, 277 checks each in GTT and VRAM with zero failures. Both managed golden copies passed in each code placement. |
| gfx1201, Radeon RX 9070 XT, PCI `0x7550` | 256 lanes, 277 checks each for GTT and CPU-visible VRAM with zero failures and both managed golden copies with GTT code. |
| gfx1201, two, three and four R9700s | The multi-device smoke passed on each allocation. |
| gfx1201, eight Radeon AI Pro R9700S devices, PCI `0x7551` | Multi-device smoke passed all 56 directed peer pairs. On a single device, 256 lanes, 277 raw checks per placement and both managed copy sizes passed with GTT and VRAM code. |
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
| `gfx950.log` | AMD Instinct MI355 OAM | AMD Instinct MI350X | `e695cb065ddcfd30940f55a1afb825980bb4bc393c14fd3d0ab14e3d05a1d3a0` |
| `gfx1030.log` | AMD INSTINCT V620 | AMD Radeon Pro V620 | `6ee596f565c67fa645f0899522b0334803c5ea23388e106209507f7c997fe0d3` |

On the eight-card allocation, each R9700S reported 34,208,743,424
CPU-visible VRAM bytes. The multi-device smoke used the argument `8`.
It wrote peer buffers and checked the owner's results. The replacement
and managed clients ran separately on a single device. None of these
results establish multi-device live replacement.

Both gfx11 P1 tests passed before and after the failure path changed.
Compared with the previous builds, all 81 byte differences per binary
lie in `fail` between file offsets 0x1000 and 0x105b inclusive. The
entry address, success path, runtime and kernels are unchanged.

Two trials on a different RX 9070 XT allocation timed out before
either replacement program ran. Both used the previous smoke binary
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

A separate AMD Instinct MI350 OAM experiment (device ID 30112) used
the gfx950 assembly `ktest` runner. These are the reported product names.
Both this board and the MI355 OAM above reported the marketing name
AMD Instinct MI350X and the same device ID (0x75a0).
An independent rebuild of the runner and four-launch input from this
snapshot matched the tested bytes. The input used 4,133 values including
ties and a short final group for top-k, a top-16 merge, a 2,048-element
alternating-sign row for RMS normalization and quantization, and a cyclic
selector starting at token 13. The CPU comparison checked indices, values,
quantization, eight tokens, pointer relocation and all non-output bytes
including guards in the 104,768-byte returned image. Normalization and
scales used a relative tolerance of 0.000002. These finite examples do
not establish general arithmetic or wait correctness.

```text
be723283eabfd2a55fb0eb39f3394125e278001d2b601e1e8d4988436dd2f470  ktest
10e8f3e51ad8098b923d0fca33b1f78bc98ae9d39924689a9f8193e80fe9e0dd  dispatch.bin
```

The Linux runs provide no evidence of physical firmware boot, general
visibility, containment, time bounds, whole-model parity, checkpoint
restoration or service continuity. No hardware result resolves the
gfx1250 LDS discrepancy. No trusted issuer supplied publication evidence.
