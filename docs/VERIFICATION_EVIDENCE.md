# Coverage revision evidence

**Partial implementation coverage, 2026-12-25 UTC.** These are developer
observations for a specific source snapshot. A reviewer can check the inputs,
rebuild the programs and compare the hashes below. This record does not
authenticate the operator, device, measurements or results. It grants no
permission to promote a candidate. The [verification guide](VERIFICATION.md)
describes the contracts and [qualification guide](QUALIFICATION.md) lists
the remaining device and recovery requirements.

## Source and build checks

The source tree before adding this record was `cdaf6907702ccae4f16d49b52ce825a7d163945d`.
The following command includes the mode, object type, object ID and path
for every tracked file except this record itself. Use a clean checkout of
the recorded revision in a SHA-1 Git repository with GNU grep. A change anywhere else
makes this a historical record.

```sh
git ls-tree -rz HEAD |
  LC_ALL=C grep -zvE '^100644 blob [0-9a-f]{40}[[:blank:]]docs/VERIFICATION_EVIDENCE[.]md$' | sha256sum
# 3ab4c647eb241b903540c11e84e9cdcb4253fb658929171978ba953140f028b3  -
```

On separate clean exports, `make check-formal` checked 2,479 declarations,
137 public signatures, 643 dependencies of the statements, 119 comparison
tests and six audit tests. `make test-cpu` passed the available cases,
including 37 Linux and 19 firmware device-model scenarios. Optional Python
dependencies limited the client and tokenizer comparisons in that run.
A separate offline serving run with Transformers 4.57.6, tokenizers 0.22.2
and Python SDK 2.54.0 passed the 169 tool-call tests and 79 sanitizer
cases without a reported skip. It used local fixtures and no model weights.
The standard `make verify` matrix passed for eight architectures, serving and EFI.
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
ed45512955e5af947efedff7b0d60dfe8fb7afce05a36602c14e2125e33843fe  hotswap
0571e5bf2898fc7bb9dc420b1da3d8effe5212ad6c8210f8bf593defe0b0bbcf  managed_copy
c9cb08bc33be8d03b69fe4a730aac92631e2e75341595e707a04db5e23055638  managed_copy_vram
bdbd2d9a55918ef6b450798cbf6e2bb4961c508f2ee5c33fbfe30262299c9420  mgpu1201
1146e26be03942fff2fa59ccf13d22d8b72134f2ce3706d8e3d2cdcf4a063c6a  mgpu1250
bf339d0e34c27e1bdf93b1222539ab79481cd344fb17e29f3f67313fd0e5f14f  smoke1030
1f490d94a1a82a15910f52dccdcb99376aae03ffa8f238e66b5e4a7c41003d1a  smoke1100
44441b46e681a1c55fa2a3ee9bcfcb60c386a66f6546fa9ec8d6ee68210adffb  smoke1151
d36141b3a093b161aacf7771c54149f0f60ceef94db4946844f66290be95f334  smoke1201
d6b876e22df8aa5f67a5187a49773825b032607fcff4cd31ac8c411a447c7ab3  smoke1250
e99854e012d6e752639912a7fecc00ccad87526e61cecee77ab327035cfc0355  smoke90a
bc1fe7676ea3a96821ef9c6aa9ffdf11d2d21b3a6321d75338d72c0811f1bdc7  smoke942
fb89a75177335024ae58bdfdc732a1e0c3dc483c9ef5f22cd5e1bf5f499b9172  smoke950
```

## What ran

The device runs below preceded the license and comment edits in the
assembly sources. All thirteen rebuilt programs match the digests from
the build for `303c1c36`. No additional GPU run is implied by that match.
The single-card gfx1201 observations use those same binaries.
I retested both managed clients on the large-BAR R9700 and the GTT
client on the small-BAR R9700 and RX 9070 XT. The supervisor now
requires exactly one checked copy per batch. I also reran both
gfx11 P1 programs after aligning their failure paths. These device
runs follow the success path. The refusal and its diagnostic are
checked on the host. The gfx1030 and three Wave64 results and the
two-, three- and four-card smoke runs use previous observations from tree
`7e2686030920ec85c10d8a1e53b5022032dd4d1c` with byte-identical smoke
programs. Only the smoke results carry over from those multi-card
allocations. The eight-card run used the same binaries. Both gfx1250 programs
changed in this revision. Direct PM4 now refuses nonzero LDS and
grouped AQL replay requires room for each full recording. The multi-device
AQL writer checks the device index, group memory and cluster counts
before advancing a producer. Neither program has run on physical gfx1250. The changed Qwen4 and GLM engine
calls were checked in assembled objects. The smoke tests do not run
those engines.

Each Linux run used a dedicated GPU allocation. The harness checked
file digests, KFD target, device count and PCI ID before executing the
programs. Requests without an allocation or the expected PCI ID
contributed no observations.

| Target and device | Observed result |
| --- | --- |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, small BAR | 256 lanes, 277 GTT checks with zero failures and both managed golden copies with GTT code. No VRAM run. |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, large BAR | 256 lanes, 277 checks each in GTT and VRAM with zero failures. Both managed golden copies passed in each code placement. |
| gfx1201, Radeon RX 9070 XT, PCI `0x7550` | 256 lanes, 277 checks each for GTT and CPU-visible VRAM with zero failures and both managed golden copies with GTT code. |
| gfx1201, two, three and four R9700s | Multi-device smoke passed on each allocation. Only single-device replacement was exercised. |
| gfx1201, eight Radeon AI Pro R9700S devices, PCI `0x7551` | Multi-device smoke passed all 56 directed peer pairs. On a single device, 256 lanes, 277 raw checks per placement and both managed copy sizes passed with GTT and VRAM code. |
| gfx1100, Radeon RX 7900 XTX and gfx1151, Radeon 8050S | P1 queue, 256 words, 20,000 dependent dispatches and GPU read-modify-write at 4 GiB minus 8 KiB. |
| gfx1030, Radeon PRO V620 | 256 of 256 lanes. |
| gfx90a, Instinct MI210, gfx942, Instinct MI300X and gfx950, AMD Instinct MI355 OAM (device ID 30112) | Each completed a barrier, 16,384 lanes and 200 enqueues followed by sync. |
| gfx1250 | Both smoke programs built. No device execution. |

On the eight-card allocation, each R9700S reported 34,208,743,424
CPU-visible VRAM bytes. The multi-device smoke used the argument `8`.
It wrote peer buffers and checked the owner's results. The replacement
and managed clients ran separately on a single device. None of these
results establish multi-device live replacement.

Both gfx11 P1 tests passed before and after the failure path changed.
Compared with the previous builds, all 81 byte differences per binary
lie in `fail` between file offsets 0x1000 and 0x105b inclusive. The
entry address, success path, runtime and kernels are unchanged.

One other RX 9070 XT allocation failed in the unchanged smoke program
before either replacement test ran. At the dispatch timeout the reported
read index was 0, the write index 73 and the signal 0 instead of 1. The
RX result in the table is from a different allocation. The failure cause
and recovery remain unknown.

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
