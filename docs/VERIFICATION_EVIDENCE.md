# Coverage revision evidence

**Partial implementation coverage, 2026-12-25 UTC.** These are developer
observations for a specific source snapshot. A reviewer can check the inputs,
rebuild the programs and compare the hashes below. This record does not
authenticate the operator, device, measurements or results. It grants no
permission to promote a candidate. The [verification guide](VERIFICATION.md)
describes the contracts and [qualification guide](QUALIFICATION.md) lists
the remaining device and recovery requirements.

## Source and build checks

The source tree before adding this record was `6d7363f3d14486861d27276f880cb63a6dbe4de7`.
The following command includes the mode, object type, object ID and path
for every tracked file except this record itself. Use a clean checkout of
the recorded revision in a SHA-1 Git repository with GNU grep. A change anywhere else
makes this a historical record.

```sh
git ls-tree -rz HEAD |
  LC_ALL=C grep -zvE '^100644 blob [0-9a-f]{40}[[:blank:]]docs/VERIFICATION_EVIDENCE[.]md$' | sha256sum
# ae0199304a40aefbd06e68e11ef02e9ad5e3a7360207a1b8add7e792a25ead88  -
```

On separate clean exports, `make check-formal` checked 2,425 declarations,
130 public signatures, 624 dependencies of the statements, 110 comparison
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
be040bb1a0f989bf85b1ce8cbee80eb0508fd5512a85347cc58b74052b46011a  managed_copy
b31f29594b9613476796bc395323f2fac16647f964f8fae780da9c7e66010265  managed_copy_vram
bdbd2d9a55918ef6b450798cbf6e2bb4961c508f2ee5c33fbfe30262299c9420  mgpu1201
f33951745ae2932d5d7d8db38b9502f01820f41fd752b54673eccc4c2c4b3d51  mgpu1250
bf339d0e34c27e1bdf93b1222539ab79481cd344fb17e29f3f67313fd0e5f14f  smoke1030
82e01b166b0b3fb734ceac19f5e61e2e8ac7415d00c16cb598966adaf5888820  smoke1100
afee38b5749d94612aeb45c9bb975e4ada1ab347f5fdcfe091ec868c6d8f926d  smoke1151
d36141b3a093b161aacf7771c54149f0f60ceef94db4946844f66290be95f334  smoke1201
eafa4235ef388cae43a509c50b89a0f0a447d5b23ab86bf7f2a0feeba28a222e  smoke1250
e99854e012d6e752639912a7fecc00ccad87526e61cecee77ab327035cfc0355  smoke90a
bc1fe7676ea3a96821ef9c6aa9ffdf11d2d21b3a6321d75338d72c0811f1bdc7  smoke942
fb89a75177335024ae58bdfdc732a1e0c3dc483c9ef5f22cd5e1bf5f499b9172  smoke950
```

## What ran

The three gfx1201 replacement and managed programs and the gfx90a
and gfx942 smoke programs ran on Linux from the source tree identified
above. The CDNA reruns use the updated process exit paths. They check
successful work on the device. A separate host test checks failure from
a worker thread. Other smoke and P1 observations use binaries from tree
`46ee6cc2ff6841689387fabac8f5d9b998149602`. The programs used on
those devices have identical SHA-256 digests in this rebuild. The
gfx1250 multi-device program changed when the barrier status was
corrected. Neither gfx1250 program has been tested on hardware.

Each Linux run used a dedicated GPU allocation. The harness checked
file digests, KFD target, device count and PCI ID before executing the
programs. One allocation returned a different SKU and stopped at the PCI
check. Requests without an allocation contributed no observations.

| Target and device | Observed result |
| --- | --- |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, small BAR | 256 lanes, 277 GTT checks with zero failures and both managed golden copies with GTT code. No VRAM run. |
| gfx1201, Radeon AI PRO R9700, PCI `0x7551`, large BAR | 256 lanes, 277 checks each in GTT and VRAM with zero failures. Both managed golden copies passed in each code placement. |
| gfx1201, Radeon RX 9070 XT, PCI `0x7550` | 256 lanes, 277 checks each for GTT and CPU-visible VRAM with zero failures and both managed golden copies with GTT code. |
| gfx1201, two, three and four R9700s | Multi-device smoke passed on each allocation. Only single-device replacement was exercised. |
| gfx1100, Radeon RX 7900 XTX and gfx1151, Radeon 8050S | P1 queue, 256 words, 20,000 dependent dispatches and GPU read-modify-write at 4 GiB minus 8 KiB. |
| gfx1030, Radeon PRO V620 | 256 of 256 lanes. |
| gfx90a, Instinct MI210, gfx942, Instinct MI300X and gfx950, Instinct MI350X | Each completed a barrier, 16,384 lanes and 200 enqueues followed by sync. |
| gfx1250 | Both smoke programs built. No device execution. |

The gfx1201 hot-swap fixture ran with `200 ro`. It checked replacement,
rejection and rollback using test kernels. The separate managed path
executed the resident golden copy for 73,728 and 1,028 words. It checked
all output words and preserved source and guard regions. The large-BAR
R9700 reported 32,061,259,776 of 32,061,259,776 VRAM bytes CPU-visible
and a mapped HDP flush page. The managed clients use read-only code in
GTT or CPU-visible VRAM. Their data buffers stay in GTT. Neither test
demonstrates authorized production promotion or recovery after device loss.

A separate MI350X experiment used the gfx950 assembly `ktest` runner.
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
